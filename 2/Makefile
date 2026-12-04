VICE ?= x64sc

all: main.prg

main.prg: main.s input.s
	xa -o $@ main.s

# Puzzle input as a byte table, one .byt per color, r=0 to v=5
input.s: input.txt
	tr -cd 'roygbv' < $< | tr 'roygbv' '012345' | fold -w 1 \
		| sed 's/^/                .byt    /' > $@

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

warp: main.prg
	$(VICE) -warp -autostartprgmode 1 main.prg

clean:
	rm -f main.prg input.s

.PHONY: all run warp clean
