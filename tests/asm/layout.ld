ENTRY(_start)
SECTIONS
{
    . = 0x80000000;
    .text : { *(.text) *(.rodata*) }
    . = 0x80010000;
    .data : { *(.data) }
    /DISCARD/ : { *(.reginfo) *(.MIPS.abiflags) *(.pdr) *(.gnu.attributes) }
}