# 부팅 흐름 비교: BeaglePlay(AM62x) vs Orange Pi Zero 3(H618)

Bootlin 교재는 BeaglePlay 기준이라, 부트로더 단계에서 가장 많이 달라집니다.

## BeaglePlay (TI AM62x)

```text
ROM ─► R5 코어: tiboot3.bin (R5용 U-Boot SPL + TIFS 펌웨어, X.509 서명 묶음)
         │  DDR 초기화, TIFS가 A53 시작
         ▼
       A53: tispl.bin (TF-A BL31 + A53용 U-Boot SPL + DM 펌웨어)
         ▼
       A53: u-boot.img (U-Boot 본체)
```

- 코어가 셋(A53, R5F, M4F)이라 **툴체인 2개**(aarch64 + 32비트 arm-none-eabi), **U-Boot 2번 빌드**(R5용, A53용)
- TI 전용 도구(`k3-image-gen`)와 펌웨어(`ti-linux-firmware`) 필요
- ROM이 **FAT 파티션(bootable 플래그)에서 파일 이름으로** 찾음
- USR 버튼으로 SD / eMMC 부팅 선택

## Orange Pi Zero 3 (Allwinner H618)

```text
BROM ─► SD 카드 8KiB 위치의 SPL (sunxi-spl, SRAM에서 실행)
          │  DRAM 초기화 (LPDDR4, CONFIG_DRAM_SUNXI_*)
          ▼
        TF-A BL31 (EL3)
          ▼
        U-Boot 본체 (EL2)
```

- A53만 있어서 **툴체인 1개, U-Boot 1번 빌드**
- `make`가 SPL, BL31, U-Boot, DTB를 **`u-boot-sunxi-with-spl.bin` 한 파일**로 묶음 (binman)
- BROM이 **파일시스템 없이 고정 위치(8KiB)**에서 읽음 → `dd`로 기록
- SCP 펌웨어(crust)는 H616/H618용이 없어 `SCP=/dev/null`
- SD 카드를 먼저 찾고, 없으면 내장 SPI NOR 플래시에서 찾음 (eMMC 없음)

## 정리

| 항목 | BeaglePlay | Orange Pi Zero 3 |
|---|---|---|
| 부트 ROM이 찾는 곳 | FAT 파티션의 `tiboot3.bin` 파일 | 카드 앞 8KiB 위치 (raw) |
| 첫 단계 실행 코어 | Cortex-R5F (32비트) | Cortex-A53 (64비트) |
| 필요한 툴체인 | aarch64 + arm-none-eabi | aarch64 |
| U-Boot 빌드 | 2번 (R5, A53) | 1번 |
| TF-A | `PLAT=k3 TARGET_BOARD=lite` | `PLAT=sun50i_h616` |
| 추가 펌웨어 | TIFS, DM (TI 제공) | 없음 |
| 결과 파일 | `tiboot3.bin`, `tispl.bin`, `u-boot.img` | `u-boot-sunxi-with-spl.bin` |
| 내장 저장소 | eMMC | SPI NOR 16MB |

실제 부팅 로그: [SPL → BL31 → U-Boot](../02_bootloader/logs/05-fixed-uboot-prompt.txt). BL31이 EL3에서 U-Boot(0x4a000000)로 넘길 때 `SPSR = 0x3c9`(EL2h)로, U-Boot는 EL2에서 시작합니다.
