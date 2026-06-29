/*
 * STM32 Nucleo-F446RE (STM32F446RET6 / Cortex-M4) Linker Script
 *
 * Memory map:
 *   - Flash 512KB @ 0x0800_0000. No bootloader; the application starts
 *     at the beginning of flash (programmed via ST-Link).
 *   - SRAM 128KB @ 0x2000_0000. Stack top = 0x2002_0000.
 *
 * Boot sequence:
 *   On reset the Cortex-M4 core reads the vector table at flash base
 *   (0x0800_0000): [0] = initial SP, [1] = Reset handler.
 *
 * .data initial values are stored in flash (LMA) and copied to SRAM (VMA)
 * by the reset handler.
 */

MEMORY
{
    flash (rx)  : ORIGIN = 0x08000000, LENGTH = 512K
    ram   (rwx) : ORIGIN = 0x20000000, LENGTH = 128K
}

SECTIONS
{
    .vectors : {
        KEEP(*(.vectors))
    } > flash

    .text : {
        *(.text*)
    } > flash

    .rodata : {
        *(.rodata*)
        *(.swift_modhash*)
    } > flash

    .got : {
        *(.got)
        *(.got.plt)
        *(.got*)
    } > flash

    .data : {
        . = ALIGN(4);
        _sdata = .;
        *(.data*)
        . = ALIGN(4);
        _edata = .;
    } > ram AT> flash
    _sidata = LOADADDR(.data);

    .bss (NOLOAD) : {
        . = ALIGN(4);
        _sbss = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        _ebss = .;
    } > ram

    . = ALIGN(8);
    _heap_start = .;
    _heap_end = ORIGIN(ram) + LENGTH(ram) - 0x4000;

    _stack_top = ORIGIN(ram) + LENGTH(ram);   /* = 0x2002_0000 */

    /DISCARD/ : {
        *(.ARM.*)
        *(.comment)
        *(.note*)
        *(.eh_frame*)
    }
}
