# kernel-manifest-termux

AOSP `common-android16-6.12` kernel manifest adapted for **native Termux (aarch64 / Bionic)** builds on Android phones.

```sh
repo init -u https://github.com/Gong-Mi/kernel-manifest-termux -b common-android16-6.12-aarch64-termux
repo sync -j4 --no-tags
python3 build/kernel/kleaf/termux/setup_host.py
build/kernel/kleaf/termux/bazel.sh build //common:kernel_aarch64
```

Or run `bootstrap-termux.sh` inside an empty workspace directory (`--install-deps` installs the Termux/TUR packages, `--sync` syncs and stages host providers).

## What differs from `android.googlesource.com/kernel/manifest` (`common-android16-6.12`)

| Official project | Treatment in this manifest | Reason |
|---|---|---|
| `kernel/common` | Kept from AOSP, pinned to `8eff909dd82da10a599468a514cc1ad07e90c3cc` | Unmodified ACK source |
| `kernel/build` | Replaced by `Gong-Mi/kernel-build-termux` (`common-android16-6.12-aarch64-termux`) | Bionic host platform/toolchain, Termux NDK/Clang 24/rustc 1.102 wiring |
| `kernel/prebuilts/build-tools` | Replaced by `Gong-Mi/prebuilts-kernel-build-tools-aarch64-termux` | Adds `termux/bin/` GKI certificate & boot image Python tools |
| `platform/prebuilts/build-tools` | Replaced by `Gong-Mi/prebuilts-build-tools-aarch64-termux` | Keeps Bazel Python/tool labels; `py3-cmd` is built natively by `setup_host.py` |
| `platform/system/tools/mkbootimg` | Kept from AOSP (`167f905b0c2bf311fedb039e8b30840176750ae8`) | Unmodified upstream source |
| `platform/external/{libcap,libcap-ng,pigz,zlib,zopfli}` | Kept from AOSP, pinned to verified commits | Unmodified host library sources |
| Bazel rule repos + local BCR | Kept from AOSP, pinned to verified commits | Offline registry metadata + bzlmod rules |
| `platform/prebuilts/clang/host/linux-x86` | Replaced by rules-only `Gong-Mi/prebuilts-clang-aarch64-termux` (12 rule files + NDK builtins/libunwind patch) | Kleaf loads its `kleaf/*.bzl` rules; x86_64 Clang binaries are not used |
| `prebuilts/rust`, `prebuilts/bazel/linux-x86_64`, `prebuilts/jdk/jdk11`, `prebuilts/gcc/...`, `prebuilts/ndk-r26`, `prebuilts/clang-tools` | Removed | Replaced by native Termux packages: `llvm-rust-system` (Clang/LLD 24, rustc 1.102, NDK r30), TUR `bazel8`, `openjdk-21`, `rust-bindgen`, `dwarves` |
| `termux_host/` (generated) | Created by `setup_host.py` | Native `depmod`/`modinfo` (`kmod`), `pahole`, shell wrappers, Bionic host headers and `libdw` links |

## Host prerequisites

- `llvm-rust-system` `24.0.0git+rust1.102.0+mold3.0.0-24`: https://github.com/Gong-Mi/termux-llvm-rust-mold/releases/tag/v24.0.0git-rust1.102.0-mold3.0.0-24 (128 MiB split pre-release; run `merge-and-install.sh` after downloading the parts)
- Native `kmod` `34.2-1`: https://github.com/Gong-Mi/termux-llvm-rust-mold/releases/tag/kmod-34.2-1
- Termux / TUR packages: `repo`, `git`, `python`, `clang`, `make`, `patch`, `openjdk-21`, `bazel8`, `dwarves`, `rust-bindgen`, `dtc`, `bc`, `bison`, `flex`, `m4`, `openssl-tool`, `lz4`, `xz-utils`, `zip`, `unzip`, `libarchive`, `termux-exec`.

## Scope

This manifest builds the public ACK `common-android16-6.12` GKI kernel (`//common:kernel_aarch64`).
It does not contain OEM kernel sources, vendor `.ko` modules, device boot images, or private signing keys.
