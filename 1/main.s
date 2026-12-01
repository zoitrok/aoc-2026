CHROUT  =       $ffd2

                ; basic header

                .word   $0801           ; load address
                * = $0801

                .word   basicend        ; pointer to next line
                .word   2026            ; line number
                .byt    $9e,"2061",0    ; sys 2061
basicend
                .word   0               ; end of program

setup
                lda #>cnt       ; clear counters
                sta clrptr+2
                ldx #$00
                lda #$00
clrcnt
clrptr
                sta cnt,x
                inx
                bne clrcnt
                inc clrptr+2
                ldy clrptr+2
                cpy #>cnt_end
                bne clrcnt

                lda #<input     ; reset read pointer
                sta rdptr+1
                lda #>input
                sta rdptr+2

count
                lda rdptr+1     ; check if read pointer reached the end
                cmp #<input_end
                bne countnext
                lda rdptr+2
                cmp #>input_end
                beq top3

countnext
                jsr read        ; low byte of number
                tax
                jsr read        ; high byte of number
                clc
                adc #>cnt
                sta incptr+2
incptr
                inc cnt,x
                jmp count

top3
                ldy #$00        ; find the most common number three times
pick
                lda #$00
                sta n
                lda #>cnt
                sta scanptr+2
                ldx #$00
scan
scanptr
                lda cnt,x
                cmp n
                bcc scanskip    ; branch if count<best
                beq scanskip    ; branch if count=best

                sta n           ; most common so far
                stx nlo
                lda scanptr+2
                sta nhi
scanskip
                inx
                bne scan
                inc scanptr+2
                lda scanptr+2
                cmp #>cnt_end
                bne scan

                lda nlo
                sta tlo,y
                tax
                lda nhi
                sta zeroptr+2
                sec
                sbc #>cnt       ; counter address back to number
                sta thi,y

                lda #$00        ; clear counter so it's not found again
zeroptr
                sta cnt,x

                iny
                cpy #$03
                bne pick

multiply
                lda tlo         ; r = first * second * third
                sta r
                lda thi
                sta r+1
                lda #$00
                sta r+2
                sta r+3

                ldy #$01
                jsr mul
                ldy #$02
                jsr mul

decimal
                ldy #$09        ; ten digits, last one first
digit
                lda #$00
                ldx #32         ; divide all 32 bits of r by 10
div
                asl r
                rol r+1
                rol r+2
                rol r+3
                rol
                cmp #10
                bcc divskip     ; branch if A<10
                sbc #10
                inc r
divskip
                dex
                bne div

                ora #$30        ; remainder to petscii
                sta d,y

                dey
                bpl digit

                ldx #$00        ; replace leading zeros with spaces
strip
                lda d,x
                cmp #$30
                bne print
                lda #$20
                sta d,x
                inx
                cpx #$09
                bne strip

print
                ldx #$00
printloop
                lda d,x
                jsr CHROUT
                inx
                cpx #$0a
                bne printloop

                rts

read
rdptr
                lda input       ; next byte of input
                inc rdptr+1     ; increase read pointer
                bne readskip
                inc rdptr+2
readskip
                rts

mul
                lda tlo,y       ; r = r * number y
                sta b
                lda thi,y
                sta b+1

                ldx #$03        ; move r to m and clear r
mulcopy
                lda r,x
                sta m,x
                lda #$00
                sta r,x
                dex
                bpl mulcopy

mulloop
                lsr b+1
                ror b
                bcc mulskip     ; branch if bit not set

                clc             ; r = r + m
                lda r
                adc m
                sta r
                lda r+1
                adc m+1
                sta r+1
                lda r+2
                adc m+2
                sta r+2
                lda r+3
                adc m+3
                sta r+3
mulskip

                asl m           ; m = m * 2
                rol m+1
                rol m+2
                rol m+3

                lda b           ; check if any bits left
                ora b+1
                bne mulloop

                rts

tlo
        .byt 0,0,0      ; three most common numbers, low bytes
thi
        .byt 0,0,0      ; three most common numbers, high bytes
r
        .byt 0,0,0,0    ; result
m
        .byt 0,0,0,0
b
        .byt 0,0

n
        .byt 0          ; highest count so far
nlo
        .byt 0
nhi
        .byt 0

d
        .dsb 10,$20     ; result in decimal

cnt
        .dsb 1024,0     ; one counter per number, 0-1023
cnt_end

input
#include "input.s"
input_end
