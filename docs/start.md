# 环境准备

## 1 实验3

### 1.1 环境准备

> 环境：Ubuntu
>
> 下面主要是交叉编译器的配置

1. 安装32位依赖库 (64位系统如果不安装的话后面 2 有可能报错)

查看系统：

```bash
uname -m
# x86_64  → 64位
# aarch64 → 64位
# i686    → 32位（跳到步骤 2）
```

安装：

```bash
# 启用 32 位支持
sudo dpkg --add-architecture i386
sudo apt update
sudo apt install lib32ncurses5 # 若这个失败则安装兼容包 sudo apt install lib32ncurses6 lib32tinfo6
sudo apt-get install lib32z1
```

2. 启动交叉编译器安装

智慧树上 `课件资料` -> `实验工具` -> `mips-2013.05-65-mips-sde-elf.bin` 下载。

提前将 `mips-2013.05-65-mips-sde-elf.bin` 放入虚拟机/ubuntu某个目录下然后进入该目录：

```bash
# 修改Ubuntu默认终端
sudo ln -sfn /bin/bash /bin/sh

# 安装
./mips-2013.05-65-mips-sde-elf.bin
# 一路回车直到结束

# 恢复 Ubuntu 默认终端设置
sudo ln -sfn /bin/dash /bin/sh
```

3. 配置环境变量

```bash
# 打开.bashrc文件
vim ~/.bashrc
```

该文件中结尾加上并保存：

```
export PATH=/home/<你的用户名>/CodeSourcery/Sourcery_CodeBench_Lite_for_MIPS_ELF/bin:$PATH
```

```bash
# 使环境变量生效
source ~/.bashrc
# 验证输出版本则成功
mips-sde-elf-gcc –v
```

### 1.2 运行流程

测试程序的编译、链接和二进制提取已由 `TEMU/mips_sc/Makefile` 完成。当前 TEMU 的测试直接加载 Makefile 生成的 `inst.bin` 和 `data.bin`。

1. 编译默认测试程序 `mips_sc/src/logic.S`

```bash
# TEMU/mips_sc/
# `USER_PROGRAM=` 后面指定的是测试.S程序名 (现有 logic.S/mem.S，可自行添加.S测试，流程规范见 1.3)
make USER_PROGRAM=logic
```

2. 编译并启动 TEMU

```bash
# TEMU/
make run
# 之后可输入实验中实现的调试命令调试
```

执行 `c` 或 `si` 后，寄存器写回记录会输出到 `TEMU/golden_trace.txt`。

修改过 TEMU 的 C 源文件后，重新编译：

```bash
# TEMU/
make clean-temu
make run
```

3. 尝试启动实现的 GUI (选)

先确保已经按步骤 1 生成了 `inst.bin` 和 `data.bin`。GUI 使用 Tkinter，缺少时安装：

```bash
sudo apt install python3-tk
```

启动 GUI：

```bash
# TEMU/
make gui
```

`make gui` 会自动编译 TEMU，并加载当前 `USER_PROGRAM` 对应的测试程序。GUI 支持单步、继续、查看寄存器、查看监视点、扫描内存、计算表达式以及设置和删除监视点。点击 `Exit` 退出 GUI。

如果当前 Conda 环境提示缺少 Tkinter，可改用系统 Python：

```bash
make PYTHON=/usr/bin/python3 gui
```

执行测试程序后，Golden Trace 同样输出到 `TEMU/golden_trace.txt`。

### 1.3 添加测试

编写汇编前先参考 [MIPS汇编.pdf](./MIPS汇编.pdf)，确认指令格式、寄存器写法和伪指令；具体指令行为参考 [MIPS指令系统规范.pdf](./MIPS指令系统规范.pdf)。

1. 在 `TEMU/mips_sc/src/` 下新建 `.S` 测试文件，例如 `add_test.S`：

```asm
#include "trap.h"
    .set noat
    .globl main
    .text
main:
    # 在这里编写待测试的指令

    HIT_GOOD_TRAP
```

2. 进入 1.2 的步骤 2

### 1.4 批量测试

从 `TEMU/mips_sc` 目录执行：

```bash
make test-all
```

也可以从 `TEMU` 目录执行同一命令。

该命令会重新编译 TEMU，依次运行 `src/` 下的全部 `.S` 文件，并汇总通过和失败数量。

每个测试生成的文件统一放入 `TEMU/mips_sc/test_output/`：

```text
<name>_inst.bin
<name>_data.bin
<name>_inst.coe
<name>_data.coe
<name>_golden_trace.txt
<name>_log.txt
<name>_console.txt
```

单独运行并归档一个测试：

```bash
make test-one USER_PROGRAM=add
```

清空全部测试输出：

```bash
make clean-test
```
