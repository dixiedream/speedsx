ZIG ?= zig
PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
OPTIMIZE ?= ReleaseSafe
# Keep Zig caches out of the repo (especially when `install` runs as root).
ZIG_GLOBAL_CACHE_DIR ?= /tmp/speedsx-zig-cache$(if $(USER),-$(USER),)
export ZIG_GLOBAL_CACHE_DIR

TARGET := speedsx
OUT_DIR := zig-out
BIN := $(OUT_DIR)/bin/$(TARGET)

VERSION ?= dev

.PHONY: all build release install uninstall test smoke clean help appimage

all: build

build:
	$(ZIG) build -Doptimize=$(OPTIMIZE)

release:
	$(ZIG) build -Doptimize=ReleaseFast -Dstrip=true

install:
	# Installs to $(PREFIX) (often /usr/local); typically run: sudo make install
	DESTDIR="$(DESTDIR)" $(ZIG) build install --cache-dir "${ZIG_GLOBAL_CACHE_DIR}" --prefix "$(PREFIX)" -Doptimize=ReleaseFast -Dstrip=true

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

appimage: release
	@if [ "$$(uname -s)" != "Linux" ]; then \
		echo "AppImage builds are supported on Linux only." >&2; \
		exit 1; \
	fi
	VERSION="$(VERSION)" "$(CURDIR)/packaging/appimage/build-appimage.sh" "$(VERSION)"

clean:
	rm -rf "$(OUT_DIR)"
	-rm -rf "${ZIG_GLOBAL_CACHE_DIR}"

help:
	@echo "SpeedSX Makefile targets:"
	@echo "  build    - zig build (OPTIMIZE=$(OPTIMIZE))"
	@echo "  release  - optimized stripped binary in $(OUT_DIR)/bin/"
	@echo "  install  - install under PREFIX=$(PREFIX); usually sudo make install (Zig cache: $(ZIG_GLOBAL_CACHE_DIR))"
	@echo "  uninstall- remove installed binary"
	@echo "  test     - run core unit tests"
	@echo "  smoke    - run speedsx --version (dummy video on Linux)"
	@echo "  appimage - Linux AppImage in $(OUT_DIR)/ (VERSION=$(VERSION))"
	@echo "  clean    - remove zig-out and .zig-cache"
	@echo ""
	@echo "Variables: ZIG, PREFIX, OPTIMIZE, VERSION, ZIG_GLOBAL_CACHE_DIR"
