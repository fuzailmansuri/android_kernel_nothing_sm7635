# CandyKernel CLO

Candy-CLO includes fruity-aospa/calcite-clo through
7e37d280a4b649d22bcf233d6f2eed2e882a56bb, official KernelSU, and SUSFS.
The root implementation and SUSFS revisions are pinned in
`drivers/kernelsu/UPSTREAM`. SukiSU-specific features, including KPM,
are removed. Use the official KernelSU manager rather than SukiSU Nova.

`arch/arm64/configs/candy_defconfig` starts from the configuration embedded
in the supplied, booting `candykernel-6.1.176.zip`, with the new root
configuration applied. The legacy `vendor/sukisu_susfs.config` filename
remains available for existing build commands; its contents now enable
official KernelSU and SUSFS.

## Build and package

The CandyKernel CLO GitHub Actions workflow builds the Image using pinned
Android Clang r584948b. It runs on Candy-CLO pushes and can be run manually.
Build artifacts contain `candykernel-6.1.176.zip`, its SHA-256 checksum,
the resolved kernel configuration, and source revision information.
No release or tag is created automatically.

For a local Linux build with this toolchain on PATH:

```sh
make O=out ARCH=arm64 LLVM=1 LLVM_IAS=1 candy_defconfig
make O=out ARCH=arm64 LLVM=1 LLVM_IAS=1 headers_install
make O=out ARCH=arm64 LLVM=1 LLVM_IAS=1 -j2 Image
python3 scripts/package_candy.py out/arch/arm64/boot/Image dist/candykernel-6.1.176.zip
```

`.github/candy/anykernel-template.zip` preserves the supplied ZIP's
installer, tools, directory structure, and license. The old Image is
excluded, and the banner identifies official KernelSU. Packaging adds
only the freshly built Image at the original ZIP root.

## Verification scope

The supplied configuration has `CONFIG_SCHED_WALT=m`. The WALT source
updates are merged and their host self-test passes, but the reference
AnyKernel3 installer has `do.modules=0`: this ZIP does not install updated
WALT or vendor modules. Those require a matching module build and a
separate installation process.

Compilation does not establish that a kernel boots or removes a detector
finding. Validate the built kernel on the device and compare a fresh
report from the same detector. Installed manager visibility, ROM services,
ADB settings, and hardware attestation are separate from SUSFS integration.
