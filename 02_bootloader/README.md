# 02. 부트로더 (TF-A + U-Boot)

✅ 완료 — SD 카드로 U-Boot 부팅, ext4 환경 변수 저장, TFTP로 파일 받기, `config` 명령 추가 확인. SPI NOR 쓰기는 선택 과제로 남겨 둠

## 버전

| 구성 요소 | 버전 | 설정 |
|---|---|---|
| TF-A | v2.16-rc0 (`9347b8bbd`) | `PLAT=sun50i_h616 DEBUG=1`, BL31만 |
| U-Boot | v2026.10 (`5508406582f`) | `orangepi_zero3_defconfig` + [변경분](uboot-defconfig.diff) + [패치 1개](patches/) |
| 결과물 | `u-boot-sunxi-with-spl.bin` (931,213 B) | SPL + BL31 + U-Boot + DTB 한 파일 |

## 진행 상황

- [x] TF-A BL31 빌드
- [x] U-Boot 빌드, 환경 변수를 ext4 파티션(`mmc 0:2`, `/uboot.env`)에 저장하도록 변경
- [x] [`build.sh`](build.sh)로 다시 빌드해 같은 `.config`·같은 크기 결과물이 나오는 것 확인
- [x] SD 카드 이미지 만들기 ([`make-sdcard.sh`](make-sdcard.sh) `image` 모드, sudo 없이) — 8KiB 위치의 `eGON.BT0` 헤더, 두 파티션 `fsck` 통과 확인
- [x] 이미지를 SD 카드에 굽기 (Windows, balenaEtcher)
- [x] 시리얼 콘솔(USB-TTL, MobaXterm 115200)로 부팅 로그 확인 → [`logs/`](logs/)
- [x] **BL31 다음에 멈추는 문제 해결** — sunxi 보드 코드가 ext4 환경 변수 위치를 몰라 콘솔 전에 멈춤 → U-Boot [패치](patches/0001-sunxi-support-environment-in-an-ext4-filesystem.patch) ([트러블슈팅 #3](../docs/troubleshooting.md))
- [x] `printenv` / `setenv` / `saveenv` 동작 확인 — `saveenv` 없이 `reset`하면 사라지고, 저장하면 다음 부팅에 `Loading Environment from EXT4... OK` → [`logs/06-saveenv.txt`](logs/06-saveenv.txt)
- [x] `config` 명령을 켜서 다시 빌드하고(918,805 → 931,213 B) SD 카드의 부트로더를 교체, 재부팅 후 `config`로 빌드 설정이 출력되는 것 확인 → 아래 [부트로더 교체](#부트로더-교체-u-boot에서-바로)
- [x] TFTP로 파일 받기 — WSL의 `tftpd-hpa`에서 `textfile.txt`를 RAM `0x42000000`에 받아 `md`로 확인 → [`logs/07-tftp.txt`](logs/07-tftp.txt), 아래 [네트워크](#네트워크-tftp)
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
| `config` 명령 켜기 | `CONFIG_CMD_CONFIG=y` | 기본값이 꺼져 있음. 켜면 빌드에 쓴 `.config`가 U-Boot 안에 압축되어 들어가고, `config` 명령으로 볼 수 있음 |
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

## 네트워크 (TFTP)

다음 단계부터 커널과 DTB를 SD 카드 대신 네트워크로 받기 위한 준비입니다.

```text
            공유기 (192.168.x.1)
           /                    \
   보드 192.168.x.200       Windows PC 192.168.x.110
   (U-Boot tftp)                 └ WSL2 mirrored 모드 → 같은 주소, tftpd-hpa(/srv/tftp)
```

| 교재 (BeaglePlay) | 이 저장소 | 이유 |
|---|---|---|
| 보드와 PC를 랜선으로 직접 연결, `192.168.0.x` | 둘 다 집 공유기에 연결, 집 대역 사용 | PC 랜 포트가 이미 공유기에 연결되어 있음 |
| `nmcli`로 PC 쪽 IP 설정 | 필요 없음 | Windows가 공유기에서 받은 주소를 WSL이 그대로 씀 |
| (교재에 없음) | `%UserProfile%\.wslconfig`에 `networkingMode=mirrored` | 기본 NAT 모드에서는 WSL이 `172.x` 내부망에 있어 보드가 닿지 못함 |
| `ufw allow` | Hyper-V 방화벽 규칙 (WSL로 들어오는 UDP 69, 집 대역만) | mirrored 모드의 WSL은 Windows의 Hyper-V 방화벽이 기본으로 막음 |
| `tftp 0x80000000` | `tftp 0x42000000` | `0x80000000`은 AM62x DRAM 시작 주소. H618 DRAM은 `0x40000000`부터 1GiB, `0x42000000`은 U-Boot 기본 `loadaddr` |

```powershell
# 관리자 PowerShell
New-NetFirewallHyperVRule -Name "WSL-TFTP" -DisplayName "WSL TFTP (UDP 69)" -Direction Inbound -VMCreatorId '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -Protocol UDP -LocalPorts 69 -RemoteAddresses 192.168.x.0/24 -Action Allow
```

- **WSL 창을 하나 열어 둔 채로** 실습합니다. 열린 창이 없으면 WSL이 잠시 뒤 꺼져 TFTP 서버도 함께 꺼집니다([트러블슈팅 #6](../docs/troubleshooting.md)).
- `md` 출력의 `6c6c6548`은 "Hell"을 거꾸로 읽은 것입니다. ARM은 리틀 엔디언이라 4바이트 단어를 숫자로 보이면 바이트 순서가 뒤집혀 보입니다. 오른쪽 글자 칸은 메모리 순서대로라 `Hello from host.`로 보입니다. 16바이트 뒤는 초기화되지 않은 DRAM 값입니다.

## 부트로더 교체 (U-Boot에서 바로)

카드를 빼서 다시 굽지 않고, 새 부트로더를 TFTP로 RAM에 받은 뒤 U-Boot의 `mmc write`로 SD 카드에 기록합니다.

```text
=> tftp 0x42000000 u-boot-sunxi-with-spl.bin
=> mmc dev 0
=> mmc write 0x42000000 0x10 0x7f0
=> mmc read 0x44000000 0x10 0x7f0
=> cmp.b 0x42000000 0x44000000 ${filesize}
=> reset
```

- `tftp`가 실패했거나 받은 크기가 파일 크기와 다르면 `mmc write`를 하지 않습니다. RAM에 있던 엉뚱한 값이 부트로더 자리에 기록됩니다.
- `mmc write`의 숫자는 512바이트 블록 단위입니다. `0x10`(16블록)은 BROM이 부트로더를 찾는 8KiB 위치이고, `0x7f0`블록을 쓰면 첫 파티션이 시작하는 1MiB 바로 앞에서 끝나 파티션과 저장된 환경 변수는 그대로 남습니다.
- `mmc read`와 `cmp.b`는 카드에서 다시 읽어 원본과 비교하는 단계입니다.
- 부팅이 안 되면 `make-sdcard.sh`로 만든 이미지를 다시 구워 복구합니다.

## 다음에 확인할 것

- 부팅 로그에서 `Trying to boot from MMC1`, `BL31: v2.16`, `DRAM: 1 GiB`, `Loading Environment from EXT4`
- 첫 부팅의 `** File not found /uboot.env **`는 정상 (교재 로그와 같음). `saveenv` 후 사라지는지
- ~~U-Boot에서 이더넷 인식 여부~~ → DHCP와 TFTP 모두 동작 확인
