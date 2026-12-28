#!/bin/bash
# TF-A(BL31) + U-Boot 빌드 → u-boot-sunxi-with-spl.bin
# 사용: LAB=~/embedded-linux-beagleplay-labs/bootloader ./build.sh
set -euo pipefail

LAB=${LAB:-$HOME/embedded-linux-beagleplay-labs/bootloader}
OUT=${OUT:-$LAB/build_uboot/a53}
HERE=$(cd "$(dirname "$0")" && pwd)

export PATH=$HOME/x-tools/aarch64-training-linux-musl/bin:$PATH
export CROSS_COMPILE=aarch64-linux-

# 1) TF-A: H618은 H616 플랫폼을 같이 씀
cd "$LAB/arm-trusted-firmware"
make ARCH=aarch64 PLAT=sun50i_h616 DEBUG=1 bl31
BL31=$(realpath build/sun50i_h616/debug/bl31.bin)

# 2) U-Boot: 보드 defconfig + 환경 변수 저장 위치 변경, config 명령 추가(uboot-defconfig.diff)
cd "$LAB/u-boot"

# sunxi 보드 코드가 ext4 환경 변수 위치를 모르는 문제 수정 (docs/troubleshooting.md #3)
for p in "$HERE"/patches/*.patch; do
    if git apply --reverse --check "$p" 2>/dev/null; then
        echo "already applied: $(basename "$p")"
    else
        git apply "$p" && echo "applied: $(basename "$p")"
    fi
done
mkdir -p "$OUT"
make O="$OUT" orangepi_zero3_defconfig
scripts/config --file "$OUT/.config" \
    --set-val  BOOTDELAY 3 \
    --enable   CMD_CONFIG \
    --disable  ENV_IS_IN_FAT \
    --disable  ENV_IS_IN_SPI_FLASH \
    --enable   ENV_IS_IN_EXT4 \
    --set-str  ENV_EXT4_INTERFACE mmc \
    --set-str  ENV_EXT4_DEVICE_AND_PART 0:2 \
    --set-str  ENV_EXT4_FILE /uboot.env
make O="$OUT" olddefconfig

# H616/H618용 SCP 펌웨어(crust)는 아직 없어 빈 파일로 대체
make O="$OUT" BL31="$BL31" SCP=/dev/null -j"$(nproc)"

ls -l "$OUT/u-boot-sunxi-with-spl.bin"
