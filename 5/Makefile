VICE ?= x64sc

all: main.prg

main.prg: main.s
	xa -o $@ main.s

run: main.prg
	$(VICE) -autostartprgmode 1 main.prg

warp: main.prg
	$(VICE) -warp -autostartprgmode 1 main.prg

clean:
	rm -f main.prg

.PHONY: all run warp clean
