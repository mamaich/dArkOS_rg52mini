/*
 * mali_gpl - Vulkan driver wrapper: libmali with VK_EXT_graphics_pipeline_library made visible to
 * chosen programs.  libmali g29p1 implements the extension (vkCreateGraphicsPipelines parses the
 * library structures, the feature query answers 1) but leaves it out of the extension list on the G52
 * and answers graphicsPipelineLibraryFastLinking = 0, so Azahar does not use it and has the same
 * vertex shader compiled again for every pipeline.  Nothing in libmali is modified: only the answers
 * of two queries are.  vkCreateDevice does not check the names it is given against the list.
 *
 * One kind of link is broken in the driver: a fragment output part whose blending uses the blend
 * constants.  The link succeeds and the GPU then reads address 0 (translation fault, device lost;
 * Super Mario 3D Land, ZERO / ONE_MINUS_CONSTANT_COLOR, 01.01.2027).  Such a part is answered with
 * VK_PIPELINE_COMPILE_REQUIRED, and Azahar builds the pipeline whole, as without the extension.
 *
 * Use: DARKOS_VULKAN=/path/libmali_gpl.so (libvulkan_darkos.so loads it as the driver).
 *   MALI_GPL=0          off, plain pass-through
 *   MALI_GPL=1          for every program
 *   (unset)             only when VkApplicationInfo::pApplicationName is "Azahar"
 *   MALI_GPL_DRIVER=f   the driver to load instead of libmali.so
 *   MALI_GPL_DEBUG=1    say on stderr what was done
 */
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <vulkan/vulkan.h>
#include <vulkan/vk_icd.h>

#define EXPORT __attribute__((visibility("default")))
#define LIBMALI "/usr/lib/aarch64-linux-gnu/libmali.so"
#define GPL_NAME VK_EXT_GRAPHICS_PIPELINE_LIBRARY_EXTENSION_NAME

typedef VkResult (VKAPI_PTR *PFN_negotiate)(uint32_t *);

static pthread_once_t once = PTHREAD_ONCE_INIT;
static PFN_vkGetInstanceProcAddr drv_gipa, drv_gpdpa;
static PFN_negotiate drv_negotiate;
static PFN_vkCreateInstance drv_CreateInstance;
static PFN_vkEnumerateDeviceExtensionProperties drv_EnumExt;
static PFN_vkGetPhysicalDeviceProperties2 drv_Props2;
static PFN_vkGetDeviceProcAddr drv_gdpa;
static PFN_vkCreateGraphicsPipelines drv_CreateGP;
static int active; /* one Vulkan program per process: libmali takes DRM master anyway */

static int debug(void)
{
    const char *d = getenv("MALI_GPL_DEBUG");
    return d && *d && *d != '0';
}

static void load(void)
{
    const char *f = getenv("MALI_GPL_DRIVER");
    if (!f || !*f)
        f = LIBMALI;
    void *h = dlopen(f, RTLD_NOW | RTLD_LOCAL);
    if (!h) {
        fprintf(stderr, "mali_gpl: %s\n", dlerror());
        return;
    }
    drv_negotiate = (PFN_negotiate)dlsym(h, "vk_icdNegotiateLoaderICDInterfaceVersion");
    drv_gpdpa = (PFN_vkGetInstanceProcAddr)dlsym(h, "vk_icdGetPhysicalDeviceProcAddr");
    drv_gipa = (PFN_vkGetInstanceProcAddr)dlsym(h, "vk_icdGetInstanceProcAddr");
    if (!drv_gipa)
        fprintf(stderr, "mali_gpl: %s has no vk_icdGetInstanceProcAddr\n", f);
}

static int wanted(const VkInstanceCreateInfo *ci)
{
    const char *e = getenv("MALI_GPL");
    if (e && *e)
        return strcmp(e, "0") != 0;
    const VkApplicationInfo *a = ci->pApplicationInfo;
    return a && a->pApplicationName && !strcmp(a->pApplicationName, "Azahar");
}

static VKAPI_ATTR VkResult VKAPI_CALL w_CreateInstance(const VkInstanceCreateInfo *ci,
                                                       const VkAllocationCallbacks *a, VkInstance *inst)
{
    VkResult r = drv_CreateInstance(ci, a, inst);
    if (r != VK_SUCCESS)
        return r;
    active = wanted(ci);
    if (debug())
        fprintf(stderr, "mali_gpl: %s for %s\n", active ? "on" : "off",
                ci->pApplicationInfo && ci->pApplicationInfo->pApplicationName
                    ? ci->pApplicationInfo->pApplicationName : "?");
    return r;
}

static VKAPI_ATTR VkResult VKAPI_CALL w_EnumExt(VkPhysicalDevice pd, const char *layer, uint32_t *n,
                                                VkExtensionProperties *out)
{
    if (!active || layer)
        return drv_EnumExt(pd, layer, n, out);
    uint32_t have = 0;
    VkResult r = drv_EnumExt(pd, NULL, &have, NULL);
    if (r != VK_SUCCESS)
        return r;
    VkExtensionProperties *l = malloc((have + 1) * sizeof *l);
    if (!l)
        return VK_ERROR_OUT_OF_HOST_MEMORY;
    r = drv_EnumExt(pd, NULL, &have, l);
    if (r != VK_SUCCESS) {
        free(l);
        return r;
    }
    int lib = 0, gpl = 0;
    for (uint32_t i = 0; i < have; i++) {
        lib |= !strcmp(l[i].extensionName, VK_KHR_PIPELINE_LIBRARY_EXTENSION_NAME);
        gpl |= !strcmp(l[i].extensionName, GPL_NAME);
    }
    if (lib && !gpl) {
        memset(&l[have], 0, sizeof *l);
        strcpy(l[have].extensionName, GPL_NAME);
        l[have++].specVersion = VK_EXT_GRAPHICS_PIPELINE_LIBRARY_SPEC_VERSION;
    }
    if (!out) {
        *n = have;
    } else {
        if (*n < have)
            r = VK_INCOMPLETE;
        else
            *n = have;
        memcpy(out, l, *n * sizeof *l);
    }
    free(l);
    return r;
}

static VKAPI_ATTR void VKAPI_CALL w_Props2(VkPhysicalDevice pd, VkPhysicalDeviceProperties2 *p)
{
    drv_Props2(pd, p);
    if (!active)
        return;
    for (VkBaseOutStructure *s = p->pNext; s; s = s->pNext)
        if (s->sType == VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_GRAPHICS_PIPELINE_LIBRARY_PROPERTIES_EXT)
            ((VkPhysicalDeviceGraphicsPipelineLibraryPropertiesEXT *)s)->graphicsPipelineLibraryFastLinking = VK_TRUE;
}

static int uses_constants(VkBlendFactor f)
{
    return f >= VK_BLEND_FACTOR_CONSTANT_COLOR && f <= VK_BLEND_FACTOR_ONE_MINUS_CONSTANT_ALPHA;
}

/* a fragment output library the driver would link wrongly */
static int broken_part(const VkGraphicsPipelineCreateInfo *ci)
{
    if (!(ci->flags & VK_PIPELINE_CREATE_LIBRARY_BIT_KHR))
        return 0;
    for (const VkBaseInStructure *s = ci->pNext; s; s = s->pNext) {
        if (s->sType != VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_LIBRARY_CREATE_INFO_EXT ||
            !(((const VkGraphicsPipelineLibraryCreateInfoEXT *)s)->flags &
              VK_GRAPHICS_PIPELINE_LIBRARY_FRAGMENT_OUTPUT_INTERFACE_BIT_EXT))
            continue;
        const VkPipelineColorBlendStateCreateInfo *b = ci->pColorBlendState;
        for (uint32_t i = 0; b && b->pAttachments && i < b->attachmentCount; i++) {
            const VkPipelineColorBlendAttachmentState *t = &b->pAttachments[i];
            if (t->blendEnable && (uses_constants(t->srcColorBlendFactor) || uses_constants(t->dstColorBlendFactor) ||
                                   uses_constants(t->srcAlphaBlendFactor) || uses_constants(t->dstAlphaBlendFactor)))
                return 1;
        }
    }
    return 0;
}

static VKAPI_ATTR VkResult VKAPI_CALL w_CreateGP(VkDevice d, VkPipelineCache c, uint32_t n,
                                                 const VkGraphicsPipelineCreateInfo *ci,
                                                 const VkAllocationCallbacks *a, VkPipeline *p)
{
    if (active && n == 1 && broken_part(ci)) {
        p[0] = VK_NULL_HANDLE;
        return VK_PIPELINE_COMPILE_REQUIRED;
    }
    return drv_CreateGP(d, c, n, ci, a, p);
}

static PFN_vkVoidFunction wrap(const char *name, PFN_vkVoidFunction f);

static VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL w_gdpa(VkDevice d, const char *name)
{
    return wrap(name, drv_gdpa(d, name));
}

static PFN_vkVoidFunction wrap(const char *name, PFN_vkVoidFunction f)
{
    if (!f || !name)
        return f;
    if (!strcmp(name, "vkCreateInstance")) {
        drv_CreateInstance = (PFN_vkCreateInstance)f;
        return (PFN_vkVoidFunction)w_CreateInstance;
    }
    if (!strcmp(name, "vkEnumerateDeviceExtensionProperties")) {
        drv_EnumExt = (PFN_vkEnumerateDeviceExtensionProperties)f;
        return (PFN_vkVoidFunction)w_EnumExt;
    }
    if (!strcmp(name, "vkGetPhysicalDeviceProperties2") || !strcmp(name, "vkGetPhysicalDeviceProperties2KHR")) {
        drv_Props2 = (PFN_vkGetPhysicalDeviceProperties2)f;
        return (PFN_vkVoidFunction)w_Props2;
    }
    if (!strcmp(name, "vkGetDeviceProcAddr")) {
        drv_gdpa = (PFN_vkGetDeviceProcAddr)f;
        return (PFN_vkVoidFunction)w_gdpa;
    }
    if (!strcmp(name, "vkCreateGraphicsPipelines")) {
        drv_CreateGP = (PFN_vkCreateGraphicsPipelines)f;
        return (PFN_vkVoidFunction)w_CreateGP;
    }
    return f;
}

EXPORT VKAPI_ATTR VkResult VKAPI_CALL vk_icdNegotiateLoaderICDInterfaceVersion(uint32_t *v)
{
    pthread_once(&once, load);
    if (!drv_gipa)
        return VK_ERROR_INITIALIZATION_FAILED;
    return drv_negotiate ? drv_negotiate(v) : VK_SUCCESS;
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vk_icdGetInstanceProcAddr(VkInstance i, const char *name)
{
    pthread_once(&once, load);
    return drv_gipa ? wrap(name, drv_gipa(i, name)) : NULL;
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vk_icdGetPhysicalDeviceProcAddr(VkInstance i, const char *name)
{
    pthread_once(&once, load);
    return drv_gpdpa ? wrap(name, drv_gpdpa(i, name)) : NULL;
}
