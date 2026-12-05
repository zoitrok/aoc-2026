VICE ?= x64sc

all: main.prg

main.prg: main.s input.s
	xa -o $@ main.s

# Puzzle input as a byte table, one line per barcode, r=0 to v=5, ?=6,
# every barcode ends with 255
input.s: input.txt Makefile
	tr 'roygbv?' '0123456' < $< | sed -e 's/./&,/g' -e 's/$$/255/' \
		-e 's/^/                .byt    /' > $@

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

warp: main.prg
	$(VICE) -warp -autostartprgmode 1 main.prg

clean:
	rm -f main.prg input.s

.PHONY: all run warp clean
