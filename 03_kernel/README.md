# 03. 커널 (Linux 6.6)

✅ 완료 — 직접 빌드한 커널을 TFTP로 받아 부팅, `bootcmd` 자동 부팅, 압축 커널(`Image.gz`) 부팅 확인

## 버전

| 구성 요소 | 값 |
|---|---|
| 커널 | 6.6.166 (stable `linux-6.6.y`) |
| 설정 | arm64 `defconfig` + SoC는 `ARCH_SUNXI`만, `DRM`·`GCC_PLUGINS` 끔 |
| 컴파일러 | [01](../01_toolchain)에서 만든 툴체인 (GCC 15.2.0, binutils 2.45) |
| 디바이스 트리 | `allwinner/sun50i-h618-orangepi-zero3.dts` (mainline에 있는 것을 수정 없이 사용) |

| 결과물 | 크기 | 용도 |
|---|---|---|
| `Image` | 22,905,344 B (22M) | 압축하지 않은 커널. `bootcmd`가 사용 |
| `Image.gz` | 9,953,074 B (9.5M) | 압축한 커널. 교재가 사용 |
| `sun50i-h618-orangepi-zero3.dtb` | 14,838 B | 보드의 하드웨어 구성을 커널에 알려 주는 파일 |

## 진행 상황

- [x] 커널 소스 받기 (교재 19~21p)
- [x] 설정과 크로스 컴파일 (21~22p)
- [x] TFTP로 `Image`와 DTB를 받아 `booti`로 부팅 (22~23p) → [`logs/01-first-boot-no-rootfs.txt`](logs/01-first-boot-no-rootfs.txt)
- [x] `bootcmd`로 자동 부팅 (23p) → [`logs/02-bootcmd-autoboot.txt`](logs/02-bootcmd-autoboot.txt)
- [x] `Image.gz`로 부팅 (22~23p) → [`logs/03-image-gz.txt`](logs/03-image-gz.txt)

## 빌드

```bash
./build.sh          # LAB 환경 변수로 경로 변경 가능
```

- `ARCH=arm64`와 `CROSS_COMPILE=aarch64-linux-`가 모두 필요합니다. `ARCH`가 없으면 커널은 빌드하는 PC(x86)용으로 설정됩니다.
- 실습에서는 `DRM`과 `GCC_PLUGINS`를 `menuconfig`에서 확인하며 껐고, 스크립트는 같은 일을 `scripts/config`로 합니다.

설정 확인. SoC는 Allwinner만 남고, 나머지 항목은 꺼져서 나오지 않습니다.

```console
$ grep -E '^CONFIG_(ARCH_SUNXI|ARCH_K3|DRM|GCC_PLUGINS)=' .config
CONFIG_ARCH_SUNXI=y
```

## 부팅

```text
# U-Boot. bootargs는 한 번만 저장하면 됨
=> setenv bootargs console=ttyS0,115200
=> saveenv

=> tftp ${kernel_addr_r} Image
=> tftp ${fdt_addr_r} sun50i-h618-orangepi-zero3.dtb
=> booti ${kernel_addr_r} - ${fdt_addr_r}
```

`booti`의 인자는 순서대로 커널, 램디스크, DTB의 주소입니다. 램디스크가 없어 가운데는 `-`로 비웁니다.

### 자동 부팅

`bootcmd`는 자동 부팅 때 U-Boot가 실행하는 명령입니다. 원래 값은 `run distro_bootcmd`였습니다.

```text
=> setenv bootcmd 'tftp ${kernel_addr_r} Image; tftp ${fdt_addr_r} sun50i-h618-orangepi-zero3.dtb; booti ${kernel_addr_r} - ${fdt_addr_r}'
=> saveenv
=> reset
```

작은따옴표로 감싸야 `;` 뒤의 명령까지 하나의 값으로 저장됩니다. PC에서 커널을 다시 빌드해 `/srv/tftp`에 복사하면, 보드는 재부팅만으로 새 커널을 받습니다.

### 압축 커널 (`Image.gz`)

arm64 커널은 스스로 압축을 풀지 못해 U-Boot가 대신 풉니다. 이때 쓸 RAM 위치와 최대 크기를 두 변수로 알려 줍니다.

```text
=> printenv kernel_comp_addr_r kernel_comp_size
kernel_comp_addr_r=0x44000000
kernel_comp_size=0xb000000
=> tftp ${kernel_addr_r} Image.gz
=> tftp ${fdt_addr_r} sun50i-h618-orangepi-zero3.dtb
=> booti ${kernel_addr_r} - ${fdt_addr_r}
   Uncompressing Kernel Image to 0
```

교재에서는 두 변수가 없어 `kernel_comp_addr_r or kernel_comp_size is not provided!` 에러를 먼저 만나지만, 이 보드는 기본값이 있어 바로 부팅됩니다. `bootcmd`는 `Image`를 받는 그대로 두었습니다.

## BeaglePlay 교재와 비교

| 교재 (BeaglePlay) | 이 저장소 | 이유 |
|---|---|---|
| torvalds 저장소 전체를 받고 stable을 remote로 추가 | stable의 `linux-6.6.y`만 `--depth 1`로 받음 | 수 GB의 과거 기록이 이 실습에는 필요 없음. 대신 `git log`로 이전 커밋을 볼 수 없음 |
| SoC 지원을 K3만 남김 | `ARCH_SUNXI`만 남김 | H618은 Allwinner SoC |
| `menuconfig`에서 SoC를 하나씩 끔 | `scripts/config`로 한 번에 끔 | 항목이 40개가 넘음 |
| `k3-am625-beagleplay.dtb` | `sun50i-h618-orangepi-zero3.dtb` | 보드가 다름 |
| `console=ttyS2,115200n8` | `console=ttyS0,115200` | 이 보드의 디버그 시리얼은 UART0 |
| 커널 `0x80000000`, DTB `0x82000000` | `${kernel_addr_r}`(`0x40080000`), `${fdt_addr_r}`(`0x4fa00000`) | H618의 DRAM은 `0x40000000`부터. U-Boot 기본 변수를 그대로 사용 |
| `Image.gz`만 사용 | `Image`로 먼저 부팅한 뒤 `Image.gz`도 확인 | 압축 해제 단계를 빼고 커널 부팅부터 확인 |
| `kernel_comp_addr_r`, `kernel_comp_size`를 직접 설정 | 설정하지 않음 | U-Boot의 sunxi 기본 환경 변수에 이미 있음 |

## 부팅 로그에서 볼 것

| 로그 | 뜻 |
|---|---|
| `Moving Image from 0x40080000 to 0x40200000` | arm64 커널은 2MiB 단위로 정렬된 주소에 있어야 해서 U-Boot가 옮김 |
| `Linux version 6.6.166 ... crosstool-NG 1.28.0` | 직접 만든 툴체인으로 빌드한 그 커널 |
| `Machine model: OrangePi Zero3` | DTB를 제대로 읽음 |
| `reserved mem: 0x40000000 (256 KiB) secmon` | TF-A BL31이 쓰는 메모리라 커널이 건드리지 않음 |
| `Brought up 1 node, 4 CPUs` / `started at EL2` | 코어 4개가 모두 켜짐. U-Boot와 같은 EL2에서 시작 |
| `AXP313a found` | 전원 관리 칩(PMIC) 인식 |
| `spi-nor-generic (16384 Kbytes)` / `mmcblk0: p1 p2` | 내장 SPI NOR 16MB, SD 카드와 파티션 2개 인식 |

**마지막의 `Kernel panic`은 이 단계의 정상 결과입니다.** 커널은 다 올라왔지만 첫 프로그램을 꺼내 올 루트 파일시스템이 없고 `root=`도 지정하지 않아 멈춥니다. 루트 파일시스템은 [04](../04_rootfs)에서 만듭니다.

**`request() failed ... status -517`은 고장이 아닙니다.** `-517`(`EPROBE_DEFER`)은 "필요한 장치가 아직 준비되지 않았으니 나중에 다시 시도"라는 뜻입니다. 디바이스 트리에서 이 핀들의 전원은 PMIC(AXP313a)가 공급하는데, 시리얼·SPI·SD 카드 드라이버가 PMIC보다 먼저 시도되어 미뤄졌습니다. 뒤에서 `ttyS0`, `mmc0`, `spi-nor`가 모두 정상으로 잡힙니다.

## 다음 단계 전에 확인할 것

**이더넷 드라이버가 커널에 들어 있지 않습니다.** 부팅 로그에 보드 랜 포트가 잡힌 흔적이 없습니다. `build.sh`의 설정으로 확인하면 다음과 같습니다.

```text
CONFIG_STMMAC_ETH=m
CONFIG_DWMAC_SUN8I=m
# CONFIG_MOTORCOMM_PHY is not set
```

`=m`은 커널 밖에 따로 만드는 모듈이라, 파일시스템이 있어야 읽을 수 있습니다. 04의 NFS 루트는 **그 파일시스템을 랜으로** 가져오므로 드라이버가 `=y`로 커널 안에 있어야 합니다. 보드의 랜 PHY가 Motorcomm이라 `MOTORCOMM_PHY`도 필요할 수 있습니다. NFS 쪽 설정(`ROOT_NFS`, `IP_PNP`)과 `DEVTMPFS_MOUNT`는 이미 `=y`입니다.

`sun6i-spi: Failed to request TX/RX DMA channel`도 DMA 드라이버(`CONFIG_DMA_SUN6I=m`)가 모듈이라 나오는 것으로 보입니다. SPI NOR는 DMA 없이도 인식되었습니다.
