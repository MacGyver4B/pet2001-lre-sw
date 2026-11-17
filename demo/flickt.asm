; flicker benchmark: copy two 8000-byte LRE pictures alternately into the bitmap
!to "flickt.prg",cbm
*=$6000
cnt = $0330               ; 16-bit number of copies
        lda #0 : sta cnt : sta cnt+1 : sta $9e
        lda #$01 : sta $8f80          ; graphics on
loop    jsr copya : jsr incc
        lda cnt : cmp #100 : beq done
        jsr copyb : jsr incc
        lda cnt : cmp #100 : bne loop
done    lda #$01 : sta $9f80          ; graphics off
        lda #0 : sta $9e
        rts
incc    inc cnt : bne + : inc cnt+1
+       rts
copya   ldx #0
ca
!for p,0,30 { lda $2000+p*256,x : sta $8000+p*256,x }
        inx : beq + : jmp ca
+
        ldx #63
-       lda $2000+31*256,x : sta $8000+31*256,x : dex : bpl -
        rts
copyb   ldx #0
cb
!for p,0,30 { lda $4000+p*256,x : sta $8000+p*256,x }
        inx : beq + : jmp cb
+
        ldx #63
-       lda $4000+31*256,x : sta $8000+31*256,x : dex : bpl -
        rts
