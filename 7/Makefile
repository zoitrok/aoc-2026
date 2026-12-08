UAE ?= fs-uae
VBCC ?= $(HOME)/.local/opt/vbcc/bin/vbccm68k
VASM ?= $(HOME)/.local/opt/vasm/bin/vasmm68k_mot

all: hd/main hd/S/startup-sequence

# No linker or C library, compiler output assembled straight to an executable
hd/main: main.c input.h
	mkdir -p hd
	$(VBCC) -quiet -c99 -cpu=68020 -O=1 main.c -o=main.asm
	$(VASM) -quiet -Fhunkexe -nosym -o $@ main.asm

# Puzzle input as C strings, one per line of input.txt
input.h: input.txt
	sed 's/.*/"&\\n"/' $< > $@

# Hard drive directory the Amiga boots from, startup-sequence runs the program
hd/S/startup-sequence:
	mkdir -p hd/S
	echo main > $@

run: all
	$(UAE) --amiga_model=A1200 --hard_drive_0=$(CURDIR)/hd

clean:
	rm -rf hd main.asm input.h

.PHONY: all run clean
