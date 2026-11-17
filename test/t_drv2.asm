!to "t_drv2.prg",cbm
*=$0401
!word +,10 : !byte $9e : !text "1040",0
+ !word 0
*=$0410
CMD = $e900 : GRAPH = $e909
        jsr GRAPH
        lda #$07 : jsr CMD          ; reset + clear
        lda #$00 : jsr CMD          ; pen
        lda #$02 : jsr CMD          ; pen down
        ldx #0                      ; 8 vectors from (160,100), DX=DY=60
-       lda #0 : sta $03a8 : sta $03aa
        lda #160 : sta $03a9 : lda #100 : sta $03ab
        lda #60 : sta $03a5 : lda #30 : sta $03a7
        txa : ora #$10 : jsr CMD
        inx : cpx #8 : bne -
        lda #0 : sta $03a8 : sta $03aa       ; text at (8,8)
        lda #8 : sta $03a9 : sta $03ab
        ldx #0
-       lda txt,x : beq + : jsr CMD : inx : bne -
+       jsr $e906 : lda #0 : sta $03a8 : sta $03aa : lda #20 : sta $03a9 : lda #180 : sta $03ab : lda #200 : sta $03a5 : lda #0 : sta $03a7 : lda #$10 : jsr CMD : jsr GRAPH : jmp *
txt     !text "LRE 320X200 EF9365",0
