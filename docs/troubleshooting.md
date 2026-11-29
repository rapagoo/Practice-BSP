# 트러블슈팅

막힌 지점 → 원인 → 해결 순서로 기록합니다.

| # | 단계 | 증상 | 원인 | 해결 |
|---|---|---|---|---|
| 1 | 01 | `qemu-aarch64 hello` 실행 시 `Could not open '/lib/ld-musl-aarch64.so.1'` | x86 호스트에 aarch64 musl 동적 로더가 없음 | `qemu-aarch64 -L <툴체인 sysroot>`로 로더 위치 지정 |
| 2 | 02 | SD 이미지의 FAT32 파티션을 `fsck.fat`으로 검사하니 `Filesystem is FAT32 ... but has only 32699 clusters` 경고 | 128MiB에 기본 클러스터 크기(4KiB)를 쓰면 클러스터가 FAT32 최소치(65,525)보다 적음. 교재는 SD 카드 장치에 바로 만들어 확인하지 않은 부분 | `mkfs.vfat -s 1`로 클러스터 512B → 258,077개 |

## 예상되는 지점 (확인 전)

- WSL2에서 USB-TTL(`/dev/ttyUSB0`)과 SD 카드 리더가 보이지 않음 → usbipd로 연결하거나 Windows 쪽 도구 사용
- WSL2 기본 NAT 모드에서는 보드가 WSL 안의 TFTP 서버에 닿지 않음 → `.wslconfig`에 `networkingMode=mirrored`, 방화벽 UDP 69 허용
