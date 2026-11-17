!to "t_fonts.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
scr = $8000 : att = $8800 : p = $fb : q = $fd
        lda #14 : sta $e84c          ; text mode (lower case)
        ldx #0 : lda #32             ; clear screen, attributes 0
-       sta scr,x : sta scr+$100,x : sta scr+$200,x : sta scr+$300,x
        inx : bne -
        txa
-       sta att,x : sta att+$100,x : sta att+$200,x : sta att+$300,x
        inx : bne -
        ldx #0                       ; title
-       lda title,x : beq + : sta scr,x : inx : bne -
+
        ; rows 1..16: bank b
        lda #<(scr+40) : sta p : lda #>(scr+40) : sta p+1
        ldx #0
row     ; label: hex digit + ':' in bank 0
        ldy #0 : lda #32 : sta (p),y
        txa : cmp #10 : bcc + : sbc #9 : bne ++   ; A..F -> screen 1..6
+       ora #$30
++      iny : sta (p),y : iny : lda #':' : sta (p),y
        ; sample text from col 3 on
        lda raw,x : bne rawrow
        ldy #3
-       lda sample-3,y : sta (p),y : iny : cpy #40 : bne -
        beq attr
rawrow  sta tmp : ldy #3
-       lda tmp : sta (p),y : inc tmp : iny : cpy #40 : bne -
attr    lda p+1 : clc : adc #8 : sta q+1 : lda p : sta q   ; q = attribute row
        txa : ldy #3
-       sta (q),y : iny : cpy #40 : bne -
        clc : lda p : adc #40 : sta p : bcc + : inc p+1
+       cpx #5 : bne +           ; blank line after bank 5
        clc : lda p : adc #40 : sta p : bcc + : inc p+1
+       inx : cpx #16 : bne row
        ; row 18 wave text, row 20 blink text
        ldx #39
-       lda wtxt,x : sta scr+19*40,x : lda btxt,x : sta scr+21*40,x : lda ztxt,x : sta scr+23*40,x
        lda #1 : sta att+21*40,x : dex : bpl -
        lda #$02 : sta $8f80         ; ATTREN on
        ; animation loop
loop    ldx #39
wcol    txa : clc : adc t
mod6    cmp #6 : bcc +
        sbc #6 : jmp mod6
+       tay : lda seq,y : sta att+19*40,x
        dex : bpl wcol
        ; blink: cols 18..39 of row 20, every 8th tick toggle
        lda t2 : and #8 : beq + : lda #11 : bne ++
+       lda #1
++      ldx #18
-       sta att+21*40,x : inx : cpx #40 : bne -
        lda t2 : and #2 : beq + : lda #10 : bne ++
+       lda #1
++      ldx #39
-       sta att+23*40,x : dex : bpl -
        inc t2
        inc t : lda t : cmp #6 : bcc + : lda #0 : sta t
+       ; wait 3 jiffies
        ldx #3
wj      lda $8f
wj2     cmp $8f : beq wj2
        dex : bne wj
        jmp loop
t !byte 0
t2 !byte 0
tmp !byte 0
seq !byte 1,1,1,9,9,9
;          0 1 2 3 4 5 6  7 8 9 A B C  D E F
raw !byte 0,0,0,0,0,0,91,64,0,0,0,0,128,64,0,0
title  !scr "lre zeichensatz-demo: attribut = bank",0
sample !scr "Der Commodore PET 2001 kann jetzt    "
wtxt   !scr "  wellenschrift nur durch attribute!    "
btxt   !scr "  blinkt per bank 11: dieser teil blinkt"
ztxt   !scr "  zittern: bank 1 <-> 10 (1 pixel)      "
