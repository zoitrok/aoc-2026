VICE ?= x64sc

all: main.prg

main.prg: main.s input.s
	xa -o $@ main.s

# Puzzle input as a bit table, 18 bytes per row, # is a set bit
input.s: input.txt
	tr '.#' '01' < $< | sed -e 's/$$/000/' -e 's/[01]\{8\}/%&,/g' \
		-e 's/,$$//' -e 's/^/                .byt    /' > $@

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

warp: main.prg
	$(VICE) -warp -autostartprgmode 1 main.prg

clean:
	rm -f main.prg input.s

.PHONY: all run warp clean
