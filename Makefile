ZIG ?= zig
PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin
OPTIMIZE ?= ReleaseSafe

TARGET := speedsx
OUT_DIR := zig-out

.PHONY: all build install uninstall test clean

all: build

build:
	$(ZIG) build -Doptimize=$(OPTIMIZE)

install:
	DESTDIR="$(DESTDIR)" $(ZIG) build install --prefix "$(PREFIX)" -Doptimize=$(OPTIMIZE)

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/$(TARGET)"

test:
	$(ZIG) build test

clean:
	rm -rf "$(OUT_DIR)"
	-rm -rf .zig-cache
