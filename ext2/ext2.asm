; 324993 (LRE) for BASIC 2 (set 0): new/changed parts, rest relocated by b2ext.py
!to "ext2.bin",plain
GFLAG  = $03bf          ; driver: 0 = text shown, 1 = graphics shown
EXTON  = $03be          ; 0 = graphics BASIC off, 1 = on (hooks in the BASIC 2 ROM test it)
CHRGET = $0070 : CHRGOT = $0076
CHKOPN = $cdf5 : CHKCLS = $cdf2 : GETBYT = $d678
XFERTK = $c700 : CVTTKN = $c495 : READY = $c389
EXPINI = $b000          ; Basic Expand init
CRUNCH = $a151          ; HRE tokenizer (BASIC table + $AF01)
LISTX  = $a20a          ; HRE LIST
PRINIT = $a2ca          ; HRE init (prints the start message)

*= $a000                ; SYS 40960: graphics BASIC on
        lda #1
        sta EXTON
        jmp PRINIT
; GFXBASIC    graphics BASIC off (SYS 40960 switches it on again)
gfxbasic
        lda #0
        sta EXTON
        rts
!if * > $a019 { !error "init too long" }

*= $a058
        !word font-1, gfxbasic-1, caps-1, BDRIVE-1  ; tokens $EF-$F2 (DRIVE: relocated from basic/, -DBDRIVE=)
getarg  jsr CHRGOT
        beq ++
        cmp #"("
        bne +
        jsr CHKOPN
        jsr GETBYT
        jmp CHKCLS
+       jmp GETBYT
++      rts
font    ldx #0
        jsr getarg
        txa
        and #$0f
        tax
        stx $03bd               ; editor: newly printed characters get this bank too
        lda GFLAG
        beq +
        lda #$01
        sta $9f80
+       txa
        ldy #0
-       sta $8800,y
        sta $8900,y
        sta $8a00,y
        sta $8b00,y
        iny
        bne -
        lda GFLAG
        ora #$02
        sta $8f80
        rts
caps    ldx #1
        jsr getarg
        lda $e84c
        and #$fd
        cpx #0
        bne +
        ora #$02
+       sta $e84c
        rts
!if * > $a0be { !error "overlaps $A0BE" }

*= $a0be                ; old CHRGET wedge / dispatcher / main loop of the BASIC 4 version: free here
; BASIC 2 EXECST JSR XFERTK and IF..THEN JMP XFERTK come here
xhook   php
        ldx EXTON
        beq xorig
        cmp #$9b                ; LIST: own LIST (knows the new keywords)
        beq xlist
        cmp #$db
        bcs xext
xorig   plp
        jmp XFERTK
xlist   plp
        jsr CHRGET
        jmp LISTX
xext    plp
        sbc #$db
        asl
        tay
        lda $a031,y
        pha
        lda $a030,y
        pha
        jmp CHRGET
; BASIC 2 main loop JSR CVTTKN (2x) come here
crhook  ldx EXTON
        beq +
        jmp CRUNCH
+       jmp CVTTKN
; tokenizer: BASIC 2 table done -> HRE table, tokens continue at $DB (as in BASIC 4)
crswitch
        lda #$5b
        sta $05
        lda #$af
        sta $20
        lda #$01
        sta $1f
        jmp $a19a
; power on (editor JMP after the start message): Basic Expand + graphics BASIC
coldhook
        jsr DINIT               ; default unit/drive reset, then Basic Expand init (disk/disk.asm)
        jsr $a000
        jmp READY
!if * > $a10a { !error "hooks overlap the attribute scroll code at $A10A" }
!warn "hooks end ", *
