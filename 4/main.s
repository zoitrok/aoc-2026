SLOTS   =       88              ; barcodes on screen, four on each row

FIRST   =       $0479           ; row 3 column 1, the first barcode
FIRSTCOL =      $d879
TOTAL   =       $042a           ; row 1 column 2, sum of instruction lengths
TOTALCOL =      $d82a
RESULT  =       $0402           ; row 0 column 2, total of part one
RESULTCOL =     $d802

ROWS    =       22              ; part two, rows of the long barcode on screen
MID     =       11              ; row where the instruction grows
GRID    =       $0478           ; row 3 column 0
GRIDCOL =       $d878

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

                lda #$00        ; black border and background
                sta $d020
                sta $d021

                ldx #$00        ; clear screen
                lda #$20
clear
                sta $0400,x
                sta $0500,x
                sta $0600,x
                sta $0700,x
                inx
                bne clear

                ldx #$07        ; total in white, starts at zero
                lda #$01
colors
                sta TOTALCOL,x
                dex
                bpl colors
                lda #$30
                sta TOTAL+7

                jsr top

barcode
                ldy #$00        ; read a barcode, up to the end of its line
read
rdptr
                lda input
                inc rdptr+1     ; increase read pointer
                bne readskip
                inc rdptr+2
readskip
                cmp #$ff
                beq readdone
                sta buf,y
                iny
                bne read
readdone
                sty len
                cpy #$00
                bne found
                jmp second      ; empty line is end of input
found

                ldx #$07        ; show it, eight columns
show
                lda #$20        ; blank past the end
                ldy #$06
                cpx len
                bcs showplot    ; branch if x>=len
                ldy buf,x
                lda chars,y
showplot
                jsr plot
                dex
                bpl show
                jsr wait

                lda #$00        ; shortest instruction first
                sta p
try
                inc p
                lda #$01
                sta fits

                ldx p           ; nothing known about the instruction yet
                lda #$06
tryclear
                sta instr-1,x
                dex
                bne tryclear

                ldy #$00        ; x walks the barcode, y the instruction
match
                lda buf,x
                cmp #$06
                beq matchnext   ; unknown fits any color
                lda instr,y
                cmp #$06
                bne matchcmp
                lda buf,x       ; first color seen here, it decides
                sta instr,y
matchcmp
                cmp buf,x
                beq matchnext
                dec fits        ; two colors in the same place
                beq matchdone
matchnext
                iny             ; instruction repeats
                cpy p
                bne matchskip
                ldy #$00
matchskip
                inx
                cpx len
                bne match

matchdone
                ldx p           ; instruction so far as squares
                dex
squares
                ldy instr,x
                lda #$a0
                jsr plot
                dex
                bpl squares
                jsr wait

                lda fits
                beq try         ; one longer

                ldx p           ; the repeats as balls
                ldy #$00
balls
                cpx len
                beq add
                sty n
                lda instr,y
                tay
                lda #$51
                jsr plot
                ldy n
                iny
                cpy p
                bne ballskip
                ldy #$00
ballskip
                inx
                bne balls

add
                lda p           ; total = total + length of instruction
                sta n
addloop
                jsr count
                dec n
                bne addloop

                clc             ; next barcode ten columns on
                lda scrptr+1
                adc #10
                sta scrptr+1
                sta colptr+1
                bcc slotskip
                inc scrptr+2
                inc colptr+2
slotskip
                dec slot
                bne slotdone
                jsr top         ; screen is full, start over
slotdone
                jmp barcode

second
                lda #$36        ; part two, basic rom out for more room
                sta $01

                ldx #$07        ; keep the total of part one above
keep
                lda TOTAL,x
                sta RESULT,x
                lda #$0f
                sta RESULTCOL,x
                lda #$20
                sta TOTAL,x
                dex
                bpl keep
                lda #$30        ; length starts at zero
                sta TOTAL+7

                jsr join        ; one long barcode this time

                lda #<input     ; show the start of it
                sta wlo
                lda #>input
                sta whi
                lda #<GRID
                sta sqptr+1
                lda #>GRID
                sta sqptr+2
                lda #$00
                sta plo
                sta phi
                sta col
                sta row
                sta marked
                sta sqrows
                jsr redraw

longer
                lda marked      ; color back where the last one failed
                beq grow
                lda old
                jsr paint
                dec marked
grow
                inc plo         ; instruction one longer
                bne growskip
                inc phi
growskip
                jsr count

                lda #$a0        ; one more of the barcode becomes a square
sqptr
                sta GRID
                inc sqptr+1
                bne sqskip
                inc sqptr+2
sqskip
                inc col
                lda col
                cmp #40
                bne copystart
                lda #$00        ; next row
                sta col
                lda row
                cmp #MID
                beq scroll
                inc row
                bne copystart
scroll
                clc             ; stay on the middle row, move the barcode
                lda wlo
                adc #40
                sta wlo
                bcc scrollskip
                inc whi
scrollskip
                sec
                lda sqptr+1
                sbc #40
                sta sqptr+1
                bcs scrolldraw
                dec sqptr+2
scrolldraw
                lda #MID
                sta sqrows
                jsr redraw

copystart
                lda #>input     ; instruction is the start of the barcode
                sta cpsrc+2
                lda #>long
                sta cpdst+2
                ldx phi
                ldy #$00
copy
                cpx #$00
                bne copybyte    ; whole pages left
                cpy plo
                beq copied
copybyte
cpsrc
                lda input,y
cpdst
                sta long,y
                iny
                bne copy
                inc cpsrc+2
                inc cpdst+2
                dex
                jmp copy

copied
                clc             ; the rest must repeat it
                lda #<input
                adc plo
                sta rd+1
                lda #>input
                adc phi
                sta rd+2
                lda #>long
                sta ins+2
                sta insw+2
                lda #$00
                sta pg
                tay
check
rd
                lda input
                bpl checkcell
                jmp fitsall     ; end of barcode
checkcell
                cmp #$06
                beq checknext   ; unknown fits any color
                tax
ins
                lda long,y
                cmp #$06
                bne checkcmp
                txa             ; first color seen here, it decides
insw
                sta long,y
checkcmp
                stx n
                cmp n
                bne fail        ; two colors in the same place
checknext
                inc rd+1
                bne checkskip
                inc rd+2
checkskip
                iny             ; instruction repeats
                bne checkwrap
                inc ins+2
                inc insw+2
                inc pg
checkwrap
                cpy plo
                bne check
                lda pg
                cmp phi
                bne check
                lda #>long
                sta ins+2
                sta insw+2
                lda #$00
                sta pg
                tay
                beq check

fail
                lda pal,x       ; remember the color of the cell
                sta old
                sec             ; check if it is on screen
                lda rd+1
                sbc wlo
                sta n
                lda rd+2
                sbc whi
                tax
                cpx #>(ROWS*40)
                bcc failshow
                bne failwait
                lda n
                cmp #<(ROWS*40)
                bcs failwait
failshow
                clc             ; white where it failed
                lda n
                adc #<GRIDCOL
                sta paint+1
                txa
                adc #>GRIDCOL
                sta paint+2
                lda #$01
                sta marked
                jsr paint
failwait
                jsr wait
                jmp longer

fitsall
                lda wlo         ; found it, show the colors it decided
                sta fsrc+1
                lda whi
                sta fsrc+2
                sec             ; screen starts this far into instruction
                lda wlo
                sbc #<input
                sta n
                lda whi
                sbc #>input
                tax
                clc
                lda n
                adc #<long
                sta fins+1
                txa
                adc #>long
                sta fins+2
                sec             ; and this far from its first repeat
                lda plo
                sbc n
                sta leftlo
                stx n
                lda phi
                sbc n
                sta lefthi
                lda #<GRID
                sta fscr+1
                sta fcol+1
                lda #>GRID
                sta fscr+2
                lda #>GRIDCOL
                sta fcol+2
                lda #$00
                sta kind
final
fsrc
                lda input
                bmi halt        ; end of barcode
fins
                ldy long
                lda pal,y
fcol
                sta GRIDCOL
                tya
                ora kind
                tay
                lda kinds,y
fscr
                sta GRID

                inc fsrc+1
                bne finalins
                inc fsrc+2
finalins
                inc fins+1
                bne finalscr
                inc fins+2
finalscr
                inc fscr+1
                inc fcol+1
                bne finalleft
                inc fscr+2
                inc fcol+2
finalleft
                lda leftlo
                bne finaldec
                dec lefthi
finaldec
                dec leftlo
                lda leftlo
                ora lefthi
                bne finalend

                lda #<long      ; instruction repeats, balls from here
                sta fins+1
                lda #>long
                sta fins+2
                lda plo
                sta leftlo
                lda phi
                sta lefthi
                lda #16
                sta kind
finalend
                lda fscr+1
                cmp #<(GRID+ROWS*40)
                bne final
                lda fscr+2
                cmp #>(GRID+ROWS*40)
                bne final
halt
                jmp halt

paint
                sta GRIDCOL     ; color in a
                rts

redraw
                lda wlo         ; the barcode from the top of the screen
                sta rsrc+1
                lda whi
                sta rsrc+2
                lda #<GRID
                sta rscr+1
                sta rcol+1
                lda #>GRID
                sta rscr+2
                lda #>GRIDCOL
                sta rcol+2
                lda #$00
                sta rw
redrawrow
                lda #$00        ; squares on the rows of the instruction
                ldx rw
                cpx sqrows
                bcc redrawkind
                lda #$08        ; balls and question marks below
redrawkind
                sta kind
                ldx #39
redrawcell
rsrc
                ldy input,x
                bpl redrawpal
                ldy #$07        ; past the end
redrawpal
                lda pal,y
rcol
                sta GRIDCOL,x
                tya
                ora kind
                tay
                lda kinds,y
rscr
                sta GRID,x
                dex
                bpl redrawcell

                clc             ; next row
                lda rsrc+1
                adc #40
                sta rsrc+1
                bcc redrawskip
                inc rsrc+2
redrawskip
                clc
                lda rscr+1
                adc #40
                sta rscr+1
                sta rcol+1
                bcc redrawnext
                inc rscr+2
                inc rcol+2
redrawnext
                inc rw
                lda rw
                cmp #ROWS
                bne redrawrow
                rts

join
                lda #<input     ; take the line ends out of the input
                sta jsrc+1
                sta jdst+1
                lda #>input
                sta jsrc+2
                sta jdst+2
                lda #$00
                sta n
joinloop
jsrc
                lda input
                inc jsrc+1
                bne joinskip
                inc jsrc+2
joinskip
                cmp #$ff
                bne joinkeep
                ldx n
                bne joinfill    ; two line ends is end of input
                inc n
                bne joinloop
joinkeep
                ldx #$00
                stx n
jdst
                sta input
                inc jdst+1
                bne joinloop
                inc jdst+2
                bne joinloop

joinfill
                lda jdst+1      ; end of barcode from here on
                sta fill+1
                lda jdst+2
                sta fill+2
filloop
                lda #$ff
fill
                sta input
                inc fill+1
                bne fillskip
                inc fill+2
fillskip
                lda fill+1
                cmp jsrc+1
                bne filloop
                lda fill+2
                cmp jsrc+2
                bne filloop
                rts

top
                lda #<FIRST     ; screen and color ram share the low byte
                sta scrptr+1
                sta colptr+1
                lda #>FIRST
                sta scrptr+2
                lda #>FIRSTCOL
                sta colptr+2
                lda #SLOTS
                sta slot
                rts

plot
scrptr
                sta FIRST,x     ; char in a, color in y, column in x
                lda pal,y
colptr
                sta FIRSTCOL,x
                rts

wait
                lda #250        ; wait for the raster below the screen
waitline
                cmp $d012
                bne waitline
waitpast
                cmp $d012       ; and for it to move on
                beq waitpast
                rts

count
                ldx #$07        ; total = total + 1, last digit first
countloop
                lda TOTAL,x
                cmp #$20
                beq countone
                cmp #$39
                beq countcarry
                inc TOTAL,x
                rts
countone
                lda #$31
                sta TOTAL,x
                rts
countcarry
                lda #$30
                sta TOTAL,x
                dex
                bpl countloop
                rts

slot
        .byt 0          ; barcodes left before the screen is full
len
        .byt 0          ; length of barcode
p
        .byt 0          ; length of instruction
fits
        .byt 0          ; 1 if instruction fits barcode
n
        .byt 0

plo
        .byt 0          ; part two, length of instruction
phi
        .byt 0
wlo
        .byt 0          ; address of the barcode cell at top of screen
whi
        .byt 0
col
        .byt 0          ; where on screen the instruction ends
row
        .byt 0
sqrows
        .byt 0          ; rows that are all instruction
rw
        .byt 0
kind
        .byt 0          ; 0 squares, 8 balls and question marks, 16 balls
pg
        .byt 0          ; page of instruction being checked
marked
        .byt 0          ; 1 if a failed cell is white
old
        .byt 0          ; and the color it had
leftlo
        .byt 0          ; cells left before the instruction repeats
lefthi
        .byt 0

buf
        .dsb 8,0        ; the barcode, 6 for unknown
instr
        .dsb 8,0        ; the instruction, 6 for any color

pal
        .byt 2,8,7,5,6,4        ; red, orange, yellow, green, blue, violet
        .byt 11,0               ; dark grey for unknown, black past the end

chars
        .byt $a0,$a0,$a0,$a0,$a0,$a0    ; squares for colors
        .byt $3f                        ; question mark for unknown

kinds
        .byt $a0,$a0,$a0,$a0,$a0,$a0,$a0,$20    ; instruction
        .byt $51,$51,$51,$51,$51,$51,$3f,$20    ; barcode
        .byt $51,$51,$51,$51,$51,$51,$51,$20    ; repeats

input
#include "input.s"
input_end
        .byt $ff        ; end of input
long                    ; part two builds its instruction in the free memory
