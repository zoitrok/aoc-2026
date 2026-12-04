SIZE    =       141             ; rows and columns in the grid

BITMAP  =       $2000
SCREEN  =       $0400           ; colors of the bitmap
PLOT    =       $2418           ; row 3 column 11, top left of the grid
CELLS   =       $0483
COUNT   =       $3c10           ; row 22 column 18, squares of part one
COUNTCOL =      $0782           ; part two on the row below

grid    =       $4000           ; one page per row, one byte per column

                ; basic header

                .word   $0801           ; load address
                * = $0801

                .word   basicend        ; pointer to next line
                .word   2026            ; line number
                .byt    $9e,"2061",0    ; sys 2061
basicend
                .word   0               ; end of program

setup
                sei             ; nothing may disturb the raster waits

                lda #$33        ; character rom instead of i/o
                sta $01
                ldx #79         ; copy the ten digits
copy
                lda $d180,x
                sta font,x
                dex
                bpl copy
                lda #$36        ; i/o back, and ram instead of basic
                sta $01

                lda #$00        ; black border
                sta $d020

                lda #>BITMAP    ; clear bitmap
                sta clrptr+2
                ldx #$00
                lda #$00
clear
clrptr
                sta BITMAP,x
                inx
                bne clear
                inc clrptr+2
                ldy clrptr+2
                cpy #>(BITMAP+$2000)
                bne clear

                lda #$18        ; bitmap at $2000, colors at $0400
                sta $d018
                lda #$3b        ; bitmap mode
                sta $d011
                lda #$c8        ; not multicolor
                sta $d016

                lda #<CELLS     ; addresses of the rows of colors
                sta scrlo
                lda #>CELLS
                sta scrhi
                ldx #$00
rows
                clc
                lda scrlo,x
                adc #40
                sta scrlo+1,x
                lda scrhi,x
                adc #$00
                sta scrhi+1,x
                inx
                cpx #17
                bne rows

unpack
                lda #$00        ; input to the grid and to the bitmap
                sta row
unpackrow
                ldx row         ; keep address of this line of the bitmap
                lda plotptr+1
                sta ylo,x
                lda plotptr+2
                sta yhi,x

                ldy #$00        ; offset in bitmap, eight per byte
                ldx #$00        ; column in grid
unpackbyte
                jsr read
plotptr
                sta PLOT,y
                sta bits
unpackbit
                asl bits        ; one byte per bit, leftmost first
                lda #$00
                rol
wrptr
                sta grid,x
                inx
                txa
                and #$07
                bne unpackbit

                tya
                clc
                adc #$08
                tay
                cpx #144
                bne unpackbyte

                inc wrptr+2     ; next row of the grid

                inc row
                lda row
                and #$07
                beq unpackcell
                inc plotptr+1   ; next line of the same cells
                bne unpacknext
                inc plotptr+2
                jmp unpacknext
unpackcell
                clc             ; first line of the cells below
                lda plotptr+1
                adc #<313
                sta plotptr+1
                lda plotptr+2
                adc #>313
                sta plotptr+2
unpacknext
                lda row
                cmp #SIZE
                bne unpackrow

                lda #$00        ; part one first
                sta part

start
                ldx #$00        ; grey on black
                lda #$c0
colors
                sta SCREEN,x
                sta SCREEN+$100,x
                sta SCREEN+$200,x
                sta SCREEN+$300,x
                inx
                bne colors

                ldx #$03        ; squares found in white
                lda #$10
white
                sta COUNTCOL,x
                sta COUNTCOL+40,x
                dex
                bpl white

                ldx #$02        ; squares start at zero
                lda #10
zero
                sta digits,x
                dex
                bpl zero
                lda #0
                sta digits+3
                jsr show

scan
                lda #$00
                sta row
                lda #SIZE-1
                sta room
                lda #>grid
                sta topl+2
scanrow
                ldx #$00
scanleft
                stx left
topl
                lda grid,x      ; look for a first corner
                bne scanfirst
                jmp scannext
scanfirst

                stx botl+1      ; second corner is on the same row first
                lda #$00
                sta down
                lda topl+2
                sta topr+2
scanline
                sec             ; it can't be further right than the
                lda room        ; rows left below it
                sbc down
                sec
                adc left
                bcs scanwide
                cmp #SIZE
                bcc scanfits
scanwide
                lda #SIZE
scanfits
                sta scanend+1

                ldy left
scanright
                iny             ; step right to a second corner
scanend
                cpy #SIZE
                beq scandown
topr
                lda grid,y
                beq scanright

                sty right
                tya             ; steps right to the second corner
                sec
                sbc left
                sta size
                clc
                adc row         ; are steps down to the fourth
                adc #>grid
                sta botl+2
                adc down        ; steps down to the second
                sta botr+2      ; are more steps down to the third
                tya
                sec
                sbc down        ; and steps left to the third
                sta botr+1
botl
                lda grid        ; fourth corner
                beq scanright
botr
                lda grid        ; third corner
                beq scanright

                jsr found
                ldy right
                jmp scanright

scandown
                lda part        ; part one, no rotated squares
                beq scannext

                inc down        ; second corner on the row below
                lda left
                cmp down
                bcc scannext    ; fourth corner left of the grid
                lda down
                cmp room
                bcs scannext    ; third corner below the grid
                inc topr+2
                dec botl+1      ; steps down are steps left to the fourth
                jmp scanline

scannext
                ldx left
                inx
                cpx #SIZE
                beq scanbelow
                jmp scanleft
scanbelow
                inc topl+2      ; next row
                dec room
                inc row
                lda row
                cmp #SIZE
                beq finished
                jmp scanrow

finished
                lda part        ; part two, same thing with rotated squares
                bne halt
                inc part
                clc             ; and shown on the row below
                lda showptr+1
                adc #<320
                sta showptr+1
                lda showptr+2
                adc #>320
                sta showptr+2
                jmp start
halt
                jmp halt

found
                jsr count
                jsr show

                lda left        ; the corners, clockwise from the first
                sta cx
                sec
                sbc down
                sta cx+3
                lda right
                sta cx+1
                sec
                sbc down
                sta cx+2
                lda row
                sta cy
                clc
                adc down
                sta cy+1
                clc
                adc size
                sta cy+2
                sec
                sbc down
                sta cy+3

                ldx #$03        ; corners in white
corners
                stx n
                ldy cy,x
                lda cx,x
                tax
                jsr mark
                ldx n
                dex
                bpl corners

                jsr outline     ; show the square for a while
                jsr wait
                jsr outline
                rts

outline
                lda #$00        ; walk the first side, i right and j down
                sta i
                sta j
                ldx size        ; one step at a time the long way
                ldy down
                cpx down
                bcs outlineflat
                ldx down
                ldy size
outlineflat
                stx long
                sty short
                stx n
                txa
                lsr
                sta err
outlineloop
                dec n           ; stop before the second corner
                bne outlinestep
                rts
outlinestep
                lda size
                cmp down
                bcc outlinesteep

                inc i           ; one step right
                clc
                lda err
                adc short
                bcs outlinedown
                cmp long
                bcc outlineerr
outlinedown
                sbc long
                inc j           ; and now and then one down
                jmp outlineerr

outlinesteep
                inc j           ; one step down
                clc
                lda err
                adc short
                bcs outlineright
                cmp long
                bcc outlineerr
outlineright
                sbc long
                inc i           ; and now and then one right
outlineerr
                sta err

                clc             ; first side, right and down
                lda cx
                adc i
                tax
                clc
                lda cy
                adc j
                tay
                jsr flip

                sec             ; second side, down and left
                lda cx+1
                sbc j
                tax
                clc
                lda cy+1
                adc i
                tay
                jsr flip

                sec             ; third side, left and up
                lda cx+2
                sbc i
                tax
                sec
                lda cy+2
                sbc j
                tay
                jsr flip

                clc             ; fourth side, up and right
                lda cx+3
                adc j
                tax
                sec
                lda cy+3
                sbc i
                tay
                jsr flip
                jmp outlineloop

flip
                stx px          ; flip the pixel at column x, row y
                sty py
                lda ylo,y
                sta fliprd+1
                sta flipwr+1
                lda yhi,y
                sta fliprd+2
                sta flipwr+2
                txa
                and #$07
                tay
                txa
                and #$f8
                tax
fliprd
                lda BITMAP,x
                eor mask,y
flipwr
                sta BITMAP,x
                ldx px
                ldy py
                rts

mark
                sty py          ; white for the cell at column x, row y
                tya
                lsr
                lsr
                lsr
                tay
                lda scrlo,y
                sta markptr+1
                lda scrhi,y
                sta markptr+2
                txa
                lsr
                lsr
                lsr
                tay
                lda #$10
markptr
                sta SCREEN,y
                ldy py
                rts

wait
                ldy part        ; frames to show each square
                ldx hold,y
waitloop
                lda #$ff        ; a raster line that comes once per frame
waitline
                cmp $d012
                bne waitline
waitpast
                cmp $d012
                beq waitpast
                dex
                bne waitloop
                rts

count
                ldx #$03        ; squares = squares + 1, last digit first
countloop
                lda digits,x
                cmp #10
                beq countone
                cmp #9
                beq countcarry
                inc digits,x
                rts
countone
                lda #1
                sta digits,x
                rts
countcarry
                lda #0
                sta digits,x
                dex
                bpl countloop
                rts

show
                ldy #$00        ; four digits, eight bytes each
                sty n
showdigit
                ldx n
                lda digits,x
                asl
                asl
                asl
                tax
showbyte
                lda font,x
showptr
                sta COUNT,y
                inx
                iny
                tya
                and #$07
                bne showbyte
                inc n
                cpy #32
                bne showdigit
                rts

read
rdptr
                lda input       ; next byte of input
                inc rdptr+1     ; increase read pointer
                bne readskip
                inc rdptr+2
readskip
                rts

part
        .byt 0          ; 0 for part one, 1 for part two
row
        .byt 0          ; row of the first corner
left
        .byt 0          ; column of the first corner
right
        .byt 0          ; column of the second corner
size
        .byt 0          ; steps right from first corner to second
down
        .byt 0          ; steps down from first corner to second
room
        .byt 0          ; rows below the first corner
cx
        .byt 0,0,0,0    ; columns of the four corners
cy
        .byt 0,0,0,0    ; rows of the four corners
i
        .byt 0          ; steps walked along the side, right
j
        .byt 0          ; and down
long
        .byt 0
short
        .byt 0
err
        .byt 0
bits
        .byt 0
px
        .byt 0
py
        .byt 0
n
        .byt 0

hold
        .byt 2,1        ; frames to show each square, by part

digits
        .byt 10,10,10,0 ; squares found, 10 for a blank

mask
        .byt $80,$40,$20,$10,$08,$04,$02,$01

font
        .dsb 80,0       ; the ten digits
        .dsb 8,0        ; and a blank

scrlo
        .dsb 18,0       ; address of each row of colors in the grid
scrhi
        .dsb 18,0

ylo
        .dsb SIZE,0     ; address of each line of the bitmap in the grid
yhi
        .dsb SIZE,0

input
#include "input.s"
input_end
