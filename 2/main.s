SPEED   =       1               ; pixels to scroll per frame

ROW     =       $05e0           ; row 12, the waypoints
ROWCOL  =       $d9e0
DIST    =       $042a           ; row 1 column 2, distance travelled
DISTCOL =       $d82a
LABEL   =       $0441           ; row 1 column 25, "up next"
LABELCOL =      $d841
NEXT    =       $0449           ; row 1 column 33, next five waypoints
NEXTCOL =       $d849
RESULT  =       $047a           ; row 3 column 2, distance of part one
RESULTCOL =     $d87a           ; part two on the row below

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

                ldx #39         ; a line of squares for the waypoints
                lda #$a0
squares
                sta ROW,x
                dex
                bpl squares

                ldx #$06        ; up next
label
                lda text,x
                sta LABEL,x
                lda #$0f
                sta LABELCOL,x
                dex
                bpl label

                ldx #$04        ; squares for the next five waypoints
                lda #$a0
nextsquares
                sta NEXT,x
                dex
                bpl nextsquares

                ldx #$07        ; distance in white, results in grey
colors
                lda #$01
                sta DISTCOL,x
                lda #$0f
                sta RESULTCOL,x
                sta RESULTCOL+40,x
                dex
                bpl colors

                ldx #127        ; two sprites for the robot
copy
                lda robot,x
                sta $0340,x
                dex
                bpl copy

                lda #120        ; robot stands at column 12
                sta $d000
                lda #$00
                sta $d010
                lda #$01
                sta $d027
                sta $d015

                lda #$00        ; part one first
                sta part

start
                ldx #$06        ; distance starts at zero
                lda #$20
zero
                sta DIST,x
                dex
                bpl zero
                lda #$30
                sta DIST+7

                lda #$00        ; start at red
                sta left
                sta scroll
                sta wave
                sta cross
                sta done

                lda #<input     ; reset read pointer
                sta rdptr+1
                lda #>input
                sta rdptr+2

                jsr draw
                jsr place
                jsr next

frame
                lda done
                bne finished

                lda #140        ; wait for the raster above the waypoints
above
                cmp $d012
                bne above
                lda scroll      ; 38 columns, scrolled
                sta $d016

                lda #180        ; wait for the raster below the robot
below
                cmp $d012
                bne below
                lda #$00        ; 38 columns, not scrolled
                sta $d016

                lda #SPEED
                sta n
steps
                jsr step
                lda done
                bne finished
                dec n
                bne steps
                jmp frame

finished
                ldx #$07        ; keep the distance, part one above part two
                lda part
                bne second
first
                lda DIST,x
                sta RESULT,x
                dex
                bpl first

                jsr sort        ; part two, same thing with input rearranged
                inc part
                jmp start

second
                lda DIST,x
                sta RESULT+40,x
                dex
                bpl second
halt
                jmp halt

step
                lda cross       ; check if robot is crossing the line
                beq walk

                inc wave        ; weave to the other side of the line
                lda wave
                and #$0f
                sta wave
                jsr place
                dec cross
                bne stepdone
                jsr next        ; and then go for the next waypoint
                rts

walk
                dec scroll      ; waypoints move one pixel left
                bpl arrive

                lda #$07        ; and one column left every eight pixels
                sta scroll
                inc left
                lda left
                cmp #$06
                bne stepdraw
                lda #$00
                sta left
stepdraw
                jsr draw

arrive
                jsr place       ; robot hops along
                lda scroll      ; check if robot is at a waypoint
                bne stepdone

                jsr count
                lda left        ; column 12 has the same color as column 0
                cmp target
                bne stepdone
                lda #$08        ; right color, weave here
                sta cross
stepdone
                rts

place
                ldx wave
                ldy scroll
                lda ypos,x
                cpx #$08
                bcs placebelow  ; branch if wave>=8

                sec             ; hop up when above the line
                sbc hop,y
                sta $d001
                lda #$00        ; over the line on the way down
                beq placelegs
placebelow
                clc             ; hop down when below the line
                adc hop,y
                sta $d001
                lda #$01        ; under the line on the way up
placelegs
                sta $d01b

                tya             ; move legs every four pixels
                lsr
                lsr
                clc
                adc #$0d
                sta $07f8
                rts

draw
                ldy left        ; color the waypoints, column 0 first
                ldx #$00
drawloop
                lda pal,y
                sta ROWCOL,x
                iny
                cpy #$06
                bne drawskip
                ldy #$00
drawskip
                inx
                cpx #40
                bne drawloop
                rts

count
                ldx #$07        ; distance = distance + 1, last digit first
countloop
                lda DIST,x
                cmp #$20
                beq countone
                cmp #$39
                beq countcarry
                inc DIST,x
                rts
countone
                lda #$31
                sta DIST,x
                rts
countcarry
                lda #$30
                sta DIST,x
                dex
                bpl countloop
                rts

next
                ldy #$04        ; show the next five waypoints
nextloop
rdptr
                lda input,y
                tax
                lda pal,x
                sta NEXTCOL,y
                dey
                bpl nextloop

                stx target      ; first of them is where robot goes next
                cpx #$06
                bne nextskip
                inc done        ; end of input
nextskip
                inc rdptr+1     ; increase read pointer
                bne nextdone
                inc rdptr+2
nextdone
                rts

sort
                ldx #$05        ; clear counters
                lda #$00
sortclear
                sta cntlo,x
                sta cnthi,x
                dex
                bpl sortclear

                lda #<input     ; count each color
                sta cntptr+1
                lda #>input
                sta cntptr+2
sortcount
cntptr
                ldx input
                cpx #$06
                beq sortwrite   ; end of input
                inc cntlo,x
                bne sortnext
                inc cnthi,x
sortnext
                inc cntptr+1
                bne sortcount
                inc cntptr+2
                jmp sortcount

sortwrite
                lda #<input     ; write them back, furthest moves first
                sta wrptr+1
                lda #>input
                sta wrptr+2
                ldy #$00
sortcolor
                ldx order,y
sortfill
                lda cntlo,x     ; check if any left of this color
                ora cnthi,x
                beq sortdone
                lda cntlo,x
                bne sortdec
                dec cnthi,x
sortdec
                dec cntlo,x
                txa
wrptr
                sta input
                inc wrptr+1
                bne sortfill
                inc wrptr+2
                jmp sortfill
sortdone
                iny
                cpy #$06
                bne sortcolor
                rts

part
        .byt 0          ; 0 for part one, 1 for part two
left
        .byt 0          ; color of column 0, and of the robot's waypoint
scroll
        .byt 0          ; pixels scrolled, 0-7
wave
        .byt 0          ; position in ypos, 0 above the line, 8 below
cross
        .byt 0          ; pixels left to the other side of the line
target
        .byt 0          ; color robot is going to
done
        .byt 0
n
        .byt 0

pal
        .byt 2,8,7,5,6,4        ; red, orange, yellow, green, blue, violet
        .byt 0                  ; black for end of input

order
        .byt 0,5,4,3,2,1        ; red, then backwards from violet
cntlo
        .byt 0,0,0,0,0,0        ; number of each color in input
cnthi
        .byt 0,0,0,0,0,0

text
        .byt $15,$10,$20,$0e,$05,$18,$14        ; up next, as screen codes

ypos
        .byt 133,134,137,140,145,150,153,156    ; above the line and down
        .byt 157,156,153,150,145,140,137,134    ; below the line and up

hop
        .byt 0,1,3,4,4,4,3,1    ; height of hop, by pixels scrolled

robot
        .byt $24,0,0    ; left foot forward
        .byt $7e,0,0
        .byt $db,0,0
        .byt $ff,0,0
        .byt $7e,0,0
        .byt $3c,0,0
        .byt $ff,0,0
        .byt $bd,0,0
        .byt $24,0,0
        .byt $64,0,0
        .dsb 34,0

        .byt $24,0,0    ; right foot forward
        .byt $7e,0,0
        .byt $db,0,0
        .byt $ff,0,0
        .byt $7e,0,0
        .byt $3c,0,0
        .byt $ff,0,0
        .byt $bd,0,0
        .byt $24,0,0
        .byt $26,0,0
        .dsb 34,0

input
#include "input.s"
input_end
        .byt 6,6,6,6,6  ; end of input, also seen by up next
