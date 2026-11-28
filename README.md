# Practice-BSP

**Orange Pi Zero 3**로 임베디드 리눅스 BSP를 처음부터 직접 올려 보는 실습 기록입니다.
툴체인 → 부트로더 → 커널 → 루트 파일시스템 → 디바이스 드라이버 순서로 진행합니다.

[Bootlin](https://bootlin.com/training/) 공개 교육자료(Embedded Linux, Linux Kernel and Driver Development)를 기반으로 합니다. 교재는 **BeaglePlay**(TI AM62x)용이지만 이 저장소는 **Orange Pi Zero 3**(Allwinner H618)에 맞춰 옮겨 진행했고, 그 과정에서 달라진 점을 함께 기록합니다.

- 보드: Orange Pi Zero 3 (Allwinner H618, Cortex-A53, 1GB)
- 호스트: Linux (x86_64), aarch64 크로스 컴파일
- 디버깅 도구: USB-TTL 시리얼 콘솔, 로직 애널라이저, 멀티미터

## 진행 현황

| 단계 | 주제 | 핵심 내용 | 상태 | 폴더 |
|---|---|---|---|---|
| 01 | 크로스 툴체인 | crosstool-ng로 aarch64 툴체인 직접 빌드 | ⬜ | [01_toolchain](01_toolchain) |
| 02 | 부트로더 | TF-A(BL31) + U-Boot 빌드, SD 카드 부팅, 시리얼 콘솔 | ⬜ | [02_bootloader](02_bootloader) |
| 03 | 커널 | mainline 커널 빌드, H618 디바이스 트리로 부팅 | ⬜ | [03_kernel](03_kernel) |
| 04 | 루트 파일시스템 | BusyBox로 rootfs 구성, NFS 루트 부팅 | ⬜ | [04_rootfs](04_rootfs) |
| 05 | Nunchuk 드라이버 | DT 오버레이, I2C 드라이버, input 서브시스템, 파형 캡처 | ⬜ | [05_nunchuk_driver](05_nunchuk_driver) |
| 06 | MPU-6050 드라이버 | STM32 HAL 구현과 리눅스 커널 드라이버 구현 비교 | ⬜ | [06_mpu6050_driver](06_mpu6050_driver) |

⬜ 예정 · 🟨 진행 중 · ✅ 완료

## 폴더 구조

```text
01_toolchain/        crosstool-ng 설정 파일
02_bootloader/       TF-A + U-Boot 빌드 스크립트, 부팅 로그
03_kernel/           커널 config 조각, 디바이스 트리 관련 패치
04_rootfs/           BusyBox 설정, NFS 부팅 설정
05_nunchuk_driver/   드라이버 소스, DT 오버레이, I2C 파형 캡처
06_mpu6050_driver/   드라이버 소스, STM32 구현과의 비교 문서
docs/
├─ boot-flow.md          부팅 흐름 정리 (BeaglePlay vs Orange Pi Zero 3)
└─ troubleshooting.md    막힌 지점 → 원인 → 해결 기록
```

## BeaglePlay 교재와 달라진 점

> 진행하면서 채웁니다.

| 항목 | 교재 (BeaglePlay) | 이 저장소 (Orange Pi Zero 3) |
|---|---|---|
| SoC | TI AM62x | Allwinner H618 |
| 부팅 흐름 | | |
| U-Boot 설정 | | |
| 디바이스 트리 | | |
| I2C 버스 / 핀 | | |

## 트러블슈팅 하이라이트

> 진행하면서 채웁니다. 상세 기록은 [docs/troubleshooting.md](docs/troubleshooting.md)에 있습니다.

| 증상 | 원인 | 해결 |
|---|---|---|
| | | |

## 배운 점

> 각 단계를 마칠 때 채웁니다.

---

> U-Boot, 커널 등 외부 프로젝트의 전체 소스와 빌드 결과물은 포함하지 않습니다. 이 저장소에는 직접 작성한 스크립트, 설정 조각, 패치, 드라이버 소스, 로그만 담았습니다.
> Bootlin 교재의 실습 지시문 원문은 포함하지 않았습니다.
