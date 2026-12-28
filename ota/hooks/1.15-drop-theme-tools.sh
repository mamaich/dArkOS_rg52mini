#!/bin/bash
# 1.15 no longer has ThemeMaster or doster00's Theme Store, Display Tuner and Loading Picker in
# Options -> Tools: they do not work on this device, and the themes they offer are not made for its
# screen. The owner, 2026-12-28: an update removes them from /roms/tools too, unless the user has
# changed them.
#
# Each tool is a launcher and a folder beside it. A tool goes, launcher and folder, when every file
# of it is one we shipped (any version: ThemeMaster came from its author's master branch, unpinned,
# so every version in its history counts; doster00's from the zips 1.14 pinned) or one the tool
# writes itself (settings, logs, caches, downloads: TOOLS below). It stays, whole, when anything
# else is there: a file the user edited, pictures the user put in Loading Picker's gallery/ or
# Display Tuner's images/, a link. Display Tuner also stays when its helper is installed or its settings
# saved (displaytuner.service, /usr/local/bin/displaytuner, ~/.config/displaytuner.cfg): the
# adjustment it keeps applying could not be changed or undone without it. "Display Tuner -
# Update.sh", which we never shipped, means the user installed doster00's tools by hand: Display
# Tuner stays then too. Themes the tools installed are in /roms/themes and stay.
#
# Never fails the update. /roms is not in the root's snapshot: a rollback does not bring the tools
# back. Safe to run twice.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
T=/roms/tools
DT_SERVICE=/etc/systemd/system/displaytuner.service
DT_BIN=/usr/local/bin/displaytuner
DT_CFG=/home/ark/.config/displaytuner.cfg
[ -d "$T" ] || exit 0
python3 - "$T" "$DT_SERVICE" "$DT_BIN" "$DT_CFG" <<'PY' || true
import fnmatch, hashlib, os, shutil, sys

T, DT_SERVICE, DT_BIN, DT_CFG = sys.argv[1:5]

# name, launcher, folder, what the tool writes itself (relative to the folder; "x/" = all under x,
# a pattern matches in its own folder level). ThemeMaster: its settings, controls, logs, theme
# lists and previews, and what its versions wrote for debugging. Theme Store: the catalog and
# previews it downloads. Loading Picker: its downloads, and the online photos it keeps in gallery/
# when one is chosen (the chosen picture itself is /roms/launchimages/loading.jpg and stays).
TOOLS = [
    ("ThemeMaster", "ThemeMaster.sh", "ThemeMaster",
     ["ThemeMaster.log", "ThemeMaster.cfg", "paramcontrols.txt", "DEBUG.TXT", "debug_themes.txt",
      "debug_joyad.txt", "*.log", "*.version", "data/", "debug/"]),
    ("Theme Store", "Theme Store.sh", "themestore", ["log.txt", "apply.txt", "cache/"]),
    ("Display Tuner", "Display Tuner.sh", "displaytuner", ["log.txt", "install.txt"]),
    ("Loading Picker", "Loading Picker.sh", "loadingpicker",
     ["log.txt", "cache/", "gallery/picsum-*.jpg"]),
]

# The files we shipped: the first 16 hex digits of the SHA-256, and the path under roms/tools.
SHIPPED = """
54b599e0e7c624b4 Display Tuner.sh
388271682b8c215d Loading Picker.sh
9da3e74baeb57554 Theme Store.sh
1045f3d1053a1948 ThemeMaster.sh
198ea28dddcbf434 ThemeMaster.sh
1a56e5606a8e0efb ThemeMaster.sh
24aea1811a44182e ThemeMaster.sh
84452a07728f76de ThemeMaster.sh
8a5f6d667799a1fc ThemeMaster.sh
936e871644f11b5c ThemeMaster.sh
b9de04577ea73b50 ThemeMaster.sh
f3881ed8c90be82b ThemeMaster.sh
d65165279105ca67 ThemeMaster/.DS_Store
62d3fbd3968447c8 ThemeMaster/All_Black.dialogrc
45074ef3eeb95d24 ThemeMaster/All_White.dialogrc
498828ee66603994 ThemeMaster/Black_on_White.dialogrc
01d20d6a0512aedb ThemeMaster/ThemeMaster
0537c106fe8ad3c4 ThemeMaster/ThemeMaster
070708549638e4b4 ThemeMaster/ThemeMaster
087d9e983cf3ed42 ThemeMaster/ThemeMaster
0bc3feeb2a296f43 ThemeMaster/ThemeMaster
0bee4cff6c27e00b ThemeMaster/ThemeMaster
0fa37b3751af7d02 ThemeMaster/ThemeMaster
1522931211e19466 ThemeMaster/ThemeMaster
1696b6e6e9746a95 ThemeMaster/ThemeMaster
177b845a36734445 ThemeMaster/ThemeMaster
184d452d3010c494 ThemeMaster/ThemeMaster
1a5fe1b53de8e08b ThemeMaster/ThemeMaster
1c6c0a71418531d8 ThemeMaster/ThemeMaster
1e14263a4221695b ThemeMaster/ThemeMaster
1f3dc09349a75737 ThemeMaster/ThemeMaster
260f9ef4fddce33a ThemeMaster/ThemeMaster
26891a666e189c90 ThemeMaster/ThemeMaster
276f3b1b23c22fa0 ThemeMaster/ThemeMaster
2a45c483bdc976f5 ThemeMaster/ThemeMaster
2bb481e99776ee3b ThemeMaster/ThemeMaster
2d4adfa43fd4eb24 ThemeMaster/ThemeMaster
347d330ae5eae4a6 ThemeMaster/ThemeMaster
365ef901c482d61f ThemeMaster/ThemeMaster
3a5b4007c63e9232 ThemeMaster/ThemeMaster
3c4741023e561f64 ThemeMaster/ThemeMaster
47122b2a8a36bb73 ThemeMaster/ThemeMaster
478a3545397beaf4 ThemeMaster/ThemeMaster
483c42fad697f43b ThemeMaster/ThemeMaster
498d8eef035f0ff9 ThemeMaster/ThemeMaster
4acd097251216126 ThemeMaster/ThemeMaster
4bd8aa1d845fed0b ThemeMaster/ThemeMaster
4c6693471429e81c ThemeMaster/ThemeMaster
508ece99c2f1f63a ThemeMaster/ThemeMaster
53c365ffe65e7ac8 ThemeMaster/ThemeMaster
55d66e70728b6a45 ThemeMaster/ThemeMaster
5abe5f55b3b8a9d3 ThemeMaster/ThemeMaster
5c606d4de9dc2a89 ThemeMaster/ThemeMaster
63b5441f594636d7 ThemeMaster/ThemeMaster
64cf03cdd7db1f8f ThemeMaster/ThemeMaster
6662d3e145e6a33f ThemeMaster/ThemeMaster
6aafca98a5b9b87a ThemeMaster/ThemeMaster
6b968b1bbe3dc8da ThemeMaster/ThemeMaster
6df12fbc001bc59a ThemeMaster/ThemeMaster
6edca911a95441b4 ThemeMaster/ThemeMaster
6fe6fced760c69eb ThemeMaster/ThemeMaster
75e077453618275d ThemeMaster/ThemeMaster
7705165c021e2a31 ThemeMaster/ThemeMaster
77ba1d76a6651e9e ThemeMaster/ThemeMaster
7afa11f3ae5e846f ThemeMaster/ThemeMaster
7e3b8074d03bcb33 ThemeMaster/ThemeMaster
82eb3a9172c78f97 ThemeMaster/ThemeMaster
830c2807df7c2e25 ThemeMaster/ThemeMaster
833d039ced9d84da ThemeMaster/ThemeMaster
87e8b6ea0594f5ac ThemeMaster/ThemeMaster
8ad7f98904615ef5 ThemeMaster/ThemeMaster
8bab039ceec7e309 ThemeMaster/ThemeMaster
8e5f47f43dd04e42 ThemeMaster/ThemeMaster
951a746cac2958d3 ThemeMaster/ThemeMaster
95f1ca426a2f785d ThemeMaster/ThemeMaster
96dc183702b0e5d4 ThemeMaster/ThemeMaster
9cb83323a00a1a84 ThemeMaster/ThemeMaster
9fbe58680db46adb ThemeMaster/ThemeMaster
a0ff6b87ae23de44 ThemeMaster/ThemeMaster
a10949f7113deec2 ThemeMaster/ThemeMaster
a5134eb7c924d049 ThemeMaster/ThemeMaster
a93c3917404fee5f ThemeMaster/ThemeMaster
aa23762e9eab416b ThemeMaster/ThemeMaster
accfd850a38afff4 ThemeMaster/ThemeMaster
ae79d04cf1a7a5a0 ThemeMaster/ThemeMaster
b0ba7a3303184e6d ThemeMaster/ThemeMaster
b4369a4804c579ea ThemeMaster/ThemeMaster
b5492710462b84aa ThemeMaster/ThemeMaster
b573627c55b11498 ThemeMaster/ThemeMaster
b7471e192ebacf93 ThemeMaster/ThemeMaster
bfe44858d375ab3a ThemeMaster/ThemeMaster
c1a0525d8bdb5804 ThemeMaster/ThemeMaster
c349fa54ebc013a2 ThemeMaster/ThemeMaster
c5cb5bf46d56bd27 ThemeMaster/ThemeMaster
c5fbc0916bf023c5 ThemeMaster/ThemeMaster
c879320a289cf46c ThemeMaster/ThemeMaster
ce7b8fe05ea7803e ThemeMaster/ThemeMaster
d0663806c37ee543 ThemeMaster/ThemeMaster
d0d1870779481581 ThemeMaster/ThemeMaster
d21045d0e5de5fdd ThemeMaster/ThemeMaster
d6b8026bfea58d3b ThemeMaster/ThemeMaster
d76e6c83dd6ff17a ThemeMaster/ThemeMaster
d999a8f28b4e011c ThemeMaster/ThemeMaster
dac182311502ff1f ThemeMaster/ThemeMaster
dd8f105b1be63a14 ThemeMaster/ThemeMaster
df7c8addc9e6e134 ThemeMaster/ThemeMaster
dfe565f86db7f6e2 ThemeMaster/ThemeMaster
e0c4890711079b65 ThemeMaster/ThemeMaster
e1e189fbb1517748 ThemeMaster/ThemeMaster
e2b319a49934fb0d ThemeMaster/ThemeMaster
e3793c84f778f675 ThemeMaster/ThemeMaster
e532f8b7610947ce ThemeMaster/ThemeMaster
e96cb622a45e0379 ThemeMaster/ThemeMaster
e9eb9aef3623fe0d ThemeMaster/ThemeMaster
ebc5ce174046c260 ThemeMaster/ThemeMaster
efa5e9916a063fb3 ThemeMaster/ThemeMaster
f045e142dff15523 ThemeMaster/ThemeMaster
f072e22dc8aa58cc ThemeMaster/ThemeMaster
f0e4ccdaab9fa058 ThemeMaster/ThemeMaster
f1dcc6c304195122 ThemeMaster/ThemeMaster
f3d6666950392c7e ThemeMaster/ThemeMaster
f4c344d023b8a837 ThemeMaster/ThemeMaster
f60fec2ca8868666 ThemeMaster/ThemeMaster
f80260e349f04495 ThemeMaster/ThemeMaster
f8a1b1fd1e8e78a8 ThemeMaster/ThemeMaster
f8da8236966959c9 ThemeMaster/ThemeMaster
f96c8e18078ceb9b ThemeMaster/ThemeMaster
fafd8d616c23ec9a ThemeMaster/ThemeMaster
fbaa9fc8bc8b4ec5 ThemeMaster/ThemeMaster
ff51141d96cf00a8 ThemeMaster/ThemeMaster
ff63bdb7338b4d58 ThemeMaster/ThemeMaster
27577ed2ce2a1870 ThemeMaster/ThemeMaster.log
b6e69072d2ced09e ThemeMaster/ThemeMaster.nfo
cb80145691b2611d ThemeMaster/White_on_Black.dialogrc
6d1c110ae072faa8 ThemeMaster/anbernic_controls
0009e3314a853f27 ThemeMaster/changelog
053cbe847b4a6cee ThemeMaster/changelog
0888aea0e15d9203 ThemeMaster/changelog
0a0cc7e98e79e605 ThemeMaster/changelog
0bbeb260b9f3a0a3 ThemeMaster/changelog
0c52d0f9cc5360cc ThemeMaster/changelog
0d5835cc4c6f4f1f ThemeMaster/changelog
10578a7f6071ec2f ThemeMaster/changelog
149ffb2a51de27f2 ThemeMaster/changelog
1b66a7484497964f ThemeMaster/changelog
2d525c192f702053 ThemeMaster/changelog
2f7ee0d7e24b5154 ThemeMaster/changelog
325798a97fca7470 ThemeMaster/changelog
3bf27c0bbe834258 ThemeMaster/changelog
3cb20e0522c31fbd ThemeMaster/changelog
40d5e7d142ee187c ThemeMaster/changelog
4638d43940fc0c45 ThemeMaster/changelog
4b88726e855336af ThemeMaster/changelog
4d929fa2b01b41f7 ThemeMaster/changelog
557ad71c07e67b13 ThemeMaster/changelog
5664fa6c2ab109a5 ThemeMaster/changelog
56d2260a1d9edcb6 ThemeMaster/changelog
5a31a08689a6e293 ThemeMaster/changelog
6072bf26dd17c80e ThemeMaster/changelog
61e3d0976a55e891 ThemeMaster/changelog
65571a59dbbcd0ca ThemeMaster/changelog
699ff73d551bc063 ThemeMaster/changelog
6c3c5e3fd1c79f31 ThemeMaster/changelog
6e2e4dea0f730aba ThemeMaster/changelog
763ad8aae665bf4d ThemeMaster/changelog
782b4ba1341537c4 ThemeMaster/changelog
788ab412bc9558a5 ThemeMaster/changelog
7e8f6676a98b929a ThemeMaster/changelog
7f22e02ba3d4a3ce ThemeMaster/changelog
8002f1cae5e7158e ThemeMaster/changelog
82a19773c229ef3d ThemeMaster/changelog
84c05fd35042dbce ThemeMaster/changelog
869b43495fc2cff3 ThemeMaster/changelog
86f27495815cf584 ThemeMaster/changelog
87884fb0fb5ccdfb ThemeMaster/changelog
8a6bf04b1416315a ThemeMaster/changelog
8a7e1b610b7df029 ThemeMaster/changelog
8b35d5f37a73feeb ThemeMaster/changelog
91882a67abf1649e ThemeMaster/changelog
920835c7d7ad588d ThemeMaster/changelog
9521ff4ba110dfbd ThemeMaster/changelog
95d08c25f45044cc ThemeMaster/changelog
998263266634537c ThemeMaster/changelog
a4d8236cc8f05466 ThemeMaster/changelog
a76a315935e8de8d ThemeMaster/changelog
a92533f67d011019 ThemeMaster/changelog
a9a5c0386a0f9c7c ThemeMaster/changelog
adde052dbb1ee312 ThemeMaster/changelog
af263d8ad7a1be5a ThemeMaster/changelog
afbc397ea6118eb5 ThemeMaster/changelog
b23409addd3bc24b ThemeMaster/changelog
b67d99f7b0dac8df ThemeMaster/changelog
b76706d7b8a5e5a5 ThemeMaster/changelog
b8df8d616619c6fb ThemeMaster/changelog
bb76b5cf435fc413 ThemeMaster/changelog
bec9afc9c97e870e ThemeMaster/changelog
c1e704927a3f4fc8 ThemeMaster/changelog
c3a7fd8cde7f065b ThemeMaster/changelog
c7b363e08f304243 ThemeMaster/changelog
c7e13dddc96f2f66 ThemeMaster/changelog
c8a114136082f369 ThemeMaster/changelog
cc93ccf7279c1eb3 ThemeMaster/changelog
cd7d0fbf7fff9443 ThemeMaster/changelog
cd92930bb7e1c726 ThemeMaster/changelog
d065afff20732ba6 ThemeMaster/changelog
d1903fa2e0e99dab ThemeMaster/changelog
d524c8c2ab50386a ThemeMaster/changelog
d851de07706875e0 ThemeMaster/changelog
dc06779feeedba49 ThemeMaster/changelog
dd083227028e97d2 ThemeMaster/changelog
e4287078f98cce68 ThemeMaster/changelog
e85c3bc747581a01 ThemeMaster/changelog
ea44776f6477afaa ThemeMaster/changelog
f6c2b7a966072c8b ThemeMaster/changelog
8c71256faefff2e7 ThemeMaster/controls
c6e7808ebef44df5 ThemeMaster/controls
ca2d26aac6b1cac0 ThemeMaster/controls
dcb2cbaade419374 ThemeMaster/controls
23adbbfb3f8db647 ThemeMaster/gallery.data
da945b6428b8e084 ThemeMaster/gallery.data
21d78607466ed384 ThemeMaster/gamecontrollerdb.txt
4404b9aab2229c59 ThemeMaster/helper
59d712ceb43c7c7b ThemeMaster/helper
7be5bb389808ef9d ThemeMaster/helper
eb6eeab073bcdcb7 ThemeMaster/helper
012cf2bf88eaf509 ThemeMaster/image-viewer
144be63a07429fb7 ThemeMaster/image-viewer
6aa9dd25ed1b2ae9 ThemeMaster/image-viewer
a2a73784d56da93a ThemeMaster/image-viewer
a384f55b8ab49d8c ThemeMaster/image-viewer
2071e100d7534c2e ThemeMaster/image-viewer-legacy
a2a73784d56da93a ThemeMaster/image-viewer-legacy
5a5d905d529ca249 ThemeMaster/oga_controls
ab15c4a8c5c1b622 ThemeMaster/oga_controls
365e007e56dbc86c ThemeMaster/ogs_controls
1b3111b09b8aee8e ThemeMaster/tm-joypad
231621ee36555cd5 ThemeMaster/tm-joypad
337b031284577451 ThemeMaster/tm-joypad
35172ea3a4d7ab7f ThemeMaster/tm-joypad
4018704aaa80961f ThemeMaster/tm-joypad
66d50a34608868ae ThemeMaster/tm-joypad
69221d30684d92ab ThemeMaster/tm-joypad
6eaaa9984942560e ThemeMaster/tm-joypad
71f2e9f6280f7123 ThemeMaster/tm-joypad
72b543c488e1b89f ThemeMaster/tm-joypad
9b5dac2a696f3a1d ThemeMaster/tm-joypad
aa4803b4adfe7f17 ThemeMaster/tm-joypad
b4e71aa246987d30 ThemeMaster/tm-joypad
bb4579d1972e911d ThemeMaster/tm-joypad
c139667675f078b1 ThemeMaster/tm-joypad
d7effbea567701f5 ThemeMaster/tm-joypad
0d5f5713508ff828 ThemeMaster/tm-joypad-helper
b82fba70f4f052ea ThemeMaster/tm-joypad-helper
912642d53b0e39fa ThemeMaster/tm-viewer
02569265cd10a7f0 ThemeMaster/updater
07f40f4e7c11ece1 ThemeMaster/updater
0bf94522d5d4f25c ThemeMaster/updater
0c776eb129d5ea7c ThemeMaster/updater
0d2a46c2a54b8e3a ThemeMaster/updater
159e46b6a388354d ThemeMaster/updater
17ed58aa1ac75943 ThemeMaster/updater
1cf92e0c7b52fa2a ThemeMaster/updater
1e05ce1f6d1762a1 ThemeMaster/updater
2680dadbb507f8ae ThemeMaster/updater
33d60f926db84b52 ThemeMaster/updater
3641c49afd542ba4 ThemeMaster/updater
369028f68a3ce0e4 ThemeMaster/updater
384b34f951c4260a ThemeMaster/updater
3b1a6690e1f4b0e9 ThemeMaster/updater
3c2dbc9afe153047 ThemeMaster/updater
40c40c40338633b2 ThemeMaster/updater
427f2a0096055c2f ThemeMaster/updater
50a0ac8bb6b1ebea ThemeMaster/updater
5398e380e2fd9a22 ThemeMaster/updater
5439d9d97ec4bf13 ThemeMaster/updater
57483ac06cf963b1 ThemeMaster/updater
5bb1b002412d7319 ThemeMaster/updater
5e2dc19f42a85387 ThemeMaster/updater
6ccac4b9204c2337 ThemeMaster/updater
6ce9e7897991ef28 ThemeMaster/updater
6e10683d4d390328 ThemeMaster/updater
7372f651799f96d6 ThemeMaster/updater
762c11a3fea28d24 ThemeMaster/updater
766b9874030fab2e ThemeMaster/updater
7a625778a24feecf ThemeMaster/updater
7cc5dfb8db762896 ThemeMaster/updater
7f18b102e192ddd2 ThemeMaster/updater
82c62d1b00f83864 ThemeMaster/updater
885fef66c4e52f3a ThemeMaster/updater
88b1496f9169a246 ThemeMaster/updater
8a70f0b5334e6598 ThemeMaster/updater
90c64558fe1334e8 ThemeMaster/updater
958fad660f237d80 ThemeMaster/updater
95e94872d2c9303d ThemeMaster/updater
9dbfb5a55a2698cb ThemeMaster/updater
a1c67b0fa88cddbd ThemeMaster/updater
a99f48b87a183d11 ThemeMaster/updater
aa7ce17f72873009 ThemeMaster/updater
aba4b22efea00f82 ThemeMaster/updater
ac22620291c4c2f4 ThemeMaster/updater
ad2693edf0db944a ThemeMaster/updater
b03fd5498549d81c ThemeMaster/updater
b61c64205627fe8e ThemeMaster/updater
bcc648aee49c4724 ThemeMaster/updater
bfd644700f5c303e ThemeMaster/updater
c20c4d2d8941b5af ThemeMaster/updater
c210dce0334eb355 ThemeMaster/updater
c3f3c18d82747a07 ThemeMaster/updater
c5438cb669ba0be2 ThemeMaster/updater
cbfd7bb597bc519b ThemeMaster/updater
d46daa69a236b4e4 ThemeMaster/updater
d83401368c06a07e ThemeMaster/updater
da94b9233e9f4799 ThemeMaster/updater
deb9513e9231ca01 ThemeMaster/updater
e75a6b194af74ea1 ThemeMaster/updater
e8ead576cd588a7e ThemeMaster/updater
eb1a4883ec4656b6 ThemeMaster/updater
eb5f8992388a098a ThemeMaster/updater
eb639b8b96319036 ThemeMaster/updater
f1183184a091f538 ThemeMaster/updater
f178b363acb5a800 ThemeMaster/updater
f66d83735328d135 ThemeMaster/updater
fa167da467c66f15 ThemeMaster/updater
4d1348a793381fcc displaytuner/CHANGELOG.md
68dd2ea816c02387 displaytuner/LICENSE
8e23087247bbfec8 displaytuner/Makefile
5b2545c6968c9823 displaytuner/README.md
ee5970e404855ee0 displaytuner/displaytuner
471fb580c9340e1c displaytuner/images/PUT-YOUR-PICTURES-HERE.txt
331eeff11861d82a displaytuner/src/lut.c
3595692ed158f602 displaytuner/src/lut.h
c7b3a6833e130cc8 displaytuner/src/main.c
3460f30c1fec5747 displaytuner/src/scene.c
baea74f0446e7966 displaytuner/src/scene.h
594c2fe35d49488b displaytuner/src/stb_image.h
ecd30b05e0dd4fea displaytuner/src/stb_truetype.h
7fb224c8a2d8abec displaytuner/src/studio.c
f7db638c43d01d18 displaytuner/src/studio.h
d31d8a1eed195659 displaytuner/src/ui.c
6b033a0c7d26deac displaytuner/src/ui.h
68dd2ea816c02387 loadingpicker/LICENSE
268fb695d1d30ceb loadingpicker/Makefile
92beeadbd9522656 loadingpicker/README.md
4b9efe941aaf43e3 loadingpicker/loadingpicker
ce23994ab25708ce loadingpicker/src/main.c
594c2fe35d49488b loadingpicker/src/stb_image.h
ecd30b05e0dd4fea loadingpicker/src/stb_truetype.h
d31d8a1eed195659 loadingpicker/src/ui.c
6b033a0c7d26deac loadingpicker/src/ui.h
68dd2ea816c02387 themestore/LICENSE
2d48a845c39ebda2 themestore/Makefile
e2ce9982d1cf4b87 themestore/README.md
f06343a1c856efab themestore/data/catalog.md
477ac696079d1cb2 themestore/data/extra.md
179564bb90be8106 themestore/src/main.c
594c2fe35d49488b themestore/src/stb_image.h
ecd30b05e0dd4fea themestore/src/stb_truetype.h
a6ef5871301565d5 themestore/src/store.c
41d4461e98da8cd9 themestore/src/store.h
d31d8a1eed195659 themestore/src/ui.c
6b033a0c7d26deac themestore/src/ui.h
31799b577da22503 themestore/themestore
"""
known = {}
for line in SHIPPED.split("\n"):
    if line.strip():
        s, p = line.split(" ", 1)
        known.setdefault(p, set()).add(s)


def sha16(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()[:16]


def own(rel, writes):
    for w in writes:
        if w.endswith("/"):
            if rel.startswith(w):
                return True
        elif "*" in w:
            if rel.count("/") == w.count("/") and fnmatch.fnmatchcase(rel, w):
                return True
        elif rel == w:
            return True
    return False


def why_kept(name, launcher, folder, writes):
    """None when the tool is as shipped; else what is the user's."""
    L, D = os.path.join(T, launcher), os.path.join(T, folder)
    if os.path.islink(L) or os.path.islink(D):
        return "a link"
    if os.path.lexists(L):
        if not os.path.isfile(L):
            return launcher + " is not a file"
        if sha16(L) not in known.get(launcher, ()):
            return launcher + " changed"
    if os.path.lexists(D):
        if not os.path.isdir(D):
            return folder + " is not a folder"
        for top, dirs, files in os.walk(D):
            for x in dirs + files:
                p = os.path.join(top, x)
                rel = os.path.relpath(p, D)
                if os.path.islink(p):
                    return "%s/%s is a link" % (folder, rel)
                if x in dirs:
                    continue
                if own(rel, writes):
                    continue
                key = folder + "/" + rel
                if key not in known:
                    return "%s is not ours" % key
                if sha16(p) not in known[key]:
                    return "%s changed" % key
    if name == "Display Tuner":
        for p in (DT_SERVICE, DT_BIN, DT_CFG):
            if os.path.lexists(p):
                return "in use (%s)" % p
        if os.path.lexists(os.path.join(T, "Display Tuner - Update.sh")):
            return "installed by hand (Display Tuner - Update.sh)"
    return None


for name, launcher, folder, writes in TOOLS:
    L, D = os.path.join(T, launcher), os.path.join(T, folder)
    if not os.path.lexists(L) and not os.path.lexists(D):
        continue
    try:
        why = why_kept(name, launcher, folder, writes)
    except OSError as ex:
        why = "cannot read (%s)" % ex
    if why:
        print("  %s kept: %s" % (name, why))
        continue
    try:
        if os.path.lexists(D):
            shutil.rmtree(D)
        if os.path.lexists(L):
            os.unlink(L)
        print("  %s removed" % name)
    except OSError as ex:
        print("  %s: removing failed (%s)" % (name, ex))
PY
exit 0
