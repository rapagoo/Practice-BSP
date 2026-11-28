# 트러블슈팅

막힌 지점 → 원인 → 해결 순서로 기록합니다.

| # | 단계 | 증상 | 원인 | 해결 |
|---|---|---|---|---|
| 1 | 01 | `qemu-aarch64 hello` 실행 시 `Could not open '/lib/ld-musl-aarch64.so.1'` | x86 호스트에 aarch64 musl 동적 로더가 없음 | `qemu-aarch64 -L <툴체인 sysroot>`로 로더 위치 지정 |

## 예상되는 지점 (확인 전)

- WSL2에서 USB-TTL(`/dev/ttyUSB0`)과 SD 카드 리더가 보이지 않음 → usbipd로 연결하거나 Windows 쪽 도구 사용
- WSL2 기본 NAT 모드에서는 보드가 WSL 안의 TFTP 서버에 닿지 않음 → `.wslconfig`에 `networkingMode=mirrored`, 방화벽 UDP 69 허용
