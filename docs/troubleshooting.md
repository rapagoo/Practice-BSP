# 트러블슈팅

막힌 지점 → 원인 → 해결 순서로 기록합니다.

| # | 단계 | 증상 | 원인 | 해결 |
|---|---|---|---|---|
| 1 | 01 | `qemu-aarch64 hello` 실행 시 `Could not open '/lib/ld-musl-aarch64.so.1'` | x86 호스트에 aarch64 musl 동적 로더가 없음 | `qemu-aarch64 -L <툴체인 sysroot>`로 로더 위치 지정 |
| 2 | 02 | SD 이미지의 FAT32 파티션을 `fsck.fat`으로 검사하니 `Filesystem is FAT32 ... but has only 32699 clusters` 경고 | 128MiB에 기본 클러스터 크기(4KiB)를 쓰면 클러스터가 FAT32 최소치(65,525)보다 적음. | `mkfs.vfat -s 1`로 클러스터 512B → 258,077개 |
| 3 | 02 | 첫 SD 부팅: SPL·DRAM(1024 MiB)·BL31까지 정상, `Changed devicetree.` 다음 U-Boot 배너가 안 나오고 멈춤 ([로그](../02_bootloader/logs/01-hang-after-bl31.txt)) | **환경 변수 위치를 ext4로만 바꾼 설정.** sunxi의 `env_get_location()`(`board/sunxi/board.c`)은 FAT·MMC·UBI·NAND·SPI만 알고 EXT4는 모름 → `ENVL_UNKNOWN` 반환 → `env_init()`이 `-ENODEV` → `board_init_f()`가 **콘솔을 켜기 전에** 조용히 멈춤. 소스 주석에도 "silently hang"이라고 적혀 있음. 교재 보드(TI K3)는 보드 전용 `env_get_location()`이 없어 기본 구현(`env/env.c`, 켜진 저장소를 모두 사용)을 쓰므로 교재 설정이 그대로 동작함 | 버전·설정을 하나씩 바꿔 범위를 좁힘: TF-A lts-v2.14(D2) → 같음, U-Boot v2026.07(E2) → 같음, **설정 변경 없는 기본 defconfig(G) → 정상 부팅**([로그](../02_bootloader/logs/04-stock-defconfig-boots.txt)). `env_get_location()`에 EXT4를 추가하는 [패치](../02_bootloader/patches/0001-sunxi-support-environment-in-an-ext4-filesystem.patch) 작성 → 원래 설정·TF-A 그대로 패치만 적용한 이미지(H)로 **U-Boot 프롬프트까지 부팅, 환경 변수를 `mmc0:2`에서 찾는 것 확인**([로그](../02_bootloader/logs/05-fixed-uboot-prompt.txt)). `build.sh`가 패치를 자동 적용 ✅ |
| 4 | 02 | 진단용으로 `CONFIG_DEBUG_UART`를 켠 이미지는 SPL 배너조차 안 나옴 | 디버그 UART 설정은 SPL에도 적용되는데, sunxi SPL은 맨 처음 `debug_uart_init`을 부를 때 아직 UART 클럭·핀 설정 전이라 출력이 안 되거나 멈출 수 있음 (`DEBUG_UART_BOARD_INIT` 꺼져 있었음) — 추정 | 진단 빌드에서 디버그 UART를 빼고 다시 만듦. 원본 이미지로 시리얼 연결부터 재확인. 교훈: 진단 도구가 증상을 바꾸지 않는지 먼저 확인할 것 |
| 5 | 02 | (예방) 보드가 WSL 안의 TFTP 서버에 닿지 않을 것 | WSL2 기본 NAT 모드에서는 WSL이 Windows 안쪽 `172.x` 내부망에 있어, 공유기 쪽 보드가 보낸 요청을 Windows가 WSL로 넘기지 않음 | `.wslconfig`에 `networkingMode=mirrored` → WSL이 Windows와 같은 LAN 주소를 씀. Hyper-V 방화벽에 WSL용 UDP 69 허용 규칙 추가 ([02 네트워크](../02_bootloader/README.md#네트워크-tftp)) |
| 6 | 02 | 설정을 다 했는데 `tftp`가 `Loading: T T T T T` 후 `Abort` ([로그](../02_bootloader/logs/07-tftp.txt)) | **WSL이 꺼져 있었음.** 열린 WSL 창이나 실행 중인 명령이 없으면 WSL은 잠시 뒤 스스로 종료되고 TFTP 서버도 함께 꺼짐. `journalctl -u tftpd-hpa`에 시도 시각을 포함하는 정지 구간이 남아 있었음. 방화벽 규칙은 정상 | WSL 창을 하나 열어 둔 채 다시 시도 → `Bytes transferred = 16` ✅. 교훈: 서버가 "설치되어 있다"와 "지금 돌고 있다"는 다름 |

## 예상되는 지점 (확인 전)

- WSL2에서 USB-TTL(`/dev/ttyUSB0`)과 SD 카드 리더가 보이지 않음 → usbipd로 연결하거나 Windows 쪽 도구 사용
- 04에서 NFS 루트로 부팅할 때 커널이 랜을 찾지 못함 → 이더넷 드라이버가 모듈(`=m`)로 빌드됨. `=y`로 바꿔 다시 빌드 ([03 설명](../03_kernel/README.md#다음-단계-전에-확인할-것))
