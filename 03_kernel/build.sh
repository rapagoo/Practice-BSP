#!/bin/bash
# 커널(linux-6.6.y) 설정 + 빌드 → Image, Image.gz, sun50i-h618-orangepi-zero3.dtb
# 사용: LAB=~/embedded-linux-beagleplay-labs/kernel ./build.sh
# 주의: defconfig부터 다시 만들기 때문에 menuconfig로 따로 바꾼 설정은 사라짐
set -euo pipefail

LAB=${LAB:-$HOME/embedded-linux-beagleplay-labs/kernel}

export PATH=$HOME/x-tools/aarch64-training-linux-musl/bin:$PATH
export ARCH=arm64
export CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-}

# 1) 소스: stable 저장소에서 6.6 브랜치의 최신 상태만 받음
if [ ! -d "$LAB/linux" ]; then
    mkdir -p "$LAB"
    git clone --depth 1 --branch linux-6.6.y \
        https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux "$LAB/linux"
fi
cd "$LAB/linux"
make kernelversion

# 2) 설정: arm64 defconfig에서 SoC 지원은 Allwinner만 남김
make defconfig
for p in $(grep -oE '^\s*(menu)?config ARCH_\w+' arch/arm64/Kconfig.platforms | awk '{print $2}'); do
    ./scripts/config -d "$p"
done
./scripts/config -e ARCH_SUNXI
# 화면 출력(DRM)과 추가 패키지가 필요한 GCC 플러그인은 끔
./scripts/config -d DRM -d GCC_PLUGINS
make olddefconfig

# 3) 빌드
make -j"$(nproc)"

ls -lh arch/arm64/boot/Image arch/arm64/boot/Image.gz \
    arch/arm64/boot/dts/allwinner/sun50i-h618-orangepi-zero3.dtb
