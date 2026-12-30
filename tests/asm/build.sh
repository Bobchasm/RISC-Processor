#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
src="$root/tests/asm"
out="$root/out/asm"
cross="${CROSS_COMPILE:-mips-sde-elf-}"
mkdir -p "$out"

gcc "$root/TEMU/mips_sc/convert.c" -o "$out/convert"
for program in "$src"/*.S; do
    name="$(basename "$program" .S)"
    "${cross}as" -mips1 -EL -I "$src" -o "$out/$name.o" "$program"
    "${cross}ld" -EL -T "$src/layout.ld" -o "$out/$name.elf" "$out/$name.o"
    "${cross}objcopy" -O binary -j .text "$out/$name.elf" "$out/${name}_inst.bin"
    "${cross}objcopy" -O binary -j .data "$out/$name.elf" "$out/${name}_data.bin"
    "${cross}objdump" -D -z -j .text "$out/$name.elf" > "$out/$name.asm"
    "$out/convert" "$out/${name}_inst.bin" "$out/${name}_data.bin" \
        "$out/${name}_inst.coe" "$out/${name}_data.coe"
done