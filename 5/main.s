PRESSES =       3               ; buttons pressed before the oven starts
KEYS    =       9               ; buttons that still work
FRAMES  =       3               ; frames a button stays lit

TOTAL   =       $0402           ; row 0 column 2, sum of the settings
TOTALCOL =      $d802
DISP    =       $0422           ; row 0 column 34, display of the oven
DISPCOL =       $d822
PANEL   =       $042a           ; row 1 column 2, the buttons
PANELCOL =      $d82a
FIRST   =       $0478           ; row 3 column 0, the first setting
FIRSTCOL =      $d878
RESULT  =       $040c           ; row 0 column 12, sum of part one
RESULTCOL =     $d80c

SIDE    =       13              ; part two, chars on a side of the map
MAP     =       $04d5           ; row 5 column 13
MAPCOL  =       $d8d5
LIMIT   =       10000           ; first setting the display has no room for
REACHED =       $10             ; marks of part two
DONE    =       $20

CHARSET =       $3800           ; rom chars and after them the map
MARK    =       $4000           ; a byte of marks for every setting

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

                lda #$33        ; char rom in, a copy of the first 64
                sta $01
                ldx #$00
chars
                lda $d000,x
                sta CHARSET,x
                lda $d100,x
                sta CHARSET+$100,x
                inx
                bne chars
                lda #$37
                sta $01
                lda #$1e        ; chars from the copy
                sta $d018

                ldy #$06        ; the map is six pages of chars, all blank
                lda #$00
blank
                sta CHARSET+$200,x
                inx
                bne blank
                inc blank+2
                dey
                bne blank

                ldy #$28        ; and no setting has any marks
unmark
                sta MARK,x
                inx
                bne unmark
                inc unmark+2
                dey
                bne unmark

                ldx #$07        ; total in white
                lda #$01
colors
                sta TOTALCOL,x
                dex
                bpl colors

                ldx #$03        ; display in green
                lda #$05
dispcolors
                sta DISPCOL,x
                dex
                bpl dispcolors

                ldx #28         ; buttons in grey
panel
                lda keys,x
                sta PANEL,x
                lda #$0b
                sta PANELCOL,x
                dex
                bpl panel

                lda #$01        ; the oven starts at zero, no presses yet
                sta MARK

round
                ldx #$06        ; sum of this round, starts at zero
                lda #$20
zero
                sta TOTAL,x
                dex
                bpl zero
                lda #$30
                sta TOTAL+7

                lda #<FIRST     ; screen and color ram share the low byte
                sta scrptr+1
                sta colptr+1
                lda #>FIRST
                sta scrptr+2
                lda #>FIRSTCOL
                sta colptr+2

                lda #<MARK      ; walk every setting there is
                sta mkptr+1
                lda #>MARK
                sta mkptr+2
                lda #$00
                sta srclo
                sta srchi

scan
mkptr
                lda MARK
                and seen
                beq scannext    ; not on the display after last round

                lda srclo       ; show it on the display
                sta vlo
                lda srchi
                sta vhi
                jsr text
                ldx #$03
disp
                lda txt,x
                sta DISP,x
                dex
                bpl disp

                lda #$00        ; and press every button
                sta op
press
                lda srclo
                sta vlo
                lda srchi
                sta vhi
                ldx op
                lda oplo,x
                sta button+1
                lda ophi,x
                sta button+2
button
                jsr bksp        ; carry set if the oven refuses
                lda #$01        ; white if it worked, red if not
                bcc pressed
                lda #$02
pressed
                sta ink
                jsr light
                lda ink
                cmp #$01
                bne hold
                jsr store
hold
                ldx #FRAMES
holdloop
                jsr wait
                dex
                bne holdloop
                lda #$0b        ; button back to grey
                sta ink
                jsr light
                inc op
                lda op
                cmp #KEYS
                bne press

scannext
                inc mkptr+1
                bne scanskip
                inc mkptr+2
scanskip
                jsr step
                beq scanned
                jmp scan
scanned

                ldx #50         ; a second to look at the round
rest
                jsr wait
                dex
                bne rest

                asl seen        ; what was found is where the next starts
                asl next
                inc presses
                lda presses
                cmp #PRESSES+1
                beq second
                jmp round

second
                ldx #$07        ; part two, keep the sum of part one beside
keep
                lda TOTAL,x
                sta RESULT,x
                lda #$0f
                sta RESULTCOL,x
                lda #$20
                sta TOTAL,x
                dex
                bpl keep
                lda #$30
                sta TOTAL+7

                ldx #180        ; settings of part one off the screen
                lda #$20
wipe
                sta FIRST-1,x
                sta FIRST+179,x
                dex
                bne wipe

                ldy #SIDE       ; the map, a dot for every setting
maprow
                ldx #$00
mapcell
                lda mapchar
mapscr
                sta MAP,x
                lda #$01
mapcol
                sta MAPCOL,x
                inc mapchar
                inx
                cpx #SIDE
                bne mapcell
                clc             ; screen and color ram share the low byte
                lda mapscr+1
                adc #40
                sta mapscr+1
                sta mapcol+1
                bcc mapskip
                inc mapscr+2
                inc mapcol+2
mapskip
                dey
                bne maprow

                inc part        ; from zero again, any number of presses
                lda #REACHED
                sta next
                lda #$00
                sta vlo
                sta vhi
                jsr store

sweep
                lda #<MARK      ; walk every setting there is
                sta swld+1
                sta swst+1
                lda #>MARK
                sta swld+2
                sta swst+2
                lda #$00
                sta srclo
                sta srchi
                sta fresh
visit
swld
                lda MARK
                and #REACHED+DONE
                cmp #REACHED
                bne visitnext   ; not reached, or its buttons are pressed
                ora #DONE
swst
                ora MARK
                sta fresh
                jsr swput

                lda srclo       ; show it on the display
                sta vlo
                lda srchi
                sta vhi
                jsr text
                ldx #$03
disp2
                lda txt,x
                sta DISP,x
                dex
                bpl disp2

                lda #$00        ; and press every button
                sta op
press2
                lda srclo
                sta vlo
                lda srchi
                sta vhi
                ldx op
                lda oplo,x
                sta button2+1
                lda ophi,x
                sta button2+2
button2
                jsr bksp        ; carry set if the oven refuses
                bcs refused
                jsr store
refused
                inc op
                lda op
                cmp #KEYS
                bne press2

visitnext
                inc swld+1
                inc swst+1
                bne visitskip
                inc swld+2
                inc swst+2
visitskip
                jsr step
                beq swept
                jmp visit
swept
                lda fresh       ; again if any button was pressed
                beq halt
                jmp sweep

halt
                jmp halt

swput
                lda swst+1      ; the marks back where they came from
                sta swback+1
                lda swst+2
                sta swback+2
                lda fresh
swback
                sta MARK
                rts

step
                inc srclo       ; next setting, zero flag after the last
                bne stepskip
                inc srchi
stepskip
                lda srclo
                cmp #<LIMIT
                bne stepdone
                lda srchi
                cmp #>LIMIT
stepdone
                rts

                ; the buttons, setting in vlo and vhi

bksp
                jsr todec       ; last digit falls off
                lda dig+1
                sta dig
                lda dig+2
                sta dig+1
                lda dig+3
                sta dig+2
                lda #$00
                sta dig+3
                jmp fromdec

sub03
                lda #$00        ; every 0 becomes 3
                ldx #$03
                bne subst
sub19
                lda #$01        ; every 1 becomes 9
                ldx #$09
subst
                sta from
                stx to
                jsr todec
                ldx len         ; only the digits on the display
substloop
                dex
                bmi substdone
                lda dig,x
                cmp from
                bne substloop
                lda to
                sta dig,x
                bne substloop
substdone
                jmp fromdec

mul6
                asl vlo         ; times two
                rol vhi
                lda vlo
                sta tlo
                lda vhi
                sta thi
                asl vlo         ; times four
                rol vhi
                clc             ; four and two is six
                lda vlo
                adc tlo
                sta vlo
                lda vhi
                adc thi
                sta vhi
                clc
                rts

mul8
                ldx #$03
mul8loop
                asl vlo
                rol vhi
                bcs mul8done    ; far too much for the display
                dex
                bne mul8loop
mul8done
                rts

div2
                lsr vhi
                ror vlo
                clc             ; the lost half is just dropped
                rts

key7
                lda #$07        ; a new last digit
                bne key
key1
                lda #$01
key
                sta from
                lda vlo         ; no room for a fifth digit
                cmp #<1000
                lda vhi
                sbc #>1000
                bcs keydone
                jsr mul10
                clc
                lda vlo
                adc from
                sta vlo
                bcc keyskip
                inc vhi
keyskip
                clc
keydone
                rts

octal
                ldx #$00        ; three bits is one digit
octloop
                lda vlo
                and #$07
                sta dig,x
                ldy #$03
octshift
                lsr vhi
                ror vlo
                dey
                bne octshift
                inx
                cpx #$04
                bne octloop
                lda vlo         ; a fifth digit is too much
                ora vhi
                beq octdone
                sec
                rts
octdone
                jmp fromdec

                ; setting in vlo and vhi is on the display after this round

store
                lda vlo         ; no more than four digits
                cmp #<LIMIT
                lda vhi
                sbc #>LIMIT
                bcs stored
                clc
                lda #<MARK
                adc vlo
                sta stld+1
                sta stst+1
                lda #>MARK
                adc vhi
                sta stld+2
                sta stst+2
stld
                lda MARK
                sta n
                and next
                bne stored      ; found already
                lda n
                ora next
stst
                sta MARK

                lda part
                beq storetext
                jsr todec       ; a new one, a dot on the map
                jsr dot
                jmp storeadd
storetext
                jsr text        ; a new one, show it
                ldy presses
                ldx #$03
storeshow
                lda txt,x
                jsr plot
                dex
                bpl storeshow
                clc             ; next setting four columns on
                lda scrptr+1
                adc #$04
                sta scrptr+1
                sta colptr+1
                bcc storeskip
                inc scrptr+2
                inc colptr+2
storeskip
storeadd
                jsr add
stored
                rts

                ; dot for the setting in dig, a hundred on every line

dot
                clc
                lda dig+3       ; line is the first two digits
                asl
                asl
                adc dig+3
                asl
                adc dig+2
                sta py
                lda dig+1       ; and the last two is how far in
                asl
                asl
                adc dig+1
                asl
                adc dig
                sta px

                lda py          ; the char it is in
                lsr
                lsr
                lsr
                tax
                lda px
                lsr
                lsr
                lsr
                clc
                adc mapline,x
                sta tlo
                lda #$00
                sta thi
                ldx #$03        ; eight bytes a char
dotshift
                asl tlo
                rol thi
                dex
                bne dotshift
                lda py
                and #$07
                ora tlo
                sta dotld+1
                sta dotst+1
                clc
                lda thi
                adc #>CHARSET
                sta dotld+2
                sta dotst+2
                lda px
                and #$07
                tax
dotld
                lda CHARSET
                ora dots,x
dotst
                sta CHARSET
                rts

                ; vlo and vhi to digits, ones first, and back

todec
                ldx #$03
todecloop
                lda #$00
                sta dig,x
todecsub
                sec             ; take away 1000, 100 and 10 while it goes
                lda vlo
                sbc powlo,x
                tay
                lda vhi
                sbc powhi,x
                bcc todecnext
                sty vlo
                sta vhi
                inc dig,x
                bne todecsub
todecnext
                dex
                bne todecloop
                lda vlo         ; the ones are what is left
                sta dig

                ldx #$04        ; digits on the display, at least one
todeclen
                lda dig-1,x
                bne todecdone
                dex
                cpx #$01
                bne todeclen
todecdone
                stx len
                rts

fromdec
                lda #$00
                sta vlo
                sta vhi
                ldx #$03
fromloop
                jsr mul10
                clc
                lda vlo
                adc dig,x
                sta vlo
                bcc fromskip
                inc vhi
fromskip
                dex
                bpl fromloop
                clc             ; the oven never refuses these
                rts

mul10
                lda vlo
                sta tlo
                lda vhi
                sta thi
                asl vlo         ; times four
                rol vhi
                asl vlo
                rol vhi
                clc             ; and one is five
                lda vlo
                adc tlo
                sta vlo
                lda vhi
                adc thi
                sta vhi
                asl vlo         ; times two is ten
                rol vhi
                rts

text
                jsr todec       ; setting as four chars, blanks in front
                ldx #$03
                ldy #$00
textloop
                lda #$20
                cpx len
                bcs textput     ; branch if x>=len
                lda dig,x
                ora #$30
textput
                sta txt,y
                iny
                dex
                bpl textloop
                rts

light
                ldx op          ; button in the color of ink
                ldy keypos,x
                lda keylen,x
                tax
                lda ink
lightloop
                sta PANELCOL,y
                iny
                dex
                bne lightloop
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

add
                ldx #$07        ; total = total + setting, last digit first
                ldy #$00
                sty n
addloop
                cpy #$04        ; setting is used up, only the carry left
                bcc adddigit
                lda n
                beq added
adddigit
                lda TOTAL,x     ; blank counts as zero
                and #$0f
                clc
                adc n
                cpy #$04
                bcs addcarry
                adc dig,y
addcarry
                sta sum
                lda #$00
                sta n
                lda sum
                cmp #10
                bcc addput
                sbc #10
                inc n
addput
                ora #$30
                sta TOTAL,x
                iny
                dex
                bpl addloop
added
                rts

presses
        .byt 1          ; buttons pressed when this round is done
seen
        .byt 1          ; mark of the settings the round starts from
next
        .byt 2          ; mark of the settings it finds
part
        .byt 0          ; 1 in part two
fresh
        .byt 0          ; not 0 if the sweep pressed any button
mapchar
        .byt 64         ; next char of the map
px
        .byt 0          ; where the dot goes
py
        .byt 0
op
        .byt 0          ; button being pressed
ink
        .byt 0          ; color of that button
n
        .byt 0          ; carry of the sum
sum
        .byt 0

srclo
        .byt 0          ; setting the buttons are pressed on
srchi
        .byt 0
vlo
        .byt 0          ; setting on the display
vhi
        .byt 0
tlo
        .byt 0
thi
        .byt 0

dig
        .dsb 4,0        ; digits of the setting, ones first
len
        .byt 0          ; digits on the display
txt
        .dsb 4,0        ; the setting as chars
from
        .byt 0          ; digit to replace, or to add
to
        .byt 0

powlo
        .byt 0,<10,<100,<1000
powhi
        .byt 0,>10,>100,>1000

pal
        .byt 0,14,7,1   ; light blue, yellow and white for the rounds

keys
        .byt 2,11,19,16,32      ; bksp
        .byt 48,62,51,32        ; 0>3
        .byt 42,54,32           ; *6
        .byt 55,32              ; 7
        .byt 15,3,20,32         ; oct
        .byt 42,56,32           ; *8
        .byt 49,32              ; 1
        .byt 49,62,57,32        ; 1>9
        .byt 47,50              ; /2

keypos
        .byt 0,5,9,12,14,18,21,23,27
keylen
        .byt 4,3,2,1,3,2,1,3,2

oplo
        .byt <bksp,<sub03,<mul6,<key7,<octal,<mul8,<key1,<sub19,<div2
ophi
        .byt >bksp,>sub03,>mul6,>key7,>octal,>mul8,>key1,>sub19,>div2

mapline
        .byt 64,77,90,103,116,129,142,155,168,181,194,207,220
dots
        .byt $80,$40,$20,$10,$08,$04,$02,$01
