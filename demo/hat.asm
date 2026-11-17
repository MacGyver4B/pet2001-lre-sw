; MTU spiral hat for the PET 2001 LRE, drawn through the GDP driver at $E900
; algorithm and parameters from the Data Becker Hires 8000 BASIC sample (Ceffy 2017):
;   XP=144 XR=1.5*PI YP=56 ZP=64, ZT=ZI*XP/ZP, XL=INT(.5+SQR(XP^2-ZT^2))
;   XT=SQR(XI^2+ZT^2)*XF, YY=(SIN(XT)+.4*SIN(3*XT))*YF, X1=XI+ZI+160, Y1=99-YY+ZI
; sin/sqrt are table driven (r in 1/4 steps), hidden lines by a horizon per column
; (drawn front to back: a point is shown only if it is above everything in front of it)
!to "hat.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
CMD = $e900 : TEXT = $e906 : GRAPH = $e909
p = $fb                         ; pointer into rec[] = 4*r4 (sq lo, mid, hi, yy)

        jsr GRAPH
        lda #$07 : jsr CMD      ; reset + clear
        lda #$00 : jsr CMD      ; pen
        lda #$02 : jsr CMD      ; pen down
        lda #0 : sta $03a8 : sta $03aa  ; left part, left aligned
        sta $03a9 : lda #191 : sta $03ab
        ldx #0
-       lda title1,x : beq + : jsr CMD : inx : bne -
+       lda #0 : sta $03a8 : sta $03aa  ; right part, right aligned (6 px per char)
        lda #320-6*14 : sta $03a9 : lda #191 : sta $03ab
        ldx #0
-       lda title2,x : beq + : jsr CMD : inx : bne -
+       ldx #0 : lda #200       ; horizon = bottom
-       sta miny0,x : sta miny1,x : inx : bne -
        lda #<rec : sta p : lda #>rec : sta p+1
        lda #128 : sta row      ; ZI = +64 (front) ... -64 (back)

rowlp   ldx row
        txa : sec : sbc #64 : sta zi
        lda zl,x : sta zt : lda zm,x : sta zt+1 : lda zh,x : sta zt+2
        lda xls,x : sta xlim
        eor #$ff : clc : adc #1 : sta xi : lda #$ff : sta xi+1   ; XI = -XL
        lda xlim : bne collp
        lda #0 : sta xi+1                                           ; XL = 0 -> XI = 0

collp   ; |XI| -> v = 16*XI^2 + 16*ZT^2
        lda xi : ldy xi+1 : bpl +
        eor #$ff : clc : adc #1
+       tax
        clc
        lda xsl,x : adc zt   : sta v
        lda xsm,x : adc zt+1 : sta v+1
        lda xsh,x : adc zt+2 : sta v+2
up      ldy #4                  ; while sq[r4+1] <= v: r4++
        lda v   : cmp (p),y : iny
        lda v+1 : sbc (p),y : iny
        lda v+2 : sbc (p),y
        bcc down
        lda p : clc : adc #4 : sta p : bcc up : inc p+1 : bcs up
down    ldy #0                  ; while sq[r4] > v: r4--
        lda v   : cmp (p),y : iny
        lda v+1 : sbc (p),y : iny
        lda v+2 : sbc (p),y
        bcs have
        lda p : sec : sbc #4 : sta p : bcs down : dec p+1 : bcc down
have    ldy #3 : lda (p),y : sta yy
        ; Y1 = 99 + ZI - YY   (16 bit, must be 0..198)
        ldx #0 : lda yy : bpl + : dex   ; X = sign extension of YY
+       stx yyh
        lda zi : clc : adc #99 : sec : sbc yy : sta y1          ; 35..163 - YY
        lda #0 : sbc yyh : sta y1+1
        bne next                ; <0 or >255
        lda y1 : cmp #199 : bcs next
        ; X1 = XI + ZI + 160
        lda zi : bpl + : lda #$ff : !byte $2c
+       lda #0
        sta x1+1
        lda xi : clc : adc zi : sta x1
        lda xi+1 : adc x1+1 : sta x1+1
        lda x1 : clc : adc #160 : sta x1 : bcc + : inc x1+1
+       ; horizon
        ldx x1 : lda x1+1 : bne hi1
        lda y1 : cmp miny0,x : bcs next : sta miny0,x : bcc plot
hi1     lda y1 : cmp miny1,x : bcs next : sta miny1,x
plot    lda x1+1 : sta $03a8 : lda x1 : sta $03a9
        lda #0 : sta $03aa : sta $03a5 : sta $03a7
        lda #199 : sec : sbc y1 : sta $03ab
        lda #$10 : jsr CMD      ; zero length vector = one dot
next    ; XI++ until XI > XL
        inc xi : bne + : inc xi+1
+       lda xi+1 : bmi again
        lda xi : cmp xlim : beq again : bcs endrow
again   jmp collp
endrow  dec row : bpl +
        jmp done
+       jmp rowlp

done    lda #0 : sta $9e        ; wait for a key, then back to text
-       lda $9e : beq -
        lda #0 : sta $9e
        jsr TEXT
        rts

title1  !text "PET 2001 LRE 320X200",0
title2  !text "MTU SPIRAL HAT",0
row     !byte 0
zi      !byte 0
yy      !byte 0
yyh     !byte 0
xlim    !byte 0
xi      !word 0
x1      !word 0
y1      !word 0
zt      !byte 0,0,0
v       !byte 0,0,0
zl      !bin "row.bin",129,0
zm      !bin "row.bin",129,129
zh      !bin "row.bin",129,258
xls     !bin "row.bin",129,387
xsl     !bin "xsq.bin",145,0
xsm     !bin "xsq.bin",145,145
xsh     !bin "xsq.bin",145,290
miny0   !fill 256,0
miny1   !fill 256,0
rec     !bin "rec.bin"
