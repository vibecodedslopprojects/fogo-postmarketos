#!/bin/bash
# Host-side incremental kernel build for Motorola Moto G 5G (2024), fogo.
# Uses the persistent pmbootstrap Alpine native chroot + Clang 18 toolchain.
#
# Environment overrides:
#   SRC  kernel tree (default: /home/altam/android_kernel_motorola_sm6375)
#   CH   pmbootstrap native chroot (default: /home/altam/.local/var/pmbootstrap/chroot_native)
#   JOBS make job count (default: 6)
set -euo pipefail

SRC="${SRC:-/home/altam/android_kernel_motorola_sm6375}"
CH="${CH:-/home/altam/.local/var/pmbootstrap/chroot_native}"
TARGETS="${*:-Image modules dtbs}"
JOBS="${JOBS:-6}"

mkdir -p "$SRC/.output"
if [ ! -f "$SRC/.output/.config" ]; then
  cp /home/altam/.local/var/pmbootstrap/cache_git/pmaports/device/downstream/linux-motorola-fogo/config-motorola-fogo.aarch64 \
    "$SRC/.output/.config"
fi
if ! mountpoint -q "$CH/mnt/linux"; then
  sudo mount --bind "$SRC" "$CH/mnt/linux"
fi
exec pmbootstrap chroot -- sh -c "cd /mnt/linux && export PATH=/usr/local/fogo-clang-bin:\$PATH LLVM=1 && make O=.output ARCH=arm64 -j$JOBS KBUILD_BUILD_VERSION=${KBUILD_BUILD_VERSION:-4-postmarketOS} $TARGETS"
