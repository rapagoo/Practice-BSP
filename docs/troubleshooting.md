# 트러블슈팅

막힌 지점 → 원인 → 해결 순서로 기록합니다.

| # | 단계 | 증상 | 원인 | 해결 |
|---|---|---|---|---|
| 1 | 01 | `qemu-aarch64 hello` 실행 시 `Could not open '/lib/ld-musl-aarch64.so.1'` | x86 호스트에 aarch64 musl 동적 로더가 없음 | `qemu-aarch64 -L <툴체인 sysroot>`로 로더 위치 지정 |
| 2 | 02 | SD 이미지의 FAT32 파티션을 `fsck.fat`으로 검사하니 `Filesystem is FAT32 ... but has only 32699 clusters` 경고 | 128MiB에 기본 클러스터 크기(4KiB)를 쓰면 클러스터가 FAT32 최소치(65,525)보다 적음. | `mkfs.vfat -s 1`로 클러스터 512B → 258,077개 |
| 3 | 02 | 첫 SD 부팅: SPL·DRAM(1024 MiB)·BL31까지 정상, `Changed devicetree.` 다음 U-Boot 배너가 안 나오고 멈춤 ([로그](../02_bootloader/logs/01-hang-after-bl31.txt)) | 조사 중. BL31 → U-Boot(0x4a000000, EL2) 진입 직후 또는 U-Boot 콘솔 초기화 전에 멈춘 것으로 보임 | 조사 중. (A) U-Boot 초기 디버그 UART(`CONFIG_DEBUG_UART`, 0x05000000) 켬 → `<debug_uart>`도 안 찍힘. `crt0_64.S`의 `_main`이 가장 먼저 `debug_uart_init`을 부르므로, U-Boot가 `_main`에도 도달하지 못한 것으로 판단. (B) TF-A를 release 빌드로 → 같음. 다음: (D) TF-A를 안정 버전 lts-v2.14.14로, (E) TF-A lts-v2.14 + U-Boot v2026.07로 버전 조합 비교 |

## 예상되는 지점 (확인 전)

- WSL2에서 USB-TTL(`/dev/ttyUSB0`)과 SD 카드 리더가 보이지 않음 → usbipd로 연결하거나 Windows 쪽 도구 사용
- WSL2 기본 NAT 모드에서는 보드가 WSL 안의 TFTP 서버에 닿지 않음 → `.wslconfig`에 `networkingMode=mirrored`, 방화벽 UDP 69 허용
