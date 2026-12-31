#!/usr/bin/env python3
"""Make the source tree of the out-of-tree panfrost module for the RG52 Mini's 5.10 BSP kernel.

usage: prep.py <kernel tree> <out dir>

The kernel of the image is built without panfrost: its GPU driver is Arm's kbase, built in. The
panfrost GPU mode (scripts/rk3562/darkos-gpu-mode) keeps kbase from starting with a kernel argument
and loads this module, so the kernel image and its config stay as they are (the owner, 2026-12-30:
out of tree). The sources are the kernel tree's own, copied at build time:

  drivers/gpu/drm/panfrost/     the driver (5.10's, uAPI 1.1)
  drivers/gpu/drm/scheduler/    the GPU scheduler   (the release kernel has no CONFIG_DRM_SCHED)
  drivers/gpu/drm/drm_gem_shmem_helper.c            (nor CONFIG_DRM_GEM_SHMEM_HELPER)

with the edits below, each of which must match the kernel tree exactly once, and with
panfrost_devfreq.c and .h replaced by the files beside this script (the SoC's OPP table is the
vendor's, see their head). Nothing is written into the kernel tree. build_panfrost.sh runs this
and builds gpu-sched.ko and panfrost.ko.
"""
import glob
import os
import shutil
import sys

K, OUT = sys.argv[1:3]
MINE = os.path.dirname(os.path.abspath(__file__))
if os.path.isdir(OUT):
    shutil.rmtree(OUT)
os.makedirs(OUT)

for f in glob.glob(K + "/drivers/gpu/drm/panfrost/*.[ch]"):
    shutil.copy(f, OUT)
for f in glob.glob(K + "/drivers/gpu/drm/scheduler/*.[ch]"):
    shutil.copy(f, OUT)
shutil.copy(K + "/drivers/gpu/drm/drm_gem_shmem_helper.c", OUT)
for f in ("panfrost_devfreq.c", "panfrost_devfreq.h"):
    shutil.copy(os.path.join(MINE, f), OUT)


def edit(name, old, new, count=1):
    p = os.path.join(OUT, name)
    s = open(p).read()
    n = s.count(old)
    if n != count:
        sys.exit("panfrost/prep.py: %s: expected %d of %r, found %d" % (name, count, old[:60], n))
    open(p, "w").write(s.replace(old, new))


# 1. Interrupt names: Rockchip's dts says "GPU", "MMU", "JOB".
edit("panfrost_device.h",
     "static inline int panfrost_model_cmp(struct panfrost_device *pfdev, s32 id)",
     """/* Rockchip's BSP names the interrupts in upper case. */
static inline int panfrost_get_irq(struct panfrost_device *pfdev,
				   const char *lower, const char *upper)
{
	struct platform_device *pdev = to_platform_device(pfdev->dev);
	int irq = platform_get_irq_byname_optional(pdev, lower);

	if (irq == -ENXIO)
		irq = platform_get_irq_byname(pdev, upper);
	return irq;
}

static inline int panfrost_model_cmp(struct panfrost_device *pfdev, s32 id)""")
edit("panfrost_device.h", "#include <linux/io-pgtable.h>\n",
     "#include <linux/io-pgtable.h>\n#include <linux/platform_device.h>\n")
edit("panfrost_gpu.c", 'platform_get_irq_byname(to_platform_device(pfdev->dev), "gpu")',
     'panfrost_get_irq(pfdev, "gpu", "GPU")')
edit("panfrost_job.c", 'platform_get_irq_byname(to_platform_device(pfdev->dev), "job")',
     'panfrost_get_irq(pfdev, "job", "JOB")')
edit("panfrost_mmu.c", 'platform_get_irq_byname(to_platform_device(pfdev->dev), "mmu")',
     'panfrost_get_irq(pfdev, "mmu", "MMU")')

# 2. The SCMI clock is parked while the power domain is off (panfrost_devfreq.c).
edit("panfrost_device.c",
     "\tpanfrost_device_reset(pfdev);\n\tpanfrost_devfreq_resume(pfdev);\n",
     "\tpanfrost_devfreq_rk_power_on(pfdev);\n\tpanfrost_device_reset(pfdev);\n\tpanfrost_devfreq_resume(pfdev);\n")
edit("panfrost_device.c",
     "\tpanfrost_devfreq_suspend(pfdev);\n\tpanfrost_gpu_power_off(pfdev);\n",
     "\tpanfrost_devfreq_suspend(pfdev);\n\tpanfrost_gpu_power_off(pfdev);\n\tpanfrost_devfreq_rk_power_off(pfdev);\n")

# 3. All of the node's clocks. Rockchip's dts lists four: the SCMI clock that sets the rate, and
# the core gate, the bridge and the AXI clock, which nothing else holds. kbase turns all four on.
# With only the first one on (panfrost as it is), loading the module hung the console for good
# (2026-12-29: black screen, no network, no watchdog; it had to be switched off by hand).
# NEVER build this module without this edit.
edit("panfrost_device.h", "\tstruct clk *bus_clock;\n",
     "\tstruct clk *bus_clock;\n\tstruct clk_bulk_data *rk_clks;\n\tint rk_num_clks;\n")
edit("panfrost_device.c",
     "\terr = clk_prepare_enable(pfdev->clock);\n\tif (err)\n\t\treturn err;\n",
     "\terr = clk_prepare_enable(pfdev->clock);\n\tif (err)\n\t\treturn err;\n\n"
     "\tpfdev->rk_num_clks = devm_clk_bulk_get_all(pfdev->dev, &pfdev->rk_clks);\n"
     "\tif (pfdev->rk_num_clks < 0) {\n"
     "\t\terr = pfdev->rk_num_clks;\n"
     "\t\tpfdev->rk_num_clks = 0;\n"
     "\t\tdev_err(pfdev->dev, \"get all clocks failed %d\\n\", err);\n"
     "\t\tgoto disable_clock;\n"
     "\t}\n"
     "\terr = clk_bulk_prepare_enable(pfdev->rk_num_clks, pfdev->rk_clks);\n"
     "\tif (err) {\n"
     "\t\tpfdev->rk_num_clks = 0;\n"
     "\t\tgoto disable_clock;\n"
     "\t}\n"
     "\tdev_info(pfdev->dev, \"%d clocks of the node are on\\n\", pfdev->rk_num_clks);\n")
edit("panfrost_device.c",
     "\tclk_disable_unprepare(pfdev->bus_clock);\n\tclk_disable_unprepare(pfdev->clock);\n}\n",
     "\tclk_disable_unprepare(pfdev->bus_clock);\n"
     "\tclk_bulk_disable_unprepare(pfdev->rk_num_clks, pfdev->rk_clks);\n"
     "\tclk_disable_unprepare(pfdev->clock);\n}\n")

# 4. IDVS group size, as later kernels and kbase set it for the G52.
edit("panfrost_features.h", "\tHW_FEATURE_TLS_HASHING,\n",
     "\tHW_FEATURE_TLS_HASHING,\n\tHW_FEATURE_IDVS_GROUP_SIZE,\n")
p = os.path.join(OUT, "panfrost_features.h")
s = open(p).read()
a = s.index("#define hw_features_g52 (\\")
b = s.index("\n\n", a)
blk = s[a:b]
tail = "\tBIT_ULL(HW_FEATURE_COHERENCY_REG))"
if not blk.endswith(tail):
    sys.exit("panfrost/prep.py: hw_features_g52: unexpected tail %r" % blk[-60:])
blk = blk[:-len(tail)] + "\tBIT_ULL(HW_FEATURE_COHERENCY_REG) | \\\n\tBIT_ULL(HW_FEATURE_IDVS_GROUP_SIZE))"
open(p, "w").write(s[:a] + blk + s[b:])
edit("panfrost_regs.h", "#define JM_MAX_IDVS_GROUP_SIZE\t\t0x3F\n",
     "#define JM_MAX_IDVS_GROUP_SIZE\t\t0x3F\n#define JM_DEFAULT_IDVS_GROUP_SIZE\t0xF\n")
edit("panfrost_gpu.c",
     "\t\t\t   JM_FORCE_COHERENCY_FEATURES_SHIFT;\n\n\tif (quirks)\n\t\tgpu_write(pfdev, GPU_JM_CONFIG, quirks);\n",
     "\t\t\t   JM_FORCE_COHERENCY_FEATURES_SHIFT;\n\n"
     "\tif (panfrost_has_hw_feature(pfdev, HW_FEATURE_IDVS_GROUP_SIZE))\n"
     "\t\tquirks |= JM_DEFAULT_IDVS_GROUP_SIZE << JM_IDVS_GROUP_SIZE_SHIFT;\n\n"
     "\tif (quirks)\n\t\tgpu_write(pfdev, GPU_JM_CONFIG, quirks);\n")

# 5. Time on the hardware and finished jobs per job slot (0: fragment, 1: vertex, tiler and
# compute), in /sys/module/panfrost/parameters/js_ns and js_jobs: this kernel has neither kprobe
# events nor the function tracer to measure the GPU's work with. Writing resets a counter.
p = os.path.join(OUT, "panfrost_job.c")
s = open(p).read()
open(p, "w").write(s.replace("#include", "#include <linux/module.h>\n#include <linux/ktime.h>\n#include", 1))
edit("panfrost_job.c", "#define JOB_TIMEOUT_MS 500\n",
     "#define JOB_TIMEOUT_MS 500\n\n"
     "/* /sys/module/panfrost/parameters: ns on the hardware and finished jobs, per slot. Write to reset. */\n"
     "static unsigned long js_ns[NUM_JOB_SLOTS];\n"
     "static unsigned long js_jobs[NUM_JOB_SLOTS];\n"
     "static u64 js_start[NUM_JOB_SLOTS];\n"
     "module_param_array(js_ns, ulong, NULL, 0644);\n"
     "module_param_array(js_jobs, ulong, NULL, 0644);\n")
edit("panfrost_job.c", "\tjob_write(pfdev, JS_COMMAND_NEXT(js), JS_COMMAND_START);\n}\n",
     "\tjs_start[js] = ktime_get_ns();\n\tjob_write(pfdev, JS_COMMAND_NEXT(js), JS_COMMAND_START);\n}\n")
edit("panfrost_job.c", "\t\t\tif (job) {\n\t\t\t\tpfdev->jobs[j] = NULL;\n",
     "\t\t\tif (job) {\n\t\t\t\tpfdev->jobs[j] = NULL;\n"
     "\t\t\t\tjs_ns[j] += ktime_get_ns() - js_start[j];\n\t\t\t\tjs_jobs[j]++;\n")

# 6. Sleep with the GPU at work. 5.10's driver suspends through pm_runtime_force_suspend(), and
# its runtime-suspend callback answers -EBUSY while a job is on the hardware: the kernel then gives
# the whole suspend up ("panfrost ff320000.gpu: PM: failed to suspend: error -16", "Abort: Device
# ff320000.gpu failed to suspend") and the console stays awake. Seen on 2026-12-31 on the second
# of two sleeps from ES's menu; with a game drawing, a job is on the hardware most of the time.
# User space is frozen by then, so nothing new is queued: what the scheduler still holds runs out
# in a few frames' time. Wait for that (the GPU seen idle three times in a row, 2 ms apart, so
# that a job the scheduler pushes after another's end is not missed), then suspend; again if a
# job slipped in between.
edit("panfrost_drv.c", "#include <linux/pm_runtime.h>\n",
     "#include <linux/pm_runtime.h>\n#include <linux/delay.h>\n")
edit("panfrost_drv.c",
     "static const struct dev_pm_ops panfrost_pm_ops = {\n"
     "\tSET_SYSTEM_SLEEP_PM_OPS(pm_runtime_force_suspend, pm_runtime_force_resume)\n",
     "static int __maybe_unused panfrost_rk_system_suspend(struct device *dev)\n"
     "{\n"
     "\tstruct panfrost_device *pfdev = platform_get_drvdata(to_platform_device(dev));\n"
     "\tint ret, tries = 0, waited = 0, quiet, i;\n"
     "\n"
     "\tdo {\n"
     "\t\tfor (i = 0, quiet = 0; i < 250 && quiet < 3; i++) {\n"
     "\t\t\tif (panfrost_job_is_idle(pfdev)) {\n"
     "\t\t\t\tquiet++;\n"
     "\t\t\t} else {\n"
     "\t\t\t\tquiet = 0;\n"
     "\t\t\t\twaited++;\n"
     "\t\t\t}\n"
     "\t\t\tusleep_range(2000, 2500);\n"
     "\t\t}\n"
     "\t\tret = pm_runtime_force_suspend(dev);\n"
     "\t} while (ret == -EBUSY && ++tries < 5);\n"
     "\tif (waited || tries || ret)\n"
     "\t\tdev_info(dev, \"sleep: waited %d times 2 ms for the GPU's jobs, %d more tries, result %d\\n\",\n"
     "\t\t\t waited, tries, ret);\n"
     "\treturn ret;\n"
     "}\n"
     "\n"
     "static const struct dev_pm_ops panfrost_pm_ops = {\n"
     "\tSET_SYSTEM_SLEEP_PM_OPS(panfrost_rk_system_suspend, pm_runtime_force_resume)\n")

open(os.path.join(OUT, "Kbuild"), "w").write("""# Out-of-tree build: panfrost with the scheduler and the shmem GEM helper the release kernel lacks.
obj-m := gpu-sched.o panfrost.o

gpu-sched-y := sched_main.o sched_fence.o sched_entity.o

panfrost-y := \\
	panfrost_drv.o \\
	panfrost_device.o \\
	panfrost_devfreq.o \\
	panfrost_gem.o \\
	panfrost_gem_shrinker.o \\
	panfrost_gpu.o \\
	panfrost_job.o \\
	panfrost_mmu.o \\
	panfrost_perfcnt.o \\
	drm_gem_shmem_helper.o
""")
print("panfrost/prep.py: %s, %d files" % (OUT, len(os.listdir(OUT))))
