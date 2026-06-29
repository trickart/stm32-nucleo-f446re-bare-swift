TOOLCHAINS := org.swift.630202603201a
TRIPLE     := armv7em-none-none-eabi

ELF := .build/$(TRIPLE)/release/Application
BIN := build/app.bin

LLD_DIR := $(shell xcrun --toolchain $(TOOLCHAINS) -f ld.lld | xargs dirname)
OBJCOPY := $(shell xcrun --toolchain $(TOOLCHAINS) -f llvm-objcopy)
export PATH := $(LLD_DIR):$(PATH)

.PHONY: build flash clean size

build:
	@mkdir -p build
	TOOLCHAINS=$(TOOLCHAINS) swift build -c release \
		--triple $(TRIPLE) --toolset toolset.json --product Application
	$(OBJCOPY) -O binary $(ELF) $(BIN)
	@echo "==> $(BIN) ($$(wc -c < $(BIN)) bytes)"

flash: build
	st-flash --reset write $(BIN) 0x08000000

size: build
	@xcrun --toolchain $(TOOLCHAINS) -f llvm-size | xargs -I{} {} $(ELF)

clean:
	TOOLCHAINS=$(TOOLCHAINS) swift package clean
	rm -rf .build build
