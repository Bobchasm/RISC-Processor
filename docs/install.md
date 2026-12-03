# 环境准备

## 1 实验3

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