#!/bin/bash
# 부팅용 SD 카드 만들기 (Orange Pi Zero 3 / Allwinner H618)
#   ./make-sdcard.sh image sd.img      → 이미지 파일 생성, sudo 불필요 (Windows에서 balenaEtcher 등으로 굽기)
#   ./make-sdcard.sh device /dev/sdX   → SD 카드에 직접 쓰기 (기존 내용 모두 삭제, sudo 필요)
#
# 배치: 0~8KiB MBR | 8KiB~ u-boot-sunxi-with-spl.bin | 1MiB~ p1 FAT32 128MiB "boot" | p2 ext4 300MiB "env"
# Allwinner BROM은 파일시스템이 아니라 카드 앞 8KiB 위치에서 부트로더를 읽는다.
set -euo pipefail

MODE=${1:?usage: $0 image <file> | device </dev/sdX>}
TARGET=${2:?target missing}
SPL=${SPL:-$HOME/embedded-linux-beagleplay-labs/bootloader/build_uboot/a53/u-boot-sunxi-with-spl.bin}

P1_START=$((1 * 1024 * 1024));   P1_SIZE=$((128 * 1024 * 1024))
P2_START=$((P1_START + P1_SIZE)); P2_SIZE=$((300 * 1024 * 1024))
IMG_SIZE=$((P2_START + P2_SIZE))

[ -f "$SPL" ] || { echo "not found: $SPL"; exit 1; }
[ $(( $(stat -c %s "$SPL") + 8192 )) -lt "$P1_START" ] || { echo "SPL too big for 1MiB gap"; exit 1; }

partition() {   # $1: 파일 또는 블록 장치
  sfdisk --quiet "$1" <<PARTS
label: dos
start=$((P1_START / 512)), size=$((P1_SIZE / 512)), type=c
start=$((P2_START / 512)), size=$((P2_SIZE / 512)), type=83
PARTS
}

case "$MODE" in
  image)
    rm -f "$TARGET"; truncate -s "$IMG_SIZE" "$TARGET"
    partition "$TARGET"
    # 파티션 위치(offset)에 바로 파일시스템 생성 — 루프 장치, sudo 불필요
    mkfs.vfat -F 32 -s 1 -n boot --offset=$((P1_START / 512)) "$TARGET" $((P1_SIZE / 1024)) >/dev/null
    mkfs.ext4 -q -F -L env -O ^metadata_csum,^orphan_file -E offset=$P2_START "$TARGET" $((P2_SIZE / 1024))k
    DEV=$TARGET
    ;;
  device)
    DEV=$TARGET
    [ -b "$DEV" ] || { echo "not a block device: $DEV"; exit 1; }
    lsblk "$DEV"
    read -r -p "Erase ALL data on $DEV? type YES: " ok
    [ "$ok" = YES ] || exit 1
    sudo umount "${DEV}"* 2>/dev/null || true
    sudo dd if=/dev/zero of="$DEV" bs=1M count=16 conv=fsync status=none
    partition "$DEV"   # sfdisk가 파티션 테이블을 다시 읽게 함
    P=$DEV; [[ "$DEV" =~ (mmcblk|nvme) ]] && P=${DEV}p
    sudo mkfs.vfat -F 32 -s 1 -n boot "${P}1"
    sudo mkfs.ext4 -F -L env -O ^metadata_csum,^orphan_file "${P}2"   # U-Boot ext4는 metadata_csum 미지원
    ;;
  *) echo "unknown mode: $MODE"; exit 1 ;;
esac

# 부트로더를 8KiB 위치에 raw 기록 (파티션·파일시스템 작업 뒤에)
SUDO=; [ "$MODE" = device ] && SUDO=sudo
$SUDO dd if="$SPL" of="$DEV" bs=1k seek=8 conv=fsync,notrunc status=none
sync
echo "done: $TARGET"
