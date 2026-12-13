; PET 2001 LRE - default disk unit and drive (both ROM sets)
;
;   $03C0 UNIT   default unit, 0 = not set (LOAD/SAVE: probe unit 8, else tape;
;                disk commands: 8)
;   $03C1 DRV    default drive 0/1
;   $03C2 NBUF   file name buffer for the "d:" prefix (18 bytes)
;
; Kernal LOAD/SAVE/VERIFY (both sets):
;   no unit given  -> UNIT, or unit 8 if it answers on the IEEE bus, else tape
;   unit given     -> used; units >= 4 become the new UNIT
;   DRV = 1 and no ":" in the name -> "1:" is put in front ("$" -> "$1")
; Set 1, BASIC 4 disk commands: parser starts with UNIT/DRV instead of 8/0,
;   Un / Dn given in a command become the new UNIT/DRV.
; Set 0, Basic Expand: DSTATUS, DCOMMAND use UNIT; DLIST, DPRINT, DSEQ,
;   DIRECTORY, DRUN, MERGE accept ",n" after the name (unit n, new UNIT).
;
; acme -DSET=0 -o disk0.bin -l disk0.lbl disk.asm   ($BC00, free space after Basic Expand)
; acme -DSET=1 -o disk1.bin -l disk1.lbl disk.asm   ($FD60, free space in kernal 4)

UNIT    = $03c0
DRV     = $03c1
NBUF    = $03c2
FNLEN   = $d1
FA      = $d4
FNADR   = $da
STATUS  = $96
CHRGOT  = $0076

!if SET = 0 {
ENDCHK  = $f50e         ; kernal 2: CHRGOT, end of statement -> PLA:PLA:RTS
LISTEN  = $f0ba
UNLSN   = $f183
        *= $bc00
} else {
ENDCHK  = $f54d         ; kernal 4
LISTEN  = $f0d5
UNLSN   = $f1b9
        *= $fd60
}

; default unit for disk commands -> A
dunit   lda UNIT
        bne +
        lda #8
+       rts

; ---- kernal LOAD/SAVE/VERIFY parameters (replaces INX:STX FA, X = 0) ----
kdef    lda UNIT
        bne +
        lda #8                  ; not set: does unit 8 answer?
        sta FA
        jsr LISTEN              ; ATN, listen 8: no answer sets STATUS bit 7
        jsr UNLSN
        lda STATUS
        ldx #0
        stx STATUS
        asl
        lda #8
        bcc +
        lda #1                  ; nobody there: tape as before
+       sta FA
        tax
        rts

; after the file name (replaces JSR ENDCHK): end of statement -> prefix, done
kend    jsr CHRGOT
        bne +
        jsr prefix
        pla
        pla
+       rts

; unit given (replaces STX FA:JSR ENDCHK)
kset    stx FA
        cpx #4
        bcc +
        stx UNIT
+       jsr prefix
        jmp ENDCHK

; put "d:" in front of the name if DRV = 1 (IEEE units, no ":" in the name)
prefix  lda FA
        cmp #8
        bcc pret
        lda DRV
        beq pret
        ldy FNLEN
        beq pret
        cpy #17
        bcs pret
        dey
-       lda (FNADR),y
        cmp #':'
        beq pret
        dey
        bpl -
        ldy #0
        lda (FNADR),y
        cmp #'$'
        beq pdir
        ldy FNLEN
        dey
-       lda (FNADR),y
        sta NBUF+2,y
        dey
        bpl -
        lda DRV
        ora #'0'
        sta NBUF
        lda #':'
        sta NBUF+1
        lda FNLEN
        clc
        adc #2
pset    sta FNLEN
        lda #<NBUF
        sta FNADR
        lda #>NBUF
        sta FNADR+1
pret    rts
pdir    lda FNLEN               ; "$" alone -> "$1"
        cmp #1
        bne pret
        sta NBUF                ; (A = 1, overwritten next)
        lda #'$'
        sta NBUF
        lda DRV
        ora #'0'
        sta NBUF+1
        lda #2
        bne pset

!if SET = 0 {
; ---- Basic Expand ----
; power on (from the ext2 coldhook): no default unit, drive 0, then Basic Expand init
dinit   lda #0
        sta UNIT
        sta DRV
        jmp $b000

; DSTATUS, DCOMMAND (replaces LDA #8:STA FA)
beunit  jsr dunit
        sta FA
        rts

; file name parser of DLIST/DPRINT/DSEQ/DIRECTORY/DRUN/MERGE
; (replaces LDA #8:STA FA:RTS; name at (FNADR), length FNLEN; returns A = 8)
bename  ldy #0                   ; DIRECTORY puts "$" in front: "$ A*" -> "$A*"
-       lda (FNADR),y
        cmp #'$'
        bne ++
        iny
        lda (FNADR),y
        cmp #' '
        bne ++
        lda #'$'                ; move the "$" over the space
        sta (FNADR),y
        dey
        inc FNADR
        bne +
        inc FNADR+1
+       dec FNLEN
        jmp -
++      ldy #0                  ; skip leading spaces ("MERGE NAME" = "MERGENAME")
-       lda (FNADR),y
        cmp #' '
        bne +
        inc FNADR
        bne ++
        inc FNADR+1
++      dec FNLEN
        bne -
        beq bdef
+       ldy FNLEN
        dey
        lda #0
        sta NBUF                ; value
        sta NBUF+1              ; digit count
-       lda (FNADR),y
        cmp #','
        beq bcomma
        sec
        sbc #'0'
        cmp #10
        bcs bdef                ; not a digit: no unit
        sta NBUF+2
        lda NBUF+1              ; only one or two digits
        beq +
        cmp #1
        bne bdef
        lda NBUF+2              ; tens digit: value += 10 * digit
        asl
        asl
        adc NBUF+2
        asl
        adc NBUF
        sta NBUF
        jmp ++
+       lda NBUF+2
        sta NBUF
++      inc NBUF+1
        dey
        bpl -
        bmi bdef                ; no ","
bcomma  lda NBUF+1
        beq bdef                ; "," without digits
-       dey                     ; name ends before "," (without trailing spaces)
        bmi +
        lda (FNADR),y
        cmp #' '
        beq -
+       iny
        sty FNLEN
        lda NBUF
        cmp #4
        bcc bdef
        sta UNIT
        bcs +
bdef    jsr dunit
+       sta FA
        lda #8
        rts

} else {
; ---- BASIC 4 disk command parser ----
; start (replaces LDX #8:STX FA)
b4def   jsr dunit
        sta FA
        tax
        lda DRV
        sta $033b               ; drive 1
        sta $033c               ; drive 2
        rts

; end of parsing (replaces JMP $DE23): Un / Dn become the new defaults
b4end   lda FA
        cmp #4
        bcc +
        sta UNIT
+       lda $033e
        and #$10                ; drive given?
        beq +
        lda $033b
        sta DRV
+       jmp $de23

; DS$ (replaces LDA #8:STA FA, only reached with FA = 0)
dsu     jsr dunit
        sta FA
        rts
}
!warn "disk ", SET, " ends ", *
