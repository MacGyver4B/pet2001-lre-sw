!to "t_semib.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
scr = $8000 : att = $8800
        sei
        lda #12 : sta $e84c          ; GRAPHIC side -> 2x4 blocks (80x100)
        ldx #0
-       lda pica,x : sta scr,x : lda pica+$100,x : sta scr+$100,x
        lda pica+$200,x : sta scr+$200,x
        lda #12 : sta att,x : sta att+$100,x : sta att+$200,x : sta att+$300,x
        inx : bne -
        ldx #0
-       lda pica+$300,x : sta scr+$300,x : inx : cpx #$c0 : bne -
        ldx #39                      ; bottom row: label in bank 1
-       lda lbla,x : sta scr+960,x : lda #1 : sta att+960,x : dex : bpl -
        lda #$02 : sta $8f80         ; ATTREN
        nop : nop : nop
        lda #14 : sta $e84c          ; text side -> 4x2 blocks (160x50)
        ldx #0
-       lda picb,x : sta scr,x : lda picb+$100,x : sta scr+$100,x
        lda picb+$200,x : sta scr+$200,x
        inx : bne -
        ldx #0
-       lda picb+$300,x : sta scr+$300,x : inx : cpx #$c0 : bne -
        ldx #39
-       lda lblb,x : sta scr+960,x : dex : bpl -
        jsr wkey
        lda #0 : sta $8f80           ; ATTREN off (GMODE unaffected by 0)
        ldx #0 : txa
-       sta att,x : sta att+$100,x : sta att+$200,x : sta att+$300,x : inx : bne -
        lda #12 : sta $e84c
        lda #147 : jsr $ffd2         ; clear screen
        cli : rts
wkey    ldx #9                       ; wait release
wr      stx $e810 : lda $e812 : cmp #$ff : bne wkey : dex : bpl wr
wp      ldx #9
wp2     stx $e810 : lda $e812 : cmp #$ff : bne wd : dex : bpl wp2 : bmi wp
wd      rts
lbla !scr " 80x100 blockgrafik 2x4 (bank 12) taste "
lblb !scr "160x50  blockgrafik 4x2 (bank 12) taste "
pica !bin "semi_a.bin"
picb !bin "semi_b.bin"
