# 01. 크로스 툴체인

crosstool-ng로 aarch64용 크로스 컴파일 툴체인을 직접 빌드했습니다. ✅ 완료

## 결과

| 항목 | 값 |
|---|---|
| 도구 | crosstool-ng 1.28.0 (`--enable-local`) |
| 튜플 | `aarch64-training-linux-musl` (별칭 `aarch64-linux`) |
| CPU | Cortex-A53, little endian |
| 구성 | GCC 15.2.0 · binutils 2.45 · musl 1.2.5 · Linux 헤더 6.5.13 · C++ 포함 |
| 설치 위치 | `~/x-tools/aarch64-training-linux-musl/` |
| 호스트 | WSL2 Ubuntu (x86_64) |

설정 전체는 [`crosstool-ng.defconfig`](crosstool-ng.defconfig) (`ct-ng savedefconfig` 결과)에 있습니다.

## 재현

```bash
git clone https://github.com/crosstool-ng/crosstool-ng && cd crosstool-ng
git checkout crosstool-ng-1.28.0
./bootstrap && ./configure --enable-local && make

cp <이 저장소>/01_toolchain/crosstool-ng.defconfig defconfig
./ct-ng defconfig
./ct-ng build

export PATH=$HOME/x-tools/aarch64-training-linux-musl/bin:$PATH
```

## 검증

```console
$ aarch64-linux-gcc -o hello hello.c
$ file hello
hello: ELF 64-bit LSB executable, ARM aarch64, version 1 (SYSV), dynamically linked,
       interpreter /lib/ld-musl-aarch64.so.1, not stripped
$ qemu-aarch64 hello
qemu-aarch64: Could not open '/lib/ld-musl-aarch64.so.1': No such file or directory
$ qemu-aarch64 -L ~/x-tools/aarch64-training-linux-musl/aarch64-training-linux-musl/sysroot hello
Hello world!
```

`-L` 없이 실행하면 위처럼 `ld-musl-aarch64.so.1`을 찾지 못해 실패합니다. x86 호스트에는 aarch64용 동적 로더가 없기 때문이고, 툴체인의 sysroot를 알려 주면 해결됩니다.

## BeaglePlay 교재와 비교

**같음.** BeaglePlay(AM62x)와 Orange Pi Zero 3(H618) 모두 Cortex-A53이라 교재 설정을 그대로 썼습니다.

- 커널 헤더는 보드에서 돌릴 커널보다 **새 버전이면 안 됩니다.** 교재 기준(6.6 이하)에 맞춰 6.5를 골랐고, Orange Pi에 올릴 mainline 커널은 이보다 새 버전이라 문제없습니다.
- 교재에는 없는 32비트 툴체인 단계(BeaglePlay의 R5 코어용)는 H618에 해당 코어가 없어 필요 없었습니다. → [02 부트로더](../02_bootloader)
