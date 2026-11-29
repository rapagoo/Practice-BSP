# 트러블슈팅

막힌 지점 → 원인 → 해결 순서로 기록합니다.

| # | 단계 | 증상 | 원인 | 해결 |
|---|---|---|---|---|
| 1 | 01 | `qemu-aarch64 hello` 실행 시 `Could not open '/lib/ld-musl-aarch64.so.1'` | x86 호스트에 aarch64 musl 동적 로더가 없음 | `qemu-aarch64 -L <툴체인 sysroot>`로 로더 위치 지정 |
| 2 | 02 | SD 이미지의 FAT32 파티션을 `fsck.fat`으로 검사하니 `Filesystem is FAT32 ... but has only 32699 clusters` 경고 | 128MiB에 기본 클러스터 크기(4KiB)를 쓰면 클러스터가 FAT32 최소치(65,525)보다 적음. | `mkfs.vfat -s 1`로 클러스터 512B → 258,077개 |
| 3 | 02 | 첫 SD 부팅: SPL·DRAM(1024 MiB)·BL31까지 정상, `Changed devicetree.` 다음 U-Boot 배너가 안 나오고 멈춤 ([로그](../02_bootloader/logs/01-hang-after-bl31.txt)) | 조사 중 | 조사 중. 디버그 UART(`CONFIG_DEBUG_UART`)를 켠 진단 이미지는 SPL 배너까지 포함해 **아무 출력도 없었음** → 진단 방법 자체가 잘못됨(아래 4번). 디버그 UART 없이 버전 조합만 바꾼 이미지로 원본 이미지로 다시 확인 → 같은 지점까지 정상 출력(연결 문제 아님). (D2) TF-A lts-v2.14.14 release → 같은 곳에서 멈춤([로그](../02_bootloader/logs/02-tfa-lts-same-hang.txt)), **TF-A 버전은 원인 아님**. (E2) U-Boot v2026.07 → 같은 곳에서 멈춤([로그](../02_bootloader/logs/03-uboot-2026.07-same-hang.txt)), **U-Boot v2026.10만의 문제도 아님**. 다음: (G) 설정 변경 없는 기본 `orangepi_zero3_defconfig`, (F) 같은 U-Boot를 GCC 14로 빌드해 툴체인 비교 |
| 4 | 02 | 진단용으로 `CONFIG_DEBUG_UART`를 켠 이미지는 SPL 배너조차 안 나옴 | 디버그 UART 설정은 SPL에도 적용되는데, sunxi SPL은 맨 처음 `debug_uart_init`을 부를 때 아직 UART 클럭·핀 설정 전이라 출력이 안 되거나 멈출 수 있음 (`DEBUG_UART_BOARD_INIT` 꺼져 있었음) — 추정 | 진단 빌드에서 디버그 UART를 빼고 다시 만듦. 원본 이미지로 시리얼 연결부터 재확인 |

## 예상되는 지점 (확인 전)

- WSL2에서 USB-TTL(`/dev/ttyUSB0`)과 SD 카드 리더가 보이지 않음 → usbipd로 연결하거나 Windows 쪽 도구 사용
- WSL2 기본 NAT 모드에서는 보드가 WSL 안의 TFTP 서버에 닿지 않음 → `.wslconfig`에 `networkingMode=mirrored`, 방화벽 UDP 69 허용
