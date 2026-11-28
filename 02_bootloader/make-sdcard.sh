#!/bin/bash
# 부팅용 SD 카드 만들기 (Orange Pi Zero 3 / Allwinner H618)
#   ./make-sdcard.sh image sd.img      → 이미지 파일 생성 (Windows에서 balenaEtcher로 굽기)
#   ./make-sdcard.sh device /dev/sdX   → SD 카드에 직접 쓰기 (기존 내용 모두 삭제)
#
# 파티션: 1MiB부터  p1 FAT32 128MB "boot"  /  p2 ext4 300MB "env" (U-Boot 환경 변수, mmc 0:2)
# 부트로더: 파일시스템이 아니라 카드 앞쪽 8KiB 위치에 raw로 기록 (Allwinner BROM 규칙)
set -euo pipefail

MODE=${1:?usage: $0 image <file> | device </dev/sdX>}
TARGET=${2:?target missing}
SPL=${SPL:-$HOME/embedded-linux-beagleplay-labs/bootloader/build_uboot/a53/u-boot-sunxi-with-spl.bin}

[ -f "$SPL" ] || { echo "not found: $SPL"; exit 1; }
# 부트로더가 첫 파티션(1MiB) 앞에 들어가야 함
[ $(( $(stat -c %s "$SPL") + 8192 )) -lt 1048576 ] || { echo "SPL too big for 1MiB gap"; exit 1; }

case "$MODE" in
  image)
    rm -f "$TARGET"
    truncate -s 512M "$TARGET"
    DEV=$(sudo losetup --find --show "$TARGET")
    trap 'sudo losetup -d "$DEV"' EXIT
    ;;
  device)
    DEV=$TARGET
    [ -b "$DEV" ] || { echo "not a block device: $DEV"; exit 1; }
    lsblk "$DEV"
    read -r -p "Erase ALL data on $DEV? type YES: " ok
    [ "$ok" = YES ] || exit 1
    sudo umount "${DEV}"* 2>/dev/null || true
    sudo dd if=/dev/zero of="$DEV" bs=1M count=16 conv=fsync
    ;;
  *) echo "unknown mode: $MODE"; exit 1 ;;
esac

# 1) 파티션 (DOS 레이블) — 교재의 cfdisk 단계를 스크립트로
sudo sfdisk "$DEV" <<PARTS
label: dos
1MiB,128MiB,c
,300MiB,83
PARTS
sudo blockdev --rereadpt "$DEV" 2>/dev/null || true
[ "$MODE" = image ] && { sudo losetup -d "$DEV"; DEV=$(sudo losetup --find --show --partscan "$TARGET"); }
P=$DEV; [[ "$DEV" =~ (loop|mmcblk|nvme) ]] && P=${DEV}p

# 2) 파일시스템 — U-Boot ext4는 metadata_csum 미지원
sudo mkfs.vfat -F 32 -n boot "${P}1"
sudo mkfs.ext4 -F -L env -O ^metadata_csum "${P}2"

# 3) 부트로더 — 8KiB 위치에 raw 기록 (파티션 작업 뒤에)
sudo dd if="$SPL" of="$DEV" bs=1k seek=8 conv=fsync,notrunc
sync
echo "done: $TARGET"
