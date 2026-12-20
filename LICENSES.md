## Licenses
dArkOS is a Linux distribution that is made up of many open-source components.  Components are provided under their respective licenses.  This distribution includes components licensed for non-commercial use only.

#### You are free to
* Share — copy and redistribute the material in any medium or format
* Adapt — remix, transform, and build upon the material

#### Under the following terms
* Attribution — You must give appropriate credit, provide a link to the license, and indicate if changes were made. You may do so in any reasonable manner, but not in any way that suggests the licensor endorses you or your use.
* ShareAlike — If you remix, transform, or build upon the material, you must distribute your contributions under the same license as the original.

### dArkOS Software
Copyright 2021-present dArkOS

Original software and scripts developed by the dArkOS team are licensed under the terms of the [MIT License](https://choosealicense.com/licenses/mit/).

### NPU UPSCALE models (RG52 Mini)
The neural networks trained for NPU UPSCALE (their weights, the `.rknn` models made from them and the scripts that make them) are under the MIT License too, for use in any project: see [npusr/models/LICENSE](npusr/models/LICENSE), which lists the files and what is not covered (TF-ESPCN and the earlier networks learned from it: Apache License 2.0).

#### Optional RG52 Metal dependencies

* [QuickJS](https://bellard.org/quickjs/) 2025-09-13-2, MIT.
* [SkiaSharp native Linux assets](https://www.nuget.org/packages/SkiaSharp.NativeAssets.Linux.NoDependencies/2.88.9) 2.88.9, MIT and bundled third-party notices. The build copies these and the QuickJS license into /usr/share/rg52-metal/licenses/.
* [Tektur](https://github.com/google/fonts/tree/main/ofl/tektur), SIL Open Font License 1.1. See [the bundled license](Emulationstation/metal/ui/media/OFL.txt).
