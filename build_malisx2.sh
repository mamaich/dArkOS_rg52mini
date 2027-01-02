#!/bin/bash
#
# Build malisx2 and install it at /usr/lib/aarch64-linux-gnu/malisx2/.  Source:
#
#   https://github.com/mamaich/malisx2-rg52mini  at ${MALISX2_COMMIT} below
#
# That is our fork of https://github.com/bmdhacks/malisx2: our changes are
# commits there (077e853: deviceName "Mali-G52 (malisx2)"; 0488ddb: occlusion
# query pools accepted, every result 0 samples; 80994d9: storage-buffer reads
# in v7 vertex shaders bounds-checked, so Dolphin runs on it; 4c73962-fa1831a:
# fewer compute copy jobs per draw on v7, a stage's tables and FAU block kept
# across pipelines that would build them the same; 9ca29fd-b74141a: v7
# descriptor tables without images and the uniform words filled on the CPU,
# the words copied in runs; bc3a6d1: forward pixel kill kept for draws that
# read no colour attachment under rasterization order access; b511c07: AFBC
# for textures too; d2afec5: the tiler's lowest hierarchy levels on the G52,
# bins of 32 and 128 px as libmali uses, and AFBC for D32 depth attachments;
# 98a8fdf: Index-Driven Vertex Shading on v7, one Indexed Vertex job per draw
# as libmali does, MALISX2_V7_IDVS=0 for the old Vertex + Tiler pair;
# f56aa78-ca3352b: those draws' index ranges scanned by the GPU, compute jobs
# batched per pass as libmali does, not by the CPU through uncached memory,
# MALISX2_V7_GPU_INDEX_RANGE=0 for the CPU scan; 796ca04:
# MALISX2_NO_PIPELINE_CACHE=1, for shader dumps; ce57011-2c219dc: fragment
# shader arithmetic in FP16 where nothing needs 32 bits, MALISX2_V7_FP16=1
# deciding by an estimate of the paired operations, set for ARMSX2 by its
# launcher; 7e4a41d, af9083f: B8G8R8A8 and RGB565 images AFBC-compressed by
# default, MALISX2_V7_AFBC_FMT=0 for neither; a9daa27: MALISX2_NIR_DUMP, the
# shaders the compiler gets written to a file; 33adb61, da1e3a2: Mesa from our
# fork, below; cd6dcb3, 4c91f3c: upstream's 0.3.1 merged, which advertises
# dynamic rendering, timeline semaphores and events, and answers occlusion
# queries for real, with Mesa e07f62e; ebebd37: the pipeline cache keeps the
# fragment shader's reads mask, which the merge had lost; 6405617: an image
# with a zero extent laid out as 1x1, and Mesa 37083d3: the display WSI waits
# for a page flip before it frees a swapchain, so the DuckStation core on
# RetroArch's Vulkan driver no longer crashes; f975c02-fd3408c: vector spills
# put in thread-local storage at offsets aligned to their size, with Mesa
# 9d239e8, so Luigi's Mansion (3DS) gets past its title and Dark Moon's
# ghosts draw whole, Azahar's vertex shaders with PICA loops run faster, and
# MALISX2_NO_PIPELINE_CACHE=1 no longer takes shaders from the app's cache
# file; bde09ad, with Mesa 81f988c: Bifrost's compiler folds if conditions
# known from uniforms, computes a loop's "PC == label" flags from one counter
# and recomputes cheap values where they are used, so Dark Moon's intro runs
# at libmali's rate; BIFROST_MESA_DEBUG=nofoldif, noloopflags, notreeremat
# turn the three off; 083892f, with Mesa a63666c: a spilled phi takes its
# sources' slot, so the edges lose their slot-to-slot copies (edd6a40), and a
# shader spilled in SSA is compiled again with 12 registers to spare, not 8,
# when LCRA has to spill (a63666c): Dark Moon's intro 2-3% faster, its
# preload 92.8 -> 90.9 s; shaders that do not spill compile to the same
# code; 11aba31, with Mesa 3b0e036: upstream 0.3.3 (the v7 tiler heap's Top at
# the end of its region: ARMSX2 at 3x lost the device, 0x60, in God of War),
# instanced draws reading per-instance attributes from firstInstance (0a1fe87,
# from 0.4.0; fitest 7/7, was 3/7) and 0.4.0's three Mesa fixes (two in
# Bifrost's scheduler and swizzles, vtn's non-uniform access); driverInfo says
# 0.3.3 and the shader cache ID is new, so emulators rebuild their pipeline
# caches once; 2a2a2cd (0e4732c's code and two commits of docs), with the same
# Mesa: upstream's 0.4.0 merged whole (63e307e: v7 barriers and CPU-filled
# descriptor tables as upstream has them, push descriptors, BC, vertex-shader
# storage-buffer bounds checks, PERMON on every atom, parallel-RDP, indirect
# draws and dispatches, VkEvent, synchronization2) and our indirect draws
# through IDVS on top (c04bb70: after the merge alone they were skipped);
# driverInfo says 0.4.0, a new shader cache ID again; MALISX2_DEBUG (now
# MALISX2_MEASURE) and MALISX2_V7_GPU_DESC_COPY are gone, MALISX2_V7_FP16 as
# before; 02ca776 (f09aa4c's code and a commit of docs), with the same Mesa:
# upstream's 0.4.1 merged (pjperez's work for Vita3K: buffer device addresses
# and std430 uniform buffers on v7; a shader that reaches a binding its
# pipeline layout does not have fails to build, where it read past the layout
# and could take gigabytes of memory; two more extensions listed on Android);
# driverInfo says 0.4.1, a new shader cache ID once more; 86b16a8 (1728a5b's
# code and docs on top), with the same Mesa: upstream's 0.5.0 merged (the
# Mali-G610 and G710, arch 10, and every Mali of arches 7, 9, 10 and 11:
# nothing new for the G52) and a shader's uniform words pushed into the whole
# FAU block for fragment shaders, 64 words where 32 were, vertex shaders at
# 32 as before; MALISX2_V7_UBO_PUSH_VS=64 gives them 64 too, which the
# RetroArch launcher sets for the Azahar core (Castlevania +4.5%, where
# Dolphin's ND Demo would lose 2%); driverInfo says 0.5.0, a new shader cache
# ID again; eb79fed, with Mesa 75e8561: upstream's 0.5.1 merged (v7 logicOp,
# wide lines, draw parameters, 8-bit indices, list restart, float controls,
# custom border colours, the 1555 formats, image-to-buffer copies through a
# linear render target) and Mesa moved to its November base with our compiler
# changes rebased; driverInfo says 0.5.1, a new shader cache ID again;
# ea6960d (e7778ed's code and two commits of docs), with the same Mesa:
# upstream's 0.6.0 and 0.6.1 merged (for v7: forward pixel kill only for draws
# that write every colour target, the job manager's atom stride probed on any
# kernel, no image formats with a 3, 6 or 12 byte texel, maintenance4,
# format_feature_flags2, copy_commands2, load_store_op_none, pipeline creation
# feedback and cache control, host query reset; AFBC D32 depth planes copied
# as upstream copies them, AFBC for sampled textures kept as ours); driverInfo
# says 0.6.1, a new shader cache ID again, 1e9d66c5-40fc-9b3e-1417-abc041016fbb;
# 9e123e0 (afeafe6's code and docs on top), with Mesa 027bf0f (the branch
# rg52mini-20261216 of our Mesa fork: our 15 compiler changes unchanged on
# upstream's December base, bmdhacks 2b7d7b5): upstream's 0.6.2, 0.7.0 and
# 0.7.1 merged (for v7: draw jobs of a pass overlap under a controller while
# the host waits on the GPU, MALISX2_JM_OVERLAP pins its level; timestamps
# where Arm's driver puts them; null descriptors; subgroup operations, fp16,
# int64 and 16-bit shader I/O, Vulkan 1.3 shader features, depth clip enable,
# host image copy, 64-bit atomics; 1555 render targets with the right channel
# order; a command buffer twice in a submit no longer loses the device; TLS
# buffers from a device pool; multiview; faster AFBC reads in copies; the
# MEM_ALLOC fallback); VK_EXT_extended_dynamic_state3 is hidden on v7 unless
# MALISX2_V7_EDS3=1 (afeafe6: Azahar's libretro core enables it whenever the
# device offers it, but RetroArch creates the device without it, and the null
# function pointers crashed Mario and Luigi's Mansion); driverInfo says 0.7.1,
# a new shader cache ID again, c1c65322-088e-9347-a791-a9225707b6b2);
# 28600a5 (2026-12-19; Mesa 5697a07a, the same branch with one more compiler
# commit, the liveness pass keeping its SSA live count): the malisx2 session's
# changes of 2026-12-19 on 0.7.1 (cc7694f; 64d0026, a 25% faster cold compile of
# Super Mario 3D Land's 855 pipelines, 10.2 s -> 7.6 s, the same code out on
# 3978 stages) and e602b16, an upload into a sampled RGB565 or BGRA8 AFBC image
# no longer swaps red and blue (Azahar's screens after a state load showed the
# picture with red and blue exchanged for about ten frames, in about half the
# loads); fps the same as 0.7.1 (770ef92) in their A/B (God of War 21.6 against 21.9,
# Jak and Daxter 16.78 against 16.84, Castlevania 16.84 against 16.80, Super
# Mario 3D Land uncapped 121.8 against 123.1, all within the spread); this
# profile; a new shader cache ID (driverInfo s40787f1642ab);
# 867b5fd (2026-12-20; Mesa 96d7aa42, branch rg52mini-20261220, one compiler
# commit on 5697a07a: a texel buffer fetch in a fragment shader compiles to one
# LD_ATTR; BIFROST_MESA_DEBUG=nobufattr turns it off). The malisx2 session's
# A/B on the console at equal clocks: Castlevania: Lords of Shadow's GPU busy
# time 16.64 -> 15.74 ms a frame (-5.5%), Luigi's Mansion 2 18.56 -> 19.45 fps
# (+4.7%); their tbtest bit-exact against the CPU, fitest, fitest2, bctest,
# rbtest and ztest pass. Nothing else in the driver (dcda299 between the pins
# is tools and docs); this profile (the new functions have no profile data,
# which costs compile time only); a new shader cache ID (driverInfo
# s656aa265b46a); 88607f1 (2026-12-23, for 1.15's second test build; Mesa
# e6439c1, branch rg52mini-20261223): upstream's picks (bounded signed division
# in fragment shaders, zero dispatch bases folded, fixed storage-buffer
# descriptors, the image size limit apart from the heap's) and tiled image
# copies in aligned 4x4 and 8x8 groups of blocks (fd83df8; on the console
# 2026-12-20, the malisx2 session); the preprocessed NIR of recent stages kept
# in memory, up to 4 MB (86d26fd, MALISX2_NIR_CACHE=0 turns it off), and
# Mesa's bi_optimize_loop without its repeated idle passes: a first start
# compiles faster (Azahar's cold preload: Super Mario 3D Land -30%,
# Castlevania -19%), the same shader binaries, no fps change. This profile
# (clang drops 10.3% of its weight here, 10.1% on 867b5fd: draw and
# prepare_draw, and add_copy_job); a new shader cache ID, so every game
# compiles its shaders once more; 6a31787 (2026-12-26, the owner's word through
# the malisx2 session; the same Mesa e6439c1): upstream's picks up to 0.8.1
# (neighbouring buffer loads kept together after explicit I/O lowering, small
# occlusion query resets ordered around fragment work, point size clamped to
# pointSizeRange, VK_KHR_map_memory2 listed, WSI skips DRM nodes without a
# display) and the index range of an indexed draw found on the CPU with NEON,
# 32 bytes at a time, 8-bit indices too (Azahar draws with them: one search of
# 300 8-bit indices 36 us -> 1.45 us). With it MALISX2_V7_GPU_INDEX_RANGE=0,
# which RetroArch's launcher sets for the Azahar core only (a draw whose
# indices the GPU writes must not take it): GPU cycles a frame -1.3% in
# Castlevania, -0.6% in Luigi's Mansion 2, the same fps (the malisx2 session's
# A/B, a plain release build of this code; GPU faults 0). This profile; a new
# shader cache ID, so the shaders compile once more. Back: 88607f1 without
# the setting; c787867 (2026-12-31, the malisx2 session's; the same Mesa): a
# draw whose viewport and scissor have no overlap draws nothing (it left a
# line of pixels: the scissor box of the Viewport descriptor is inclusive;
# 40 of 96 cases of its sctest wrong before, none after). Its LTO build with
# this profile on the console, 2027-01-01, one run each: no GPU fault, no
# kbase job error, Castlevania 58.0 fps, God of War 24.7; 33cf4af (2027-01-02,
# the malisx2 session's; the same Mesa): a fragment shader's cache key no
# longer holds the whole vertex shader's hash, so a fragment shader is
# compiled once for the vertex shaders it meets. Their LTO builds with this
# profile, the third test build of 1.17, two rounds: a first start of
# Castlevania 11.0 -> 9.1 s and of Super Mario 3D Land 12.3 -> 10.1 s, God of
# War and Jak and Daxter within the spread, driver tests 0 wrong, no GPU
# fault. A new shader cache ID, as c787867's.
# and the work on the driver itself has its own notes and session
# (T:\Dump\RG52Mini\dArkOS\malisx2\README.md on the owner's PC).
#
# malisx2 is a Vulkan driver for Arm's Mali GPUs on Arm's own kernel driver
# (kbase), made of Mesa's panfrost compiler and Vulkan runtime.  Here it is the
# second driver beside libmali: the Vulkan loader sees only libvulkan_darkos.so
# (build_vkselect.sh), which loads malisx2 for a program when
# /etc/darkos/vulkan.conf or DARKOS_VULKAN asks for it (ES: EMULATOR SETTINGS >
# VULKAN DRIVER).  It compiles pipelines several times faster than libmali (a
# 3DS game's first start) and draws slower (docs/KNOWN-ISSUES.md, "Vulkan:
# Arm's driver or malisx2").
#
# The C and C++ build with the amd64 build of the chroot's clang (xtool.sh),
# which runs natively.  Mesa's Rust compiler for Valhall (kraid) builds with
# the chroot's rustc under qemu: the G52 takes Mesa's Bifrost backend, in C,
# but the build has no switch to leave kraid out.  Meson fetches the Rust
# crates its subprojects/*.wrap name.  RK3562-only.

if [ "$CHIPSET" != "rk3562" ]; then
    return 0
fi

MALISX2_REMOTE="https://github.com/mamaich/malisx2-rg52mini"
# Pinned: a newer commit is a deliberate update (profile retrained, or the
# functions it changed lose their profile data).
MALISX2_COMMIT="33cf4afdfa19c0d54b13be28c094921866e8cdcd"
MALISX2_SRC="Arkbuild/home/ark/malisx2"
MALISX2_LIB="/usr/lib/aarch64-linux-gnu/malisx2/libvulkan_malisx2.so"
# Profile for clang's profile-guided optimisation: trained by the malisx2
# session on afeafe6 (0.7.1's merge, Mesa 027bf0f) on an RG52 Mini on
# 2026-12-16, with the set named below (Super Mario 3D Land, Luigi's Mansion,
# God of War, Jak and Daxter from its intro and from a save); 2026-11-27's
# would lose 24.6% of its weight on this code (the draw path: draw,
# prepare_draw, cmd_gfx_fau_words; Mesa's NIR algebraic matching). The
# malisx2 session's numbers on the console, 2026-12-16, its build of afeafe6
# with this profile against 0.6.1's (e7778ed with 2026-11-27's; LTO and a
# profile in both, warm, two rounds with the order turned): God of War
# 27.13/26.04 against 26.43/27.01 fps, Jak and Daxter 16.67/16.76 against
# 16.62/16.72, Castlevania (Azahar, MALISX2_V7_UBO_PUSH_VS=64) 51.9/50.7 ms of
# GPU a frame against 49.1/51.3, Metroid Prime 37.74/37.25 against
# 37.20/36.95, all within the spread; the ND Demo 35.34/35.34 against
# 33.98/33.67 (+4% in every round; code or profile, the runs do not say).
# fitest, bctest and the depth-copy test pass, no GPU fault, no kbase job
# error. Their LTO+PGO build of afeafe6 (sha256 9d4c0e56...) is the one to
# compare this recipe's library with.
# 2026-11-17's profile served eb79fed (0.5.1; 1.11 to 1.13): trained on
# 0.5.1's code on 2026-11-17; 2026-11-13's lost 8.9% of its weight on that
# code. The malisx2 session's numbers then, its build of that code with it
# against 4636921 with 2026-11-13's (LTO and a profile in both, three
# rounds): God of War 17.89 against 18.00, Jak and Daxter 14.40 against
# 14.47, Castlevania 20.15 against 19.84, the ND Demo and Metroid Prime
# level, all within the spread; fitest 7/7 and 12/12 indirect, bctest 6/6,
# no GPU fault, no device lost, Castlevania's and Mario's shaders the same to
# the byte.
# 2026-11-13's profile served 4636921 (1.10): trained on f228314's code (upstream's main of 2026-11-12 merged, 17 commits
# after 0.5.0; Mesa 3b0e036) on an RG52 Mini on 2026-11-13, with the set named
# below. It goes with that code: 2026-11-08's profile lost the hot draw path
# on it (draw and prepare_draw of v7, 5.8% of its weight, the barriers,
# build_submit, pack_rsd, the image copies), and a loss like that cost God of
# War 3% on 0.4.0. The malisx2 session's numbers on the console, its build of
# this code with this profile against 0.5.0 with 2026-11-08's, three runs
# each with the order turned: Castlevania 19.06/19.17/19.32 against
# 18.78/18.83/18.86 (+1.9%) and 19.28/20.34/20.43 against 19.85/19.89/19.41
# (+1.5%), God of War 17.84/17.79/18.28 against 17.72/18.10/17.78, Jak and
# Daxter 14.40/14.45/14.51 against 14.39/14.60/14.47, the ND Demo and Metroid
# Prime within the spread, the same GPU memory, fitest 7/7 and 12/12
# indirect, bctest's 6 formats, no GPU fault.
# 2026-11-08's profile, trained on 0e4732c (0.4.0's code, Mesa 3b0e036) on
# 2026-11-08, was kept for 0.4.1: on its code only the functions that
# compile shaders and enumerate devices miss their data, the draw path is as
# it was (the malisx2 session on 2026-11-11, its build of this code against
# 0.4.0's: God of War 17.66/18.00 against 17.77-18.05, Jak and Daxter 14.29
# against 14.25-14.48, Castlevania level, fitest 7/7 and 12/12 indirect, no
# GPU fault), and for 0.5.0 with the FAU change (2026-11-12, its build of
# 86b16a8's code against 0.4.1's: God of War 18.21 against 18.25, ND Demo
# 47.59/46.81 against 46.77/46.84 and 50.69/49.59 against 50.53/49.69,
# Castlevania 19.59/19.55 against 19.03/18.97 (+3.0%) and 20.20/19.69 against
# 19.36/19.50 (+2.7%), fitest 7/7 and 12/12 indirect, no GPU fault; only the
# functions that compile shaders, make the device and the CSF half miss
# their data). It was trained with 2026-10-31's set: Azahar's Super Mario 3D Land and
# Luigi's Mansion from an empty pipeline cache; ARMSX2 started as ES does,
# 90 s each of God of War from a savestate on the ship, Jak and Daxter's
# intro and Jak and Daxter in game from the owner's save. Castlevania is left
# out of it, to measure with (docs/TODO.md). Against 11aba31 on 2026-11-06's
# profile, warm and 3 rounds: God of War 22.16/22.44/22.35 against
# 21.92/22.41/22.11 (+0.8%), Jak and Daxter 16.96/17.11/17.03 against
# 16.77/16.82/16.90 (+1.2%, every round), Castlevania within the spread,
# fitest 12/12 (direct and indirect draws, with IDVS and MALISX2_V7_IDVS=0),
# the same memory, no device lost, no GPU fault. 2026-11-06's profile loses
# 14% of its weight on this code (55 functions), and God of War is 3% slower
# with it. 2026-11-06's (trained on 083892f, Mesa a63666c) served 083892f and
# 11aba31: the malisx2 session measured 11aba31 on it against 71341b9
# (2026-11-07: God of War 1x 22.45/21.99/22.65 against 22.02/21.89/21.96, Jak
# and Daxter 16.84/16.79/16.89 against 16.87/16.82/16.85, Castlevania level,
# frames right, no GPU fault). 2026-11-05b's
# profile (of bde09ad) would lose 0.7% of its weight on 083892f (the register
# allocator: bi_register_allocate, bi_compile_variant, bi_lower_spill); on
# bde09ad the morning's profile of 2026-11-05 (of fd3408c) lost 0.1%,
# 2026-11-04's (of 467251a) 0.6%. 2026-10-31's
# profile (of 4c91f3c) lost 12% of its weight on this code (the v7 draw path,
# mali_v7_desc_prepare and mali_v7_desc_copy). A profile of older code loses
# the functions changed since: 2026-10-25's, of 077e853, had no data for
# fa1831a's draw path, and God of War on fa1831a against b1c114a was 0.7%
# faster with neither profiled, 4.5% with each on its own profile.
# Its file-local functions are named by the path of their source
# (Mesa's reach the compiler by absolute paths), so it is made for this tree
# at /home/ark/malisx2, where the chroot builds it, with the build directory
# in it (malisx2's docs/building.md).
PGO="malisx2/pgo/malisx2-20261216.profdata.gz"
PGO_SHA256="3b4fc669cd268651a1fa09fe804385bf2256d07b63500e443cc18c60a5ac82ac"
# Meson from its release, run from the tree: Debian trixie's 1.7.0 fails to
# write the build of the Rust crate Mesa makes of structured sources
# ("'CustomTargetIndex' object has no attribute 'subdir'"); 1.12.1 builds it.
MESON_TGZ="meson-1.12.1.tar.gz"
MESON_URL="https://github.com/mesonbuild/meson/releases/download/1.12.1/${MESON_TGZ}"
MESON_SHA256="ab0a6ca09f8ef70c564c8241fb5a23957886a0b53fb58412b5e07eaf07dba743"

if [ ! -d "Arkbuild_package_cache/${CHIPSET}" ]; then
  mkdir -p "Arkbuild_package_cache/${CHIPSET}"
fi

# This recipe and the profile: a change to either rebuilds it
RECIPE_SHA=$(cat build_malisx2.sh ${PGO} | sha1sum | cut -c1-12)
CACHE_KEY="${MALISX2_COMMIT}_${RECIPE_SHA}"

if [ -f "Arkbuild_package_cache/${CHIPSET}/malisx2.tar.gz" ] && \
   [ "$(cat Arkbuild_package_cache/${CHIPSET}/malisx2.commit 2>/dev/null)" == "${CACHE_KEY}" ]; then
    sudo tar -xvzpf "Arkbuild_package_cache/${CHIPSET}/malisx2.tar.gz"
fi

if [ ! -f "Arkbuild${MALISX2_LIB}" ]; then
    if [ "$(sha256sum ${PGO} | cut -c1-64)" != "${PGO_SHA256}" ]; then
        echo "The malisx2 PGO profile ${PGO} is missing or not the one this recipe names.  Stopping here."
        exit 1
    fi

    # Host-side fetch of the one commit
    sudo rm -rf "${MALISX2_SRC}"
    sudo mkdir -p "${MALISX2_SRC}"
    sudo chown "$(id -u):$(id -g)" "${MALISX2_SRC}"
    git -C "${MALISX2_SRC}" init -q
    git -C "${MALISX2_SRC}" remote add origin "${MALISX2_REMOTE}"
    git -C "${MALISX2_SRC}" fetch --depth=1 origin "${MALISX2_COMMIT}"
    verify_action
    git -C "${MALISX2_SRC}" checkout -q --force FETCH_HEAD
    verify_action
    # and Mesa at mesa/, at the commit malisx2's meson.build pins: since 0.5.1
    # branch rg52mini-20261117 of our fork of bmdhacks' armsx2-turnip (upstream
    # Mesa with his kraid changes; rg52mini-ra up to 1.10, our changes rebased
    # onto the November base). Ours are in the Bifrost register allocator: large shaders
    # that spill (Luigi's Mansion 2's, in Azahar) took minutes each and the game
    # never left its shader preload (f125984), and a round of allocation spills
    # for two failures, not one (17d9d33): that preload 119 -> 93 s, ARMSX2's
    # shaders of God of War and Jak and Daxter compile to the same code.
    MESA_COMMIT=$(sed -n "s/^mesa_commit = '\([0-9a-f]*\)'.*/\1/p" "${MALISX2_SRC}/meson.build")
    git init -q "${MALISX2_SRC}/mesa"
    git -C "${MALISX2_SRC}/mesa" fetch --depth=1 https://github.com/mamaich/armsx2-turnip-rg52mini.git "${MESA_COMMIT}"
    verify_action
    git -C "${MALISX2_SRC}/mesa" checkout -q --force FETCH_HEAD
    verify_action

    gunzip -c "${PGO}" > "${MALISX2_SRC}/malisx2.profdata"
    if [ "$(sha256sum Arkbuild_package_cache/${MESON_TGZ} 2>/dev/null | cut -c1-64)" != "${MESON_SHA256}" ]; then
        wget -t 3 -T 60 -O "Arkbuild_package_cache/${MESON_TGZ}" "${MESON_URL}"
    fi
    if [ "$(sha256sum Arkbuild_package_cache/${MESON_TGZ} | cut -c1-64)" != "${MESON_SHA256}" ]; then
        echo "${MESON_TGZ} did not download or has another checksum.  Stopping here."
        exit 1
    fi
    mkdir -p "${MALISX2_SRC}/.meson"
    tar -xzf "Arkbuild_package_cache/${MESON_TGZ}" -C "${MALISX2_SRC}/.meson" --strip-components=1
    sudo chown -R 1000:1000 "${MALISX2_SRC}"

    # bindgen and its libclang for the Rust bindings, mako and yaml for Mesa's
    # generators, ninja, the libraries it links; clang, lld and llvm for xtool
    # (the same clang, amd64), the LTO link and llvm-ar
    call_chroot "dpkg -s bindgen libclang-dev python3-mako python3-yaml ninja-build libdrm-dev libgbm-dev libudev-dev clang lld llvm >/dev/null 2>&1 || (apt-get -y update && eatmydata apt-get -y install bindgen libclang-dev python3-mako python3-yaml ninja-build libdrm-dev libgbm-dev libudev-dev clang lld llvm)"
    verify_action

    # Release (-O3) for the Cortex-A53, full LTO and the profile, linked by lld
    # (it does the LTO): Castlevania's 368 pipelines compile in 7.4 s with LTO
    # alone and in 7.7 s without either (docs/TODO.md).  llvm-ar archives the
    # LTO objects.
    msx_bin=/usr/lib/llvm-19/bin msx_cc=clang msx_cxx=clang++
    if setup_xtool; then
      mount_xtool
      msx_bin=${XTOOL_LLVM}/bin
      msx_cc=${msx_bin}/aarch64-linux-gnu-clang msx_cxx=${msx_bin}/aarch64-linux-gnu-clang++
    fi
    msx_flags="'-mcpu=cortex-a53','-fprofile-use=/home/ark/malisx2/malisx2.profdata','-Wno-profile-instr-unprofiled','-Wno-profile-instr-out-of-date','-Wno-backend-plugin'"
    msx_link="'-fuse-ld=lld','-fprofile-use=/home/ark/malisx2/malisx2.profdata'"
    call_chroot "set -e &&
        cd /home/ark/malisx2 &&
        export CC=${msx_cc} CXX=${msx_cxx} AR=${msx_bin}/llvm-ar &&
        python3 .meson/meson.py setup build-${UNIT} -Dbuildtype=release -Db_lto=true \
            -Dc_args=\"[${msx_flags}]\" -Dcpp_args=\"[${msx_flags}]\" \
            -Dc_link_args=\"[${msx_link}]\" -Dcpp_link_args=\"[${msx_link}]\" &&
        ninja -C build-${UNIT} -j\$(nproc) &&
        mkdir -p $(dirname ${MALISX2_LIB}) &&
        ${msx_bin}/llvm-strip -o ${MALISX2_LIB} build-${UNIT}/src/libvulkan_malisx2.so &&
        chmod 644 ${MALISX2_LIB}
    "
    msx_rc=$?
    umount_xtool
    (exit $msx_rc)
    verify_action
    # the source and the build are not for the image
    sudo rm -rf "${MALISX2_SRC}"

    sudo rm -f "Arkbuild_package_cache/${CHIPSET}/malisx2.tar.gz" "Arkbuild_package_cache/${CHIPSET}/malisx2.commit"
    sudo tar -czpf "Arkbuild_package_cache/${CHIPSET}/malisx2.tar.gz" Arkbuild$(dirname ${MALISX2_LIB})/
    echo "${CACHE_KEY}" > "Arkbuild_package_cache/${CHIPSET}/malisx2.commit"
fi
