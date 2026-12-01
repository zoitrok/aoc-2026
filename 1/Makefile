VICE ?= x64sc

all: main.prg

main.prg: main.s input.s
	xa -o $@ main.s

# Puzzle input as a word table, one .word per line of input.txt
input.s: input.txt
	sed -n 's/^[0-9][0-9]*$$/                .word   &/p' $< > $@

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

clean:
	rm -f main.prg input.s

.PHONY: all run clean
