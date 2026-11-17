!to "t_gfx.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
xl = $fb : xh = $fc : yy = $fd : pl = $fe : ph = $ff
        sei
        lda #$01 : sta $8f80     ; GMODE on -> $8000-$9FFF bitmap
        ; clear 8000 bytes ($8000-$9F3F) - NOT up to $9FFF, $9F80 is the register!
        lda #0 : sta pl : lda #$80 : sta ph : ldy #0 : ldx #31
-       lda #0
--      sta (pl),y : iny : bne --
        inc ph : dex : bne -
        ldy #$3f
-       sta (pl),y : dey : bpl -
        ; frame: top/bottom
        lda #0 : sta xl : sta xh
-       lda #0 : sta yy : jsr plot
        lda #199 : sta yy : jsr plot
        inc xl : bne + : inc xh
+       lda xh : cmp #1 : bne - : lda xl : cmp #64 : bne -
        ; left/right + two diagonals y = 0..199
        lda #0 : sta yy
-       lda #0 : sta xl : sta xh : jsr plot
        lda #<319 : sta xl : lda #>319 : sta xh : jsr plot
        lda yy : sta xl : lda #0 : sta xh : jsr plot          ; x = y
        clc : lda yy : adc #120 : sta xl : lda #0 : adc #0 : sta xh : jsr plot ; x = y+120
        inc yy : lda yy : cmp #200 : bne -
        ; text register check: $9F80 shadow readable
        ; wait for any key (PIA1 scan, IRQ stays off), then text mode and back to BASIC
wkey    ldx #9
wrow    stx $e810 : lda $e812 : cmp #$ff : bne got
        dex : bpl wrow : bmi wkey
got     lda #$01 : sta $9f80     ; OFF register: back to text
        cli : rts

; plot (xh:xl, yy), C64 layout at $8000
plot    lda yy : lsr : lsr : lsr : tax          ; row
        lda rowlo,x : sta pl : lda rowhi,x : sta ph
        lda xl : and #$f8 : clc : adc pl : sta pl
        lda xh : adc ph : sta ph
        lda yy : and #7 : tay
        lda xl : and #7 : tax
        lda (pl),y : ora bits,x : sta (pl),y
        rts
bits    !byte $80,$40,$20,$10,$08,$04,$02,$01
rowlo   !for r,0,24 { !byte <($8000+r*320) }
rowhi   !for r,0,24 { !byte >($8000+r*320) }
