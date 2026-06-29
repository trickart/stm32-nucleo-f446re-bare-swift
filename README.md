# STM32 Nucleo-F446RE Bare-Metal Swift

A bare-metal LED blink firmware for the STM32 Nucleo-F446RE board, written entirely in Swift using Embedded Swift. No vendor SDKs, no C runtime — just Swift.

## Requirements

- **Board**: [NUCLEO-F446RE](https://www.st.com/en/evaluation-tools/nucleo-f446re.html) (STM32F446RET6 / Cortex-M4)
- **Toolchain**: [Swift 6.3](https://www.swift.org/install/) (`org.swift.630202603201a`)
- **Flash tool**: stlink (`brew install stlink`)

## Build & Flash

```
make build
make flash
```

Once flashed, the user LED (LD2, PA5) blinks continuously.

![Blinking LED on Nucleo-F446RE](docs/blink.gif)

## How It Works

The build pipeline produces an ELF directly.

```
swiftc (--triple armv7em-none-none-eabi)
  → lld → ELF
    → llvm-objcopy -O binary → .bin
      → st-flash → board
```

The firmware is fully self-contained. Since we link with `-nostdlib`, all runtime
dependencies (memcpy, heap allocator, 64-bit shift helpers, etc.) are provided
in pure Swift.

## Project Structure

```
├── Package.swift
├── Makefile
├── toolset.json            # Swift compiler & linker flags
├── linker/
│   └── f446re.ld           # Linker script (Flash 512KB, SRAM 128KB)
└── Sources/
    ├── Application/
    │   ├── Startup.swift    # Vector table, reset handler, memory init
    │   └── Application.swift# LED blink (PA5 GPIO)
    ├── MemoryPrimitives/
    │   ├── MemoryPrimitives.swift  # memset / memcpy / memmove stubs
    │   └── AEABI.swift             # ARM EABI memory functions
    ├── HeapAllocator/
    │   └── HeapAllocator.swift     # posix_memalign / free
    └── SoftInt/
        └── SoftInt.swift           # __aeabi_llsl / __aeabi_llsr
```

## Memory Map

| Region | Address       | Size  |
|--------|---------------|-------|
| Flash  | `0x0800_0000` | 512KB |
| SRAM   | `0x2000_0000` | 128KB |
| Stack  | `0x2002_0000` | 16KB (top of SRAM, grows down) |

## Binary Size

```
$ make size
   text    data     bss     dec     hex filename
   3106      52      12    3170     c62 .build/armv7em-none-none-eabi/release/Application
```

## Acknowledgments

- [pico-bare-swift](https://github.com/kishikawakatsumi/pico-bare-swift) — Bare-metal Swift on Raspberry Pi Pico, which inspired the approach used in this project.

## License

This project is released under the [MIT License](LICENSE).
