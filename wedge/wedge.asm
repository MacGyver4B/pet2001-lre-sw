; PET 2001 LRE - DOS wedge short commands in direct mode (both ROM sets)
;
; Syntax as in the CBM DOS wedge (petsd.net/wedge.php), plus "!":
;   @ or >         show the error channel of the default unit
;   @cmd  >cmd     send cmd to the command channel (quiet)
;   !              show the error channel
;   !cmd           send cmd, then show the error channel
;   @$[d:pattern]  directory (also >$ and !$); SPACE pauses, STOP ends
;   /name          load            (set 0: LOAD"name   set 1: DLOAD"name)
;   ^name          load and run    (set 0: DRUN name   set 1: DLOAD"name + RUN)
;   #n             default unit n (4..30), the same variable as DRIVE, ",u", Uu
;   #              show the default unit
; Only at the very start of a direct-mode line. % stays free (load absolute).
;
; Hook: the BASIC main loop calls INLIN through "wedge" (set 0 $C392,
; set 1 $B406). Lines starting with / or ^ are rewritten into the long form
; and executed by BASIC (DRUN = Basic Expand); the others are carried out
; here and leave an empty line, so BASIC just waits for the next input.
;
; acme -DSET=0 -o wedge0.bin -l wedge0.lbl wedge.asm   (all at $BA12, free Basic Expand space)
; acme -DSET=1 -o wedge1.bin -l wedge1.lbl wedge.asm   (part B $AD59-$AEB6, part A $DEC2-$DFFF, free
;                                                      space; rom/build_card.py copies the parts)

UNIT    = $03c0         ; default unit (disk/disk.asm), 0 = not set (= 8)
TMP     = $03c2         ; NBUF of disk.asm, free while a wedge command runs
TMODE   = $03c3         ; bit 7: print the error channel
RUNQ    = $03d4         ; set 1: "RUN" queued after DLOAD (check the status first)
BUF     = $0200
TXTPTR  = $77
CURLIN  = $36
FA      = $d4
STATUS  = $96
NDX     = $9e           ; keyboard buffer count
KEYD    = $026f         ; keyboard buffer
STKEY   = $9b           ; $EF = STOP pressed
BSOUT   = $ffd2
UPARR   = $5e           ; PETSCII up arrow

!if SET = 0 {
INLIN   = $c46f
LINPRT  = $dcd9         ; print A (high) X (low) as unsigned integer
GETBYT  = $d678         ; expression at TXTPTR -> X
FCERR   = $d672         ; ?ILLEGAL QUANTITY
TALK    = $f0b6
LISTEN  = $f0ba
SECOND  = $f128
TKSA    = $f164
CIOUT   = $f16f
UNTLK   = $f17f
UNLSN   = $f183
ACPTR   = $f18c
        *= $ba12
} else {
INLIN   = $b4e2
LINPRT  = $cf83
GETBYT  = $c8d4
FCERR   = $c8ce
TALK    = $f0d2
LISTEN  = $f0d5
SECOND  = $f143
TKSA    = $f193
CIOUT   = $f19e
UNTLK   = $f1ae
UNLSN   = $f1b9
ACPTR   = $f1c0
        *= $ad59
}

;======================================== part B (set 1: $AD59)
partb

; directory "$[d:pattern]" from BUF+1
dir     jsr setfa
        jsr LISTEN
        lda #$f0                ; open channel 0
        jsr SECOND
        jsr sendbuf
        jsr TALK
        lda #$60
        jsr TKSA
        jsr ACPTR               ; load address
        jsr ACPTR
dline   jsr ACPTR               ; link
        jsr ACPTR
        ldx STATUS
        bne dend
        jsr ACPTR               ; blocks
        pha
        jsr ACPTR
        tay
        pla
        tax
        tya
        jsr LINPRT
        lda #' '
        jsr BSOUT
-       jsr ACPTR
        cmp #0
        beq +
        jsr BSOUT
        ldx STATUS
        beq -
+       lda #13
        jsr BSOUT
        lda STKEY               ; STOP ends, SPACE pauses until the next key
        cmp #$ef
        beq dend
        lda NDX
        beq dline
        ldx #0
        stx NDX
        lda KEYD
        cmp #' '
        bne dline
-       lda STKEY
        cmp #$ef
        beq dend
        lda NDX
        beq -
        stx NDX
        bne dline
dend    jsr UNTLK
        jsr LISTEN              ; close channel 0
        lda #$e0
        jsr SECOND
        jmp UNLSN

; "#": show the default unit, "#n": set it (4..30, any BASIC expression)
hash    lda BUF+1
        bne +
        jsr setfa
        tax
        lda #0
        jsr LINPRT
        lda #13
        jsr BSOUT
        jmp empty
+       lda #$ff                ; direct mode for error messages
        sta CURLIN+1
        lda #<(BUF+1)
        sta TXTPTR
        lda #>(BUF+1)
        sta TXTPTR+1
        jsr GETBYT
        cpx #4
        bcc +
        cpx #31
        bcs +
        stx UNIT
        jmp empty
+       jmp FCERR

partbend
!if SET = 1 {
        !if * > $aeb7 { !error "wedge part B too long" }   ; $AD59-$AEB6 free ($AA/$FF)
        *= $dec2
}
;======================================== part A (set 1: $DEC2)
parta

wedge
!if SET = 1 {
        lda RUNQ                ; ^name: RUN waits in the keyboard buffer
        beq +
        lda #0
        sta RUNQ
        jsr chkst               ; load failed (status not 00): drop the RUN
        beq +
        lda #0
        sta NDX
+
}
        jsr INLIN
        lda BUF
        cmp #'@'
        beq at
        cmp #'>'
        beq at
        cmp #'!'
        beq bang
        cmp #'/'
        beq load
        cmp #UPARR
        beq lrun
        cmp #'#'
        bne back
        jmp hash
back    ldx #$ff                ; as INLIN returns
        ldy #$01
        rts
empty   lda #0
        sta BUF
        beq back

; ---- / and ^: rewrite into the long form ----
load    ldx #lpfx-pfx           ; offset of the prefix in the table
        !byte $2c               ; skip LDX
lrun    ldx #rpfx-pfx
        ldy #0                  ; length of the line
-       lda BUF,y
        beq +
        iny
        bne -
+       tya
        clc
        adc #PFXLEN-1
        cmp #80                 ; does not fit: leave the line as it is
        bcs back
        stx TMP
-       lda BUF,y               ; shift BUF+1.. right by PFXLEN-1
        sta BUF+PFXLEN-1,y
        dey
        bne -
-       lda pfx,x               ; the prefix replaces the first character
        sta BUF,y
        inx
        iny
        cpy #PFXLEN
        bcc -
!if SET = 1 {
        lda TMP
        cmp #rpfx-pfx
        bne back
        ldx #3                  ; ^: RUN + RETURN into the keyboard buffer
-       lda runkey,x
        sta KEYD,x
        dex
        bpl -
        lda #4
        sta NDX
        sta RUNQ
}
        jmp back

; ---- @ > ! ----
bang    sec
        !byte $24               ; skip CLC
at      clc
        php                     ; C = show the error channel afterwards
        lda BUF+1
        beq st0
        cmp #'$'
        beq dir0
        jsr setfa
        jsr LISTEN
        lda #$6f
        jsr SECOND
        jsr sendbuf
        plp
        bcc empty
        !byte $24               ; skip PLP
st0     plp
        jsr status
        jmp empty
dir0    plp
        jsr dir
        jmp empty

; send BUF+1.. to the listener, then UNLISTEN
sendbuf ldy #1
-       lda BUF,y
        beq +
        jsr CIOUT
        iny
        bne -
+       jmp UNLSN

; default unit -> FA (and A), clear STATUS (the kernal only ORs bits in)
setfa   lda #0
        sta STATUS
        lda UNIT
        bne +
        lda #8
+       sta FA
        rts

; read the error channel; status prints it, chkst only checks it.
; Returns Z = 1 if it starts with "00".
status  sec
        !byte $24               ; skip CLC
chkst   clc
        ror TMODE
        jsr setfa
chkfa   jsr TALK                ; (FA set, TMODE bit 7 clear: lchk)
        lda #$6f
        jsr TKSA
        ldy #0
        sty TMP
-       jsr ACPTR
        tax
        lda STATUS
        and #$82                ; timeout / not present
        bne stno
        txa
        bit TMODE
        bpl +
        jsr BSOUT
+       cpy #2
        bcs +
        cpx #'0'
        beq +
        inc TMP                 ; not "0"
+       iny
        cpx #13
        bne -
        beq stend
stno    inc TMP
        bit TMODE
        bpl stend
        lda #13
        jsr BSOUT
stend   jsr UNTLK
        lda TMP
        rts

!if SET = 0 {
; kernal 2 LOAD/VERIFY on IEEE ($F33D JSR $F466): after opening the file read
; the error channel; not "00" -> close it and ?FILE NOT FOUND ERROR like
; BASIC 4 (the kernal 2 load loop would wait for data forever)
lchk    jsr $f466               ; open, send the name
        lda #0
        sta STATUS
        sta TMODE
        jsr chkfa
        bne +
        sta STATUS              ; A = 0: no EOI left from the error channel
        rts
+       jsr $f6f0               ; close the file
        jmp $f56e               ; ?FILE NOT FOUND

PFXLEN  = 5
pfx
lpfx    !text "LOAD", $22
rpfx    !text "DRUN "
} else {
PFXLEN  = 6
pfx
lpfx    !text "DLOAD", $22
rpfx    !text "DLOAD", $22
runkey  !text "RUN", 13
}
partaend
!if SET = 0 {
        !if * > $bc00 { !error "wedge 0 overlaps disk0 at $BC00" }
} else {
        !if * > $e000 { !error "wedge 1 part A too long" }
}
!warn "wedge ", SET, ": B ", partb, "-", partbend, "  A ", parta, "-", partaend
