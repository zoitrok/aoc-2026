VICE ?= x64sc
CC = $(HOME)/.local/opt/llvm-mos/bin/mos-c64-clang
CFLAGS = -std=c23 -Os -Wall -Wextra

all: main.prg

main.prg: main.c input.h
	$(CC) $(CFLAGS) -o $@ main.c

# Puzzle input as a list of numbers, each line ending with 0
input.h: input.txt
	sed '/^$$/d; s/-/,/; s/$$/,0,/' $< > $@

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

warp: main.prg
	$(VICE) -warp -autostartprgmode 1 main.prg

clean:
	rm -f main.prg main.prg.elf input.h

.PHONY: all run warp clean
