# Practice-BSP

**Orange Pi Zero 3**로 임베디드 리눅스 BSP를 처음부터 직접 올려 보는 실습 기록입니다.
툴체인 → 부트로더 → 커널 → 루트 파일시스템 → 디바이스 드라이버 순서로 진행합니다.

[Bootlin](https://bootlin.com/training/) 공개 교육자료(Embedded Linux, Linux Kernel and Driver Development)를 기반으로 합니다. 교재는 **BeaglePlay**(TI AM62x)용이지만 이 저장소는 **Orange Pi Zero 3**(Allwinner H618)에 맞춰 옮겨 진행했고, 그 과정에서 달라진 점을 함께 기록합니다.

- 보드: Orange Pi Zero 3 (Allwinner H618, Cortex-A53, 1GB)
- 호스트: WSL2 Ubuntu (x86_64), aarch64 크로스 컴파일
- 디버깅 도구: USB-TTL 시리얼 콘솔, 로직 애널라이저, 멀티미터

## 진행 현황

| 단계 | 주제 | 핵심 내용 | 상태 | 폴더 |
|---|---|---|---|---|
| 01 | 크로스 툴체인 | crosstool-ng로 aarch64 툴체인 직접 빌드 | ✅ | [01_toolchain](01_toolchain) |
| 02 | 부트로더 | TF-A(BL31) + U-Boot 빌드, SD 카드 부팅, 시리얼 콘솔 | ✅ | [02_bootloader](02_bootloader) |
| 03 | 커널 | mainline 커널 빌드, H618 디바이스 트리로 부팅 | ✅ | [03_kernel](03_kernel) |
| 04 | 루트 파일시스템 | BusyBox로 rootfs 구성, NFS 루트 부팅 | ⬜ | [04_rootfs](04_rootfs) |
| 05 | Nunchuk 드라이버 | DT 오버레이, I2C 드라이버, input 서브시스템, 파형 캡처 | ⬜ | [05_nunchuk_driver](05_nunchuk_driver) |
| 06 | MPU-6050 드라이버 | STM32 HAL 구현과 리눅스 커널 드라이버 구현 비교 | ⬜ | [06_mpu6050_driver](06_mpu6050_driver) |

⬜ 예정 · 🟨 진행 중 · ✅ 완료

## 폴더 구조

```text
01_toolchain/        crosstool-ng 설정 파일
02_bootloader/       TF-A + U-Boot 빌드 스크립트, 부팅 로그
03_kernel/           커널 빌드 스크립트, 부팅 로그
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
| 툴체인 | aarch64 + R5용 32비트(arm-none-eabi) | aarch64 하나 (교재 설정 그대로, 둘 다 Cortex-A53) |
| 부팅 흐름 | ROM → R5 SPL(`tiboot3.bin`) → TF-A → A53 SPL → U-Boot | BROM → SPL → TF-A BL31 → U-Boot |
| TF-A | `PLAT=k3 TARGET_BOARD=lite` | `PLAT=sun50i_h616` |
| U-Boot 빌드 | R5용, A53용 두 번 + TI 펌웨어·`k3-image-gen` | 한 번, `u-boot-sunxi-with-spl.bin` 한 파일 |
| SD 카드에 넣는 방식 | FAT 파티션(bootable)에 파일 복사 | 카드 앞 8KiB 위치에 `dd`로 raw 기록 |
| U-Boot 환경 변수 위치 | `mmc 1:2`, 설정만 바꾸면 됨 | `mmc 0:2` (SD가 mmc0), **보드 코드 패치 필요** ([#3](docs/troubleshooting.md)) |
| 내장 저장소 | eMMC | SPI NOR 16MB |
| 커널 SoC 설정 | `ARCH_K3`만 남김 | `ARCH_SUNXI`만 남김 |
| 시리얼 콘솔 | `ttyS2` | `ttyS0` |
| 디바이스 트리 | `k3-am625-beagleplay.dtb` | `sun50i-h618-orangepi-zero3.dtb` (mainline, 수정 없음) |
| I2C 버스 / 핀 | | |

## 트러블슈팅 하이라이트

> 상세 기록은 [docs/troubleshooting.md](docs/troubleshooting.md)에 있습니다. 부팅 흐름 비교는 [docs/boot-flow.md](docs/boot-flow.md)에 정리했습니다.

| 증상 | 원인 | 해결 |
|---|---|---|
| BL31이 U-Boot로 넘긴 뒤 아무 출력 없이 멈춤 | 환경 변수를 ext4에만 두면 sunxi `env_get_location()`이 위치를 몰라 `board_init_f()`가 콘솔 전에 멈춤 | TF-A·U-Boot 버전, 설정을 하나씩 바꿔 원인을 좁힌 뒤 U-Boot 보드 코드 패치 |
| QEMU로 실행한 aarch64 바이너리가 `ld-musl-aarch64.so.1`을 못 찾음 | 호스트에 aarch64 동적 로더 없음 | `qemu-aarch64 -L <sysroot>` |

## 배운 점

> 각 단계를 마칠 때 채웁니다.

---

> U-Boot, 커널 등 외부 프로젝트의 전체 소스와 빌드 결과물은 포함하지 않습니다. 이 저장소에는 직접 작성한 스크립트, 설정 조각, 패치, 드라이버 소스, 로그만 담았습니다.
> Bootlin 교재의 실습 지시문 원문은 포함하지 않았습니다. 교재: [Bootlin Embedded Linux training](https://bootlin.com/training/embedded-linux/), © Bootlin, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)
