ZIG ?= zig
PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
OPTIMIZE ?= ReleaseSafe

TARGET := speedsx
OUT_DIR := zig-out
BIN := $(OUT_DIR)/bin/$(TARGET)

.PHONY: all build release install uninstall test smoke clean help

all: build

build:
	$(ZIG) build -Doptimize=$(OPTIMIZE)

release:
	$(ZIG) build -Doptimize=ReleaseFast -Dstrip=true

install:
	DESTDIR="$(DESTDIR)" $(ZIG) build install --prefix "$(PREFIX)" -Doptimize=$(OPTIMIZE)

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/$(TARGET)"

test:
	$(ZIG) build test

smoke: build
	@if [ "$$(uname -s)" = "Linux" ]; then \
		SDL_VIDEODRIVER=dummy "$(BIN)" --version; \
	else \
		"$(BIN)" --version; \
	fi

clean:
	rm -rf "$(OUT_DIR)"
	-rm -rf .zig-cache

help:
	@echo "SpeedSX Makefile targets:"
	@echo "  build    - zig build (OPTIMIZE=$(OPTIMIZE))"
	@echo "  release  - optimized stripped binary in $(OUT_DIR)/bin/"
	@echo "  install  - install under PREFIX=$(PREFIX) (DESTDIR supported)"
	@echo "  uninstall- remove installed binary"
	@echo "  test     - run core unit tests"
	@echo "  smoke    - run speedsx --version (dummy video on Linux)"
	@echo "  clean    - remove zig-out and .zig-cache"
	@echo ""
	@echo "Variables: ZIG, PREFIX, OPTIMIZE"