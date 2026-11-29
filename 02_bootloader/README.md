# 02. 부트로더 (TF-A + U-Boot)

🟨 진행 중 — SD 카드로 U-Boot 부팅, ext4 환경 변수 저장 확인. `config` 명령·TFTP 실습 남음

## 버전

| 구성 요소 | 버전 | 설정 |
|---|---|---|
| TF-A | v2.16-rc0 (`9347b8bbd`) | `PLAT=sun50i_h616 DEBUG=1`, BL31만 |
| U-Boot | v2026.10 (`5508406582f`) | `orangepi_zero3_defconfig` + [변경분](uboot-defconfig.diff) + [패치 1개](patches/) |
| 결과물 | `u-boot-sunxi-with-spl.bin` (918,805 B) | SPL + BL31 + U-Boot + DTB 한 파일 |

## 진행 상황

- [x] TF-A BL31 빌드
- [x] U-Boot 빌드, 환경 변수를 ext4 파티션(`mmc 0:2`, `/uboot.env`)에 저장하도록 변경
- [x] [`build.sh`](build.sh)로 다시 빌드해 같은 `.config`·같은 크기 결과물이 나오는 것 확인
- [x] SD 카드 이미지 만들기 ([`make-sdcard.sh`](make-sdcard.sh) `image` 모드, sudo 없이) — 8KiB 위치의 `eGON.BT0` 헤더, 두 파티션 `fsck` 통과 확인
- [x] 이미지를 SD 카드에 굽기 (Windows, balenaEtcher)
- [x] 시리얼 콘솔(USB-TTL, MobaXterm 115200)로 부팅 로그 확인 → [`logs/`](logs/)
- [x] **BL31 다음에 멈추는 문제 해결** — sunxi 보드 코드가 ext4 환경 변수 위치를 몰라 콘솔 전에 멈춤 → U-Boot [패치](patches/0001-sunxi-support-environment-in-an-ext4-filesystem.patch) ([트러블슈팅 #3](../docs/troubleshooting.md))
- [x] `printenv` / `setenv` / `saveenv` 동작 확인 — `saveenv` 없이 `reset`하면 사라지고, 저장하면 다음 부팅에 `Loading Environment from EXT4... OK` → [`logs/06-saveenv.txt`](logs/06-saveenv.txt)
- [ ] `config` 명령 직접 켜서 다시 빌드
- [ ] TFTP로 파일 받기
- [ ] (선택) SPI NOR 플래시에 부트로더 쓰기 — 교재의 eMMC 실습 대체

## 빌드

```bash
./build.sh          # LAB, OUT 환경 변수로 경로 변경 가능
```

## U-Boot 설정 변경 (교재 지시를 Orange Pi에 맞게)

| 교재 (BeaglePlay) | 이 저장소 | 이유 |
|---|---|---|
| 환경 변수 위치 `mmc 1:2` | `mmc 0:2` | BeaglePlay는 SD가 mmc1(mmc0은 eMMC), Orange Pi Zero 3는 eMMC가 없어 SD가 mmc0 |
| 다른 환경 변수 저장소 끄기 | FAT, SPI 플래시 저장 끔 | 기본 defconfig는 FAT과 SPI 플래시에 저장하도록 되어 있음 |
| SPL의 ext4 환경 변수 끄기 | 기본값이 꺼져 있음 | — |
| (교재에 없음) | `board/sunxi/board.c` 패치 | sunxi는 보드 전용 `env_get_location()`이 EXT4를 몰라, 설정만 바꾸면 콘솔도 켜지기 전에 멈춤. TI 보드는 기본 구현을 써서 설정만으로 동작 |

## SD 카드

Allwinner BROM은 파일시스템을 읽지 않고 **카드 앞쪽 8KiB 위치**에서 부트로더를 찾습니다. 그래서 교재처럼 FAT 파티션에 파일을 복사하는 대신 `dd`로 기록합니다.

```text
0        8KiB                         1MiB              129MiB            429MiB
|  MBR  | u-boot-sunxi-with-spl.bin  |  p1 FAT32 "boot"  |  p2 ext4 "env"  |
```

- 파티션 구성(FAT32 128MB + ext4 300MB)은 교재와 같게 두었습니다. p1은 다음 단계에서 커널을 넣을 때, p2는 U-Boot 환경 변수용입니다.
- 첫 파티션이 1MiB에서 시작해야 부트로더(약 900KB)와 겹치지 않습니다. 스크립트가 크기를 확인합니다.
- WSL2에서는 SD 카드 리더가 바로 보이지 않을 수 있어, `image` 모드로 이미지 파일을 만든 뒤 Windows에서 굽습니다. `image` 모드는 루프 장치 대신 `sfdisk`로 파일에 파티션을 만들고, `mkfs.vfat --offset`과 `mkfs.ext4 -E offset=`으로 파티션 위치에 바로 파일시스템을 만들어서 **sudo가 필요 없습니다.**
- ext4는 `-O ^metadata_csum,^orphan_file`로 만듭니다. 교재는 `metadata_csum`만 끄지만, e2fsprogs 1.47부터 기본으로 켜지는 `orphan_file`도 U-Boot ext4가 다루지 못할 수 있어 함께 껐습니다.
- FAT32는 `-s 1`(클러스터 512B)로 만듭니다. 128MiB에서 기본 클러스터 크기로 만들면 FAT32 최소 클러스터 수(65,525개)에 못 미쳐 `fsck.fat`이 경고합니다.

```bash
./make-sdcard.sh image sd.img        # 이미지 파일
./make-sdcard.sh device /dev/sdX     # 카드에 직접 (확인 후 YES 입력)
```

## 다음에 확인할 것

- 부팅 로그에서 `Trying to boot from MMC1`, `BL31: v2.16`, `DRAM: 1 GiB`, `Loading Environment from EXT4`
- 첫 부팅의 `** File not found /uboot.env **`는 정상 (교재 로그와 같음). `saveenv` 후 사라지는지
- U-Boot에서 이더넷(`SUN8I_EMAC` + Motorcomm PHY) 인식 여부
