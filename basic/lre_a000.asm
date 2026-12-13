;==============================================================================
; PET 2001 LRE - graphics BASIC at $A000-$AFFF (card ROM set 1, BASIC 4)
;
; Commodore HSG ("High Speed Graphik") BASIC, as in the HRE ROM 324993-02
; (C) 1984 Commodore Electronics Ltd., adapted for the PET 2001 LRE.
;
; Lineage
;   HSG ROM   Commodore Germany, graphics card with Thomson EF9365/66 GDP,
;             registers at $AF70-$AF7F, mode $AF00, image data $AF20.
;   HRE       324993-02: the same BASIC for the 8296 HRE board; the GDP
;             registers are a RAM copy at $03A0-$03B1 and a software driver
;             (324992-02, $8800) draws into the bitmap.
;   LRE       driver at $E900 (320x200, C64 layout at $8000), keyword table
;             moved to $AF01, new commands FONT, GFXBASIC, CAPS, cold start
;             hook. Lines changed against 324993-02 are marked "LRE".
;
; Names of the GDP routines and the register description follow the
; disassembly of the HSG ROM by Bodo Hinueber (Rabenauge):
;   https://gitlab.com/rabenauge/commodore-hsg
;
; Coordinates
;   IPLOT/IDPLOT/ICRCL/ARCUS radii: device pixels, X 0..319, Y 0..199,
;   origin bottom left; the driver clips everything outside.
;   PLOT/DPLOT: ((v+MAP offset)*SCALE+PSPACE offset)*DEV, LRE: DEVX = 320.0,
;   DEVY = 200.0 (HSG: 512.0 / 256 or 512), so without MAP/PSPACE the
;   screen is 0..1 x 0..1 and MAP covers the full 320x200.
;   FMT256 stays 0 on the LRE: round circles (HSG 256-line format halves Y).
;   HCOPY still assumes 512 pixels per line (not adapted).
;
; Build:  acme -l lre_a000.lbl -o lre-a000.bin lre_a000.asm
;         (bit identical to the former patch build, see make_card.sh)
; This file was generated once by gen.py/names.py and is now the source.
;==============================================================================

!to "lre-a000.bin", plain


; zero page
ENDCHR    = $04
DORES     = $09             ; crunch: quote/DATA flag
INDEX     = $1f
CURLIN    = $36
LOWTR     = $5c             ; FNDLIN result
FACMO     = $61             ; FAC mantissa, QINT result hi
FACLO     = $62             ; QINT result lo
CHRGET    = $70
CHRGOT    = $76
TXTPTR    = $77
STATUS    = $96
FNLEN     = $d1
LA        = $d2
SA        = $d3
FA        = $d4

; RAM
BUF       = $0200             ; input buffer
MAPX0     = $033a             ; -xmin (MAP)
MAPXW     = $033f             ; xmax-xmin
MAPY0     = $0344             ; -ymin
MAPYW     = $0349             ; ymax-ymin
PSX0      = $034e             ; PSPACE x offset
PSXW      = $0353             ; PSPACE x width
PSY0      = $0358             ; PSPACE y offset
PSYW      = $035d             ; PSPACE y height
SCALEX    = $0362             ; PSXW/MAPXW
SCALEY    = $0367             ; PSYW/MAPYW
DEVY      = $036c             ; device height (float, 200.0), X uses devx (320.0)
FMT256    = $0371             ; 1 = 256-line format (halves Y of circles/cursor)
MODECOPY  = $0372             ; copy of the mode register
TMP       = $0373             ; work area $0373-$0391
TMP4      = $0377
TMP5      = $0378
PX        = $0385             ; integer x for plot/dplot
PY        = $0387             ; integer y

; HRE register file (EF9365 registers of the HSG card, emulated by the driver)
GDP_CMD   = $03a0             ; HSG $AF70 command / status
GDP_CTRL1 = $03a1             ; HSG $AF71 0=move 1=erase 3=draw
GDP_CTRL2 = $03a2             ; HSG $AF72 line type, char orientation
GDP_CSIZE = $03a3             ; HSG $AF73 char size
GDP_DX    = $03a5             ; HSG $AF75 delta x
GDP_DY    = $03a7             ; HSG $AF77 delta y
GDP_XH    = $03a8             ; HSG $AF78 x hi
GDP_XL    = $03a9             ; HSG $AF79 x lo
GDP_YH    = $03aa             ; HSG $AF7A y hi
GDP_YL    = $03ab             ; HSG $AF7B y lo
GDP_MODE  = $03b0             ; HSG $AF00 mode register
GDP_DATA  = $03b1             ; HSG $AF20 image byte (read)
CURATTR   = $03bd             ; editor: current font bank
GFLAG     = $03bf             ; 0 = text shown, 1 = graphics shown
DUNIT     = $03c0             ; default unit (0 = not set), see disk/disk.asm
DDRV      = $03c1             ; default drive

; LRE hardware
ATTRRAM   = $8800             ; attribute RAM $8800-$8BE7
LRE_ON    = $8f80             ; text mode: bit0 graphics on, bit1 ATTREN
LRE_OFF   = $9f80             ; graphics mode: bit0 graphics off

; BASIC 4.0 (names after the C64 ROM convention)
STMDSP    = $b000             ; statement dispatch table
RESLST    = $b0b2             ; keyword table
READY     = $b3ff
MAIN      = $b406             ; main loop: get a line
MAIN1C    = $b425             ; MAIN1 after CRUNCH: insert numbered line
FNDLIN    = $b5a3
NEWSTT    = $b74a
GONEDIR   = $b77c             ; execute crunched direct line
LINGET    = $b8f6
LET       = $b930
CRDO      = $badf             ; print CR
OUTDO     = $bb46             ; print char
FRMNUM    = $bd84
CHKSTR    = $bd89
FRMEVL    = $bd98
CHKCLS    = $beef
CHKOPN    = $bef2
CHKCOM    = $bef5
SNERR     = $bf00
PTRGET    = $c12b
GIVAYF    = $c4bc
GETBYT    = $c8d4             ; -> X
FSUB      = $c986             ; FAC = mem - FAC
FADD      = $c99d             ; FAC = mem + FAC
FONE      = $caf2             ; float 1.0
FMULT     = $cb5e             ; FAC = mem * FAC
FDIV      = $cc45             ; FAC = mem / FAC
MOVFM     = $ccd8             ; FAC = mem
MOVMF     = $cd0d             ; mem(X/Y) = FAC
QINT      = $cdd1             ; FAC -> 32 bit integer
LINPRT    = $cf83             ; print number
NEGOP     = $d14b             ; FAC = -FAC
CHRGETROM = $d399             ; CHRGET image in ROM

VIA_PCR   = $e84c             ; bit1: character set

; LRE GDP driver at $E900
DRV_CMD   = $e900             ; A = command: store to GDP_CMD and execute
DRV_EXEC  = $e903             ; execute command in GDP_CMD
DRV_TEXT  = $e906             ; show text
DRV_GRAPH = $e909             ; show graphics
DRV_MODE  = $e90c             ; A = mode register
DRV_READ  = $e90f             ; command $0F: read image byte -> GDP_DATA, status
DRV_RTS   = $e912
DRV_RESET = $e915             ; mode 1, command 7: clear screen, reset registers
CLOSEK    = $f2e0             ; kernal CLOSE (BASIC 4)
OPENK     = $f563             ; kernal OPEN (BASIC 4)
CHKOUT    = $ffc9
CLRCHN    = $ffcc
CHROUT    = $ffd2
STOP      = $ffe1

*= $a000


;================================================================ graphics BASIC on/off, CHRGET wedge
gfxbasic_on
        ldx #$05           ; copy "JMP chrget_wedge" into CHRGET ($70)
la002
        lda chrget_patch,x
        sta CHRGET,x
        dex
        bpl la002
        jmp b_init         ; set defaults, init GDP, print start message
taxsled
        tax                ; (unused? kept from the HSG ROM)
        tax
        tax
        tax
        tax
        tax
        tax
        tax
        tax
        tax
        tax
        tax
        pla
        pla
        txa
        jmp main_ext
gfxbasic_off
        ldx #$05
la021
        lda CHRGETROM,x    ; restore the original CHRGET
        sta CHRGET,x
        dex
        bpl la021
        rts
chrget_patch
        jmp chrget_wedge
        !byte $00, $00, $00                                  ; a02d ...

; dispatch table for the tokens $DB.. (address-1)
dispatch
        !word b_init-1
        !word b_map-1
        !word b_pspace-1
        !word b_plot-1
        !word b_dplot-1
        !word b_chplot-1
        !word b_chrori-1
        !word b_chrsiz-1
        !word b_lintyp-1
        !word cscr-1
        !word b_display-1
        !word b_idplot-1
        !word b_iplot-1
        !word cursor-1
        !word b_mode-1
        !word b_hcopy-1
        !word b_tstp-1
        !word b_tstb-1
        !word b_icrcl-1
        !word b_arcus-1
        !word b_font-1
        !word b_gfxbasic-1
        !word b_caps-1
        !word b_drive-1    ; LRE: token $F2

;================================================================ LRE additions (were the keyword table)
; optional byte argument: none / n / (n) -> X (X unchanged without argument)
getarg
        jsr+2 CHRGOT       ; LRE
        beq la073          ; LRE
        cmp #$28           ; LRE
        bne la070          ; LRE
        jsr CHKOPN         ; LRE
        jsr GETBYT         ; LRE
        jmp CHKCLS         ; LRE
la070
        jmp GETBYT         ; LRE
la073
        rts                ; LRE
; FONT        attribute RAM := 0, ATTREN on
; FONT n      attribute RAM := n (0..15), ATTREN on   (also FONT(n))
b_font
        ldx #$00           ; LRE
        jsr getarg         ; LRE
        txa                ; LRE
        and #$0f           ; LRE
        tax                ; LRE
        stx CURATTR        ; LRE
        lda GFLAG          ; LRE
        beq la08a          ; LRE
        lda #$01           ; LRE
        sta LRE_OFF        ; LRE
la08a
        txa                ; LRE
        ldy #$00           ; LRE
la08d
        sta ATTRRAM,y      ; LRE
        sta ATTRRAM+$100,y ; LRE
        sta ATTRRAM+$200,y ; LRE
        sta ATTRRAM+$300,y ; LRE
        iny                ; LRE
        bne la08d          ; LRE
        lda GFLAG          ; LRE
        ora #$02           ; LRE
        sta LRE_ON         ; LRE
        rts                ; LRE
; CAPS        upper case + graphics  (POKE 59468,12)
; CAPS 0      upper/lower case       (POKE 59468,14);  CAPS n<>0 = CAPS
; (the 2001 BASIC 4 editor ignores CHR$(14)/CHR$(142), so VIA PCR bit 1 directly)
b_caps
        ldx #$01           ; LRE
        jsr getarg         ; LRE
        lda VIA_PCR        ; LRE
        and #$fd           ; LRE
        cpx #$00           ; LRE
        bne la0b5          ; LRE
        ora #$02           ; LRE
la0b5
        sta VIA_PCR        ; LRE
        rts                ; LRE
; GFXBASIC    switch the graphics BASIC off (SYS 40960 switches it on again)
b_gfxbasic
        jmp gfxbasic_off   ; LRE
!if * != $a0be { !error "LRE additions must end at $A0BE" }

; CHRGET wedge: redirects the BASIC main loop and the statement fetch
chrget_wedge
        inc TXTPTR
        bne la0c4
        inc TXTPTR+1
la0c4
        stx $73
        tsx
        lda $0102,x
        cmp #$b4
        bne la0d5
        lda #$bc
        sta $0101,x
        bne la0ea
la0d5
        cmp #$bf           ; called from $BFxx
        bne la0ea
        lda $0101,x
        cmp #$23           ; with return address lo $23 (statement fetch)?
        bne la0ea
        lda #>gone_ret-1   ; -> return to gone_ret instead
        sta $0104,x
        lda #<gone_ret-1
        sta $0103,x
la0ea
        ldx $73
        jmp+2 CHRGOT       ; continue with the normal CHRGOT
gone_ret
        jsr gone           ; execute statement with extended tokens
        jmp NEWSTT         ; next statement
gone
        beq la135
        sbc #$80           ; < $80: LET
        bcc gone_let
        cmp #$23           ; $80-$A2: BASIC statement
        bcc gone_ext
        cmp #$4b           ; $A3-$CA: function/operator -> SNERR
        bcc gone_snerr     ; $CB-$DA (BASIC 4 disk commands) -> $23-$32
        sbc #$28
        cmp #$33           ; $DB..: graphics BASIC
        bcs gone_hsg
gone_ext
        cmp #$1b           ; LIST ($9B)?
        bne gone_b4
        jsr+2 CHRGET
        jmp list
gone_b4
        asl
        tay
        lda STMDSP+1,y
        pha
        lda STMDSP,y
        pha
        jmp+2 CHRGET
gone_hsg
        sbc #$33           ; graphics token -> index
        asl
        tay
        lda dispatch+1,y
        pha
        lda dispatch,y
        pha
        jmp+2 CHRGET
gone_let
        jmp LET
gone_snerr
        jmp SNERR
la135
        rts

;================================================================ tokenizer, LIST
main_ext
        tax                ; main loop continuation (line in BUF)
        bne la13c
        jmp MAIN
la13c
        ldx #$ff
        stx CURLIN+1
        bcc la148
        jsr crunch
        jmp GONEDIR
la148
        jsr LINGET         ; numbered line: line number
        jsr crunch         ; tokenize
        jmp MAIN1C
crunch
        ldx TXTPTR         ; tokenizer for BASIC 4 + graphics keywords
        ldy #$04
        sty DORES
la157
        lda BUF,x
        bpl la163
        cmp #$ff
        beq la1aa
        inx
        bne la157
la163
        cmp #$20
        beq la1aa
        sta ENDCHR
        cmp #$22
        beq la1cf
        bit DORES
        bvs la1aa
        cmp #$3f
        bne la179
        lda #$99
        bne la1aa
la179
        cmp #$30
        bcc la181
        cmp #$3c
        bcc la1aa
la181
        sty $6e
        ldy #$00
        sty ENDCHR+1
        stx TXTPTR
        lda #>RESLST       ; search the BASIC 4 keyword table first
        sta INDEX+1
        lda #<RESLST
        sta INDEX
        bne la19a
la193
        inx
        inc INDEX
        bne la19a
        inc INDEX+1
la19a
        lda BUF,x
        sec
        sbc (INDEX),y
        beq la193
        cmp #$80
        bne la1d6
        ora ENDCHR+1
la1a8
        ldy $6e
la1aa
        inx
        iny
        sta $01fb,y
        lda $01fb,y
        beq la1ff
        sec
        sbc #$3a
        beq la1bd
        cmp #$49
        bne la1bf
la1bd
        sta DORES
la1bf
        sec
        sbc #$55
        bne la157
        sta ENDCHR
la1c6
        lda BUF,x
        beq la1aa
        cmp ENDCHR
        beq la1aa
la1cf
        iny
        sta $01fb,y
        inx
        bne la1c6
la1d6
        ldx TXTPTR
        inc ENDCHR+1
la1da
        lda (INDEX),y
        php
        inc INDEX
        bne la1e3
        inc INDEX+1
la1e3
        plp
        bpl la1da
        lda (INDEX),y
        cmp #$01
        beq la1fa
        cmp #$00           ; $00: end of the BASIC 4 table
        bne la19a
        lda #>keywords     ; LRE: continue with the graphics keywords (LRE: moved to $AF01)
        sta INDEX+1
        lda #<keywords     ; LRE
        sta INDEX
        bne la19a
la1fa
        lda BUF,x
        bpl la1a8
la1ff
        sta $01fd,y
        dec TXTPTR+1
        lda #$ff
        sta TXTPTR
        rts
la209
        rts
list
        bcc la212          ; LIST with graphics tokens (same as BASIC 4 LIST otherwise)
        beq la212
        cmp #$ab
        bne la209
la212
        jsr LINGET
        jsr FNDLIN
        jsr+2 CHRGOT
        beq la229
        cmp #$ab
        bne la285
        jsr+2 CHRGET
        jsr LINGET
        bne la285
la229
        pla
        pla
        lda $11
        ora $12
        bne la237
        lda #$ff
        sta $11
        sta $12
la237
        ldy #$01
        sty DORES
        lda (LOWTR),y
        beq la282
        jsr STOP
        jsr CRDO
        iny
        lda (LOWTR),y
        tax
        iny
        lda (LOWTR),y
        cmp $12
        bne la254
        cpx $11
        beq la256
la254
        bcs la282
la256
        sty $46
        jsr LINPRT
        lda #$20
la25d
        ldy $46
        and #$7f
la261
        jsr OUTDO
        cmp #$22
        bne la26e
        lda DORES
        eor #$ff
        sta DORES
la26e
        iny
        beq la282
        lda (LOWTR),y
        bne la286
        tay
        lda (LOWTR),y
        tax
        iny
        lda (LOWTR),y
        stx LOWTR
        sta LOWTR+1
        bne la237
la282
        jmp READY
la285
        rts
la286
        bpl la261
        cmp #$ff
        beq la261
        bit DORES
        bmi la261
        sty $46
        cmp #$db
        bcs la2bd
        ldy #$b0
        sty INDEX+1
        ldy #$b2
        sty INDEX
la29e
        ldy #$00
        tax
        asl
        beq la2b4
la2a4
        dex
        bpl la2b3
la2a7
        inc INDEX
        bne la2ad
        inc INDEX+1
la2ad
        lda (INDEX),y
        bpl la2a7
        bmi la2a4
la2b3
        iny
la2b4
        lda (INDEX),y
        bmi la25d
        jsr OUTDO
        bne la2b3
la2bd
        ldy #>keywords     ; LRE: graphics token: own table (LRE: $AF01)
        sty INDEX+1
        ldy #<keywords     ; LRE
        sty INDEX
        sec
        sbc #$5b
        bne la29e

;================================================================ BASIC commands
b_init
        ldy #$56           ; clear $033A-$0390
        lda #$00
la2ce
        sta MAPX0,y
        dey
        bpl la2ce
        ldy #>MAPXW
        lda #<MAPXW
        jsr set_one
        ldy #>MAPYW
        lda #<MAPYW
        jsr set_one
        ldy #>PSXW
        lda #<PSXW
        jsr set_one
        ldy #>PSYW
        lda #<PSYW
        jsr set_one
        ldy #>SCALEX
        lda #<SCALEX
        jsr set_one
        ldy #>SCALEY
        lda #<SCALEY
        jsr set_one
        ldy #$04           ; DEVY := 400.0
la300
        lda devy2,y        ; LRE: 400.0 (halved below) instead of DEVX
        sta DEVY,y
        dey
        bpl la300
        jsr init           ; LRE: GDP init
        ldx #$00           ; print "CBM GRAPHIC REV.2 ON - FORMAT 320 * "
        jsr print_msg
        inx
        inc GDP_YH         ; Y hi := 1: is Y >= 256 outside the format?
        jsr DRV_READ       ; LRE: command $0F: read (status bit 3 = outside)
        lda GDP_CMD
        and #$08
        beq la32a          ; no: 512 lines (HSG format A)
        nop                ; LRE: was INC FMT256 (would halve Y radii: ellipses)
        nop
        nop
        dec DEVY           ; 256-line format (always on the LRE): DEVY / 2 = 200.0
        inx                ; message "200" instead of "320"
        inx
        inx
        inx
        inx
la32a
        dec GDP_YH
        beq print_msg
la32f
        jsr CHROUT
        inx
print_msg
        lda msg_on,x
        bne la32f
        rts
set_one
        sta INDEX          ; (A/Y) := 1.0
        sty INDEX+1
        ldy #$04
la33f
        lda FONE,y
        sta (INDEX),y
        dey
        bpl la33f
        rts
b_map
        jsr CHKOPN         ; MAP(xmin,xmax,ymin,ymax)
        jsr FRMNUM
        jsr NEGOP
        ldx #<MAPX0
        ldy #>MAPX0
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        lda #<MAPX0
        ldy #>MAPX0
        jsr FADD
        ldx #<MAPXW
        ldy #>MAPXW
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        jsr NEGOP
        ldx #<MAPY0
        ldy #>MAPY0
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        ldy #>MAPY0
        lda #<MAPY0
        jsr FADD
        ldx #<MAPYW
        ldy #>MAPYW
        jmp map_scale
b_pspace
        jsr CHKOPN         ; PSPACE(x0,x1,y0,y1)
        jsr FRMNUM
        ldx #<PSX0
        ldy #>PSX0
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        lda #<PSX0
        ldy #>PSX0
        jsr FSUB
        jsr NEGOP
        ldx #<PSXW
        ldy #>PSXW
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        ldx #<PSY0
        ldy #>PSY0
        jsr MOVMF
        jsr CHKCOM
        jsr FRMNUM
        lda #<PSY0
        ldy #>PSY0
        jsr FSUB
        jsr NEGOP
        ldx #<PSYW
        ldy #>PSYW
map_scale
        jsr MOVMF          ; SCALEX = PSXW/MAPXW, SCALEY = PSYW/MAPYW
        jsr CHKCLS
        lda #<MAPXW
        ldy #>MAPXW
        jsr MOVFM
        lda #<PSXW
        ldy #>PSXW
        jsr FDIV
        ldx #<SCALEX
        ldy #>SCALEX
        jsr MOVMF
        lda #<MAPYW
        ldy #>MAPYW
        jsr MOVFM
        lda #<PSYW
        ldy #>PSYW
        jsr FDIV
        ldx #<SCALEY
        ldy #>SCALEY
        jmp MOVMF
b_plot
        jsr CHKOPN         ; PLOT(x,y,ipen): device x = ((x+MAPX0)*SCALEX+PSX0)*DEVX
        jsr FRMNUM
        lda #<MAPX0
        ldy #>MAPX0
        jsr FADD
        lda #<SCALEX
        ldy #>SCALEX
        jsr FMULT
        lda #<PSX0
        ldy #>PSX0
        jsr FADD
        lda #<devx
        ldy #>devx
        jsr FMULT
        jsr QINT
        lda FACMO
        sta PX
        lda FACLO
        sta PX+1
        jsr CHKCOM
        jsr FRMNUM         ; device y = ((y+MAPY0)*SCALEY+PSY0)*DEVY
        lda #<MAPY0
        ldy #>MAPY0
        jsr FADD
        lda #<SCALEY
        ldy #>SCALEY
        jsr FMULT
        lda #<PSY0
        ldy #>PSY0
        jsr FADD
        jsr arg_y_ipen
        jmp plot
arg_y_ipen
        lda #<DEVY         ; * DEVY, QINT -> PY
        ldy #>DEVY
        jsr FMULT
        jsr QINT
        lda FACMO
        sta PY
        lda FACLO
        sta PY+1
        jsr CHKCOM
arg_ipen
        jsr GETBYT         ; ,ipen) -> X, A/Y = PX
        txa
        pha
        jsr CHKCLS
        ldy #$03
        pla
        tax
        lda #$85
        rts
b_dplot
        jsr CHKOPN         ; DPLOT(dx,dy,ipen): relative, scaled with SCALE*DEV
        jsr FRMNUM
        lda #<SCALEX
        ldy #>SCALEX
        jsr FMULT
        lda #<devx
        ldy #>devx
        jsr FMULT
        jsr QINT
        lda FACMO
        sta PX
        lda FACLO
        sta PX+1
        jsr CHKCOM
        jsr FRMNUM
        lda #<SCALEY
        ldy #>SCALEY
        jsr FMULT
        jsr arg_y_ipen
        jmp dplot
b_chplot
        jsr CHKOPN         ; CHPLOT(a$,ipen)
        jsr FRMEVL
        jsr CHKSTR
        ldy #$02
la4ba
        lda (FACMO),y
        pha
        dey
        bpl la4ba
        jsr CHKCOM
        jsr GETBYT
        pla
        tay
        pla
        sta INDEX
        pla
        sta INDEX+1
        jsr strplot
        jmp CHKCLS
b_lintyp
        jsr CHKOPN         ; LINTYP(n)
        jsr GETBYT
        txa
        jsr linetype
        jmp CHKCLS
b_chrori
        jsr CHKOPN         ; CHRORI(n)
        jsr GETBYT
        txa
        jsr chrori
        jmp CHKCLS
b_chrsiz
        jsr CHKOPN         ; CHRSIZ(w,h)
        jsr GETBYT
        txa
        asl
        asl
        asl
        asl
        sta TMP4
        jsr CHKCOM
        jsr GETBYT
        txa
        and #$0f
        ora TMP4
        jsr chrsize
        jmp CHKCLS
b_display
        jsr CHKOPN         ; DISPLAY(n)
        jsr GETBYT
        txa
        jsr display
        jmp CHKCLS
b_mode
        jsr CHKOPN         ; MODE(n)
        jsr GETBYT
        jsr mode
        jmp CHKCLS
arg_ixy
        jsr CHKOPN         ; (x,y, integer pixels -> PX, PY
        jsr FRMNUM
        jsr QINT
        lda FACMO
        sta PX
        lda FACLO
        sta PX+1
        jsr CHKCOM
        jsr FRMNUM
        jsr QINT
        lda FACMO
        sta PY
        lda FACLO
        sta PY+1
        jmp CHKCOM
b_icrcl
        jsr CHKOPN         ; ICRCL(r,ipen)
        jsr FRMNUM
        jsr QINT
        lda FACLO
        pha
        lda FACMO
        pha
        jsr CHKCOM
        jsr GETBYT
        pla
        tay
        pla
        jsr circle
        jmp CHKCLS
b_idplot
        jsr arg_ixy        ; IDPLOT(dx,dy,ipen): relative, pixels
        jsr arg_ipen
        jmp dplot
b_iplot
        jsr arg_ixy        ; IPLOT(x,y,ipen): pixels
        jsr arg_ipen
        jmp plot
read_pixel
        nop                ; read the image byte at the current position
        nop
        nop
        lda MODECOPY
        and #$fe
        sta GDP_MODE
        lda #$0f
        jsr DRV_CMD        ; LRE
        nop
        nop
        nop
        lda MODECOPY
        sta GDP_MODE
        lda GDP_DATA
        rts
b_tstp
        jsr read_pixel     ; TSTP(v): v = -1 if the pixel is set, else 0
        lda GDP_XL
        and #$07
        tax
        lda #$00
        sec
la5a9
        rol
        dex
        bpl la5a9
        and GDP_DATA
        bne la5b7
        lda #$ff
        tay
        bne la5bb
la5b7
        ldy #$00
tst_ret
        lda #$00
la5bb
        jsr GIVAYF
        jsr CHKOPN
        jsr PTRGET
        tax
        jsr MOVMF
        jmp CHKCLS
b_tstb
        jsr read_pixel     ; TSTB(v): v = image byte
        eor #$ff
        tay
        jmp tst_ret
b_arcus
        jsr CHKOPN         ; ARCUS(rx,ry,a0,a1,ipen): angles in rad
        jsr FRMNUM
        lda #<SCALEX
        ldy #>SCALEX
        jsr FMULT
        lda #<devx
        ldy #>devx
        jsr FMULT
        jsr QINT
        lda FACMO
        sta PY+1
        lda FACLO
        sta $0389
        jsr CHKCOM
        jsr FRMNUM
        lda #<SCALEY
        ldy #>SCALEY
        jsr FMULT
        lda #<DEVY
        ldy #>DEVY
        jsr FMULT
        jsr QINT
        lda FACMO
        sta $038a
        lda FACLO
        sta $038b
        jsr CHKCOM
        jsr FRMNUM
        lda #<f512pi
        ldy #>f512pi
        jsr FMULT
        jsr QINT
        lda FACMO
        sta $038c
        lda FACLO
        sta $038d
        jsr CHKCOM
        jsr FRMNUM
        lda #<f512pi
        ldy #>f512pi
        jsr FMULT
        jsr QINT
        lda FACMO
        sta $038e
        lda FACLO
        sta $038f
        jsr CHKCOM
        jsr GETBYT
        jsr arcus
        jmp CHKCLS

;================================================================ HCOPY
b_hcopy
        lda #$7c           ; HCOPY: hardcopy to printer 4 (not adapted to 320x200)
        sta LA
        lda #$04
        sta FA
        lda #$00
        sta STATUS
        sta FNLEN
        lda #$11
        sta SA
        jsr OPENK
        lda #$7d
        sta LA
        lda #$12
        sta SA
        jsr OPENK
        lda #$7e
        sta LA
        lda #$06
        sta SA
        jsr OPENK
        lda #$7f
        sta LA
        lda #$00
        sta SA
        jsr OPENK
        ldx #$7e
        jsr CHKOUT
        lda #$08
        jsr CHROUT
        lda STATUS
        beq la6a0
        jsr CLRCHN
        jmp la79b
la6a0
        lda MODECOPY
        and #$fe
        sta GDP_MODE
        jsr hc_cr
        lda #$03
        jsr hc_ctrl
        lda FMT256
        eor #$01
        sta TMP
        lda #$ff
        sta TMP+1
la6bd
        ldx #$7c
        jsr CHKOUT
        jsr hc_ff2
        nop
        nop
        nop
        lda #$00
        sta GDP_XL
        sta GDP_XH
la6d0
        lda TMP+1
        sta GDP_YL
        lda TMP
        sta GDP_YH
        ldy #$07
        lda FMT256
        beq la6e5
        ldy #$03
la6e5
        lda #$0f
        sta GDP_CMD
        jsr DRV_EXEC       ; LRE
        lda GDP_DATA
        eor #$ff
        sta $0391
        ldx #$07
la6f7
        asl $0391
        php
        rol $0389,x
        plp
        lda FMT256
        beq la707
        rol $0389,x
la707
        dex
        bpl la6f7
        dec GDP_YL
        dey
        bpl la6e5
        ldx #$00
la712
        lda $0389,x
        jsr CHROUT
        inx
        cpx #$08
        bne la712
        lda GDP_XL
        clc
        adc #$08
        sta GDP_XL
        bcc la6d0
        inc GDP_XH
        lda GDP_XH
        cmp #$02
        bcc la6d0
        jsr hc_ff2
        jsr CLRCHN
        ldx #$7d
        jsr CHKOUT
        jsr hc_cr
        lda #$04
        sta $0391
        lda FMT256
        bne la74d
        asl $0391
la74d
        sec
        lda TMP+1
        sbc $0391
        sta TMP+1
        lda TMP
        sbc #$00
        sta TMP
        bcc la764
        jmp la6bd
la764
        lda #$c0
        jsr hc_ctrl
        ldx #$7e
        jsr CHKOUT
        lda MODECOPY
        sta GDP_MODE
        lda #$0c
        jsr CHROUT
        jsr hc_cr
        ldx #$7f
        jsr CHKOUT
        ldx #$00
la783
        lda hc_title,x
        beq la78e
        jsr CHROUT
        inx
        bne la783
la78e
        ldx #$1a
        lda #$0d
la792
        jsr CHROUT
        dex
        bne la792
        jsr CLRCHN
la79b
        lda #$7c
        sta LA
        jsr CLOSEK
        lda #$7d
        sta LA
        jsr CLOSEK
        lda #$7e
        sta LA
        jsr CLOSEK
        lda #$7f
        sta LA
        jmp CLOSEK
hc_cr
        lda #$0d
        jsr CHROUT
        jmp CLRCHN
hc_ctrl
        pha
        ldx #$7c
        jsr CHKOUT
        pla
        jsr hc_bytes
        jsr CLRCHN
        ldx #$7d
        jsr CHKOUT
        jmp hc_cr
hc_bytes
        ldx #$00
        jsr la7de
        jsr la7de
        ldx #$fc
la7de
        jsr CHROUT
        inx
        bne la7de
        rts
hc_ff2
        lda #$ff
        jsr CHROUT
        jmp CHROUT

;================================================================ tables
hc_title
        !byte $0d, $01
        !text "     COMMODORE HIGH RESOLUTION GRAPHIC"
        !byte $00
sintab
        !byte $00, $02, $03, $05, $06, $08, $09, $0b         ; a816 ........
        !byte $0d, $0e, $10, $11, $13, $14, $16, $17         ; a81e ........
        !byte $19, $1b, $1c, $1e, $1f, $21, $22, $24         ; a826 .....!.$
        !byte $25, $27, $29, $2a, $2c, $2d, $2f, $30         ; a82e %')*,-/0
        !byte $32, $33, $35, $36, $38, $39, $3b, $3c         ; a836 235689;<
        !byte $3e, $3f, $41, $43, $44, $46, $47, $49         ; a83e >?ACDFGI
        !byte $4a, $4c, $4d, $4f, $50, $51, $53, $54         ; a846 JLMOPQST
        !byte $56, $57, $59, $5a, $5c, $5d, $5f, $60         ; a84e VWYZ\]_`
        !byte $62, $63, $64, $66, $67, $69, $6a, $6c         ; a856 bcdfgijl
        !byte $6d, $6e, $70, $71, $73, $74, $75, $77         ; a85e mnpqstuw
        !byte $78, $7a, $7b, $7c, $7e, $7f, $80, $82         ; a866 xz{|~...
        !byte $83, $84, $86, $87, $88, $8a, $8b, $8c         ; a86e ........
        !byte $8e, $8f, $90, $92, $93, $94, $95, $97         ; a876 ........
        !byte $98, $99, $9a, $9c, $9d, $9e, $9f, $a1         ; a87e ........
        !byte $a2, $a3, $a4, $a5, $a7, $a8, $a9, $aa         ; a886 ........
        !byte $ab, $ac, $ae, $af, $b0, $b1, $b2, $b3         ; a88e ........
        !byte $b4, $b5, $b7, $b8, $b9, $ba, $bb, $bc         ; a896 ........
        !byte $bd, $be, $bf, $c0, $c1, $c2, $c3, $c4         ; a89e ........
        !byte $c5, $c6, $c7, $c8, $c9, $ca, $cb, $cc         ; a8a6 ........
        !byte $cd, $ce, $cf, $d0, $d0, $d1, $d2, $d3         ; a8ae ........
        !byte $d4, $d5, $d6, $d7, $d7, $d8, $d9, $da         ; a8b6 ........
        !byte $db, $dc, $dc, $dd, $de, $df, $df, $e0         ; a8be ........
        !byte $e1, $e2, $e2, $e3, $e4, $e4, $e5, $e6         ; a8c6 ........
        !byte $e7, $e7, $e8, $e8, $e9, $ea, $ea, $eb         ; a8ce ........
        !byte $ec, $ec, $ed, $ed, $ee, $ee, $ef, $f0         ; a8d6 ........
        !byte $f0, $f1, $f1, $f2, $f2, $f3, $f3, $f4         ; a8de ........
        !byte $f4, $f4, $f5, $f5, $f6, $f6, $f7, $f7         ; a8e6 ........
        !byte $f7, $f8, $f8, $f8, $f9, $f9, $f9, $fa         ; a8ee ........
        !byte $fa, $fa, $fb, $fb, $fb, $fc, $fc, $fc         ; a8f6 ........
        !byte $fc, $fc, $fd, $fd, $fd, $fd, $fd, $fe         ; a8fe ........
        !byte $fe, $fe, $fe, $fe, $fe, $fe, $ff, $ff         ; a906 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; a90e ........
f512pi
        !byte $88, $22, $f9, $38, $65   ; 162.97 = 512/pi (ARCUS: angle in rad -> sintab index)

;================================================================ GDP routines (HSG names), called via jmp_hsg
wait
        rts                ; HSG: wait for GDP ready (HRE: not needed)
        !byte $ea, $ea, $ea, $ea, $ea, $ea, $ea, $ea         ; a91c ........
        !byte $60                                            ; a924 `
init
        lda #$00           ; clear CTRL1, mode 1, clear screen
        sta GDP_CTRL1
        lda #$01
        sta MODECOPY
        jmp DRV_RESET      ; LRE
        !byte $ea, $ea, $ea, $ea, $ea                        ; a932 .....
chrsize
        nop                ; A: bits 0-3 width, 4-7 height
        nop
        nop
        sta GDP_CSIZE
        rts
chrori
        asl                ; A: char orientation
        asl
        sta TMP4
        lda GDP_CTRL2
        and #$03
        jmp set_ctrl2
linetype
        and #$03           ; A: line type 0-3
        sta TMP4
        lda #$0c
        and GDP_CTRL2
set_ctrl2
        ora TMP4
        nop
        nop
        nop
        sta GDP_CTRL2
        rts
cscr
        lda #$04           ; CSCR: command 4 = clear screen
command
        jmp DRV_CMD        ; LRE: A = GDP command
        !byte $8d, $a0, $03, $60                             ; a964 ...`
set_ipen
        pha                ; X = IPEN (0 move, 1 draw, 2 erase, 3 invert) -> CTRL1, Z = move
        txa
        beq set_ctrl1
        cmp #$03
        beq ipen_invert
        cmp #$01
        beq la978
        lda #$01
        bne set_ctrl1
la978
        lda #$03
set_ctrl1
        pha
        lda MODECOPY
        and #$fb
        sta MODECOPY
        pla
set_ctrl1b
        nop
        nop
        nop
        sta GDP_CTRL1
        lda MODECOPY
        sta GDP_MODE
        pla
        cpx #$00
        rts
ipen_invert
        lda MODECOPY
        ora #$04
        sta MODECOPY
        lda #$03
        bne set_ctrl1b
display
        txa                ; X bit 0: display on/off
        asl
        asl
        asl
        and #$08
        sta TMP4
        lda MODECOPY
        and #$f7
set_mode
        ora TMP4
        sta MODECOPY
        jmp DRV_MODE       ; LRE
        !byte $8d, $b0, $03, $60                             ; a9b7 ...`
mode
        txa                ; X: bit0 -> mode bit1, bit1 -> mode bit4
        pha
        and #$01
        asl
        sta TMP4
        pla
        and #$02
        asl
        asl
        asl
        ora TMP4
        sta TMP4
        lda MODECOPY
        and #$ed
        jmp set_mode
chrplot
        jsr set_ipen       ; A = char, X = IPEN
chrplot1
        cmp #$20
        bcs la9eb
        cmp #$0d
        beq chr_cr
        cmp #$0a
        beq laa01
        cmp #$0b
        beq laa01
        rts
la9eb
        cmp #$29           ; PETSCII -> ASCII for the GDP
        bcc laa01
        cmp #$5b
        bcs la9f7
        ora #$20
        bne laa01
la9f7
        cmp #$c1
        bcc laa01
        cmp #$db
        bcs laa01
        and #$7f
laa01
        jmp command
chr_cr
        jsr command        ; CR: next text line (y - 8*height)
        lda GDP_CSIZE
        and #$0f
        asl
        asl
        asl
        sta TMP4
        nop
        nop
        nop
        sec
        lda GDP_YL
        sbc TMP4
        sta GDP_YL
        lda GDP_YH
        sbc #$00
        sta GDP_YH
        rts
strplot
        jsr set_ipen       ; (INDEX) = string, Y = length, X = IPEN
        tya
        beq laa3a
        tax
        ldy #$00
laa31
        lda (INDEX),y
        jsr chrplot1
        iny
        dex
        bne laa31
laa3a
        rts
plot
        sta INDEX          ; A/Y -> 4 bytes x hi,lo, y hi,lo, X = IPEN
        sty INDEX+1
        jsr set_ipen
        beq laa47
        jsr move_to
laa47
        ldy #$03
laa49
        lda (INDEX),y
        sta GDP_XH,y
        dey
        bpl laa49
        rts
dplot
        sta INDEX          ; A/Y -> 4 bytes dx, dy (two complement), X = IPEN
        sty INDEX+1
        jsr set_ipen
        lda #$00
        sta TMP4
        ldy #$03
        jsr get_delta
        jsr get_delta
        jmp vector_rel
move_to
        jsr copy_coord     ; draw from the current position to (INDEX)
vector
        lda #$00
        sta TMP4
        ldy #$03
        jsr sub_coord
        jsr sub_coord
        ldy #$03
laa7b
        lda TMP,y
        bne vector_rel
        dey
        bpl laa7b
        rts
vector_rel
        lda TMP4           ; split long vectors into GDP steps <= 255
        asl
        ora #$11
        sta TMP4
        ldy #$03
        jsr abs_delta
        jsr abs_delta
        lda #$01
        sta TMP5
laa9a
        lda $0375
        bne laabf
        lda TMP
        bne laabf
        lda $0376
        sta GDP_DY
        lda TMP+1
        sta GDP_DX
laab0
        lda TMP4
        sta GDP_CMD
        jsr DRV_EXEC       ; LRE
        dec TMP5
        bne laab0
        rts
laabf
        lsr $0375
        ror $0376
        lsr TMP
        ror TMP+1
        asl TMP5
        bne laa9a
get_delta
        lda (INDEX),y
        jsr lab01
        lda (INDEX),y
        jsr lab01
laada
        asl
        rol TMP4
        rts
sub_coord
        sec
        jsr laae9
        jsr laae9
        jmp laada
laae9
        lda TMP,y
        sbc GDP_XH,y
        jmp lab01
copy_coord
        ldy #$03
        jsr laaf7
laaf7
        lda (INDEX),y
        sta TMP,y
        dey
        lda (INDEX),y
        and #$0f
lab01
        sta TMP,y
        dey
        rts
abs_delta
        dey
        lda TMP,y
        bpl lab19
        iny
negate16
        sec
        jsr lab11
lab11
        lda #$00
        sbc TMP,y
        sta TMP,y
lab19
        dey
        rts
circle
        sty PY+1           ; A/Y = radius, X = IPEN
        sty $038a
        sta $0389
        sta $038b
        lda #$00
        sta $038c
        sta $038d
        lda #$ff
        sta $038f
        lda #$03
        sta $038e
        lda FMT256         ; 256-line format: Y radius / 2 (LRE: circles become ellipses)
        beq arcus
        lsr $038a
        ror $038b
arcus
        jsr set_ipen       ; X = IPEN, $0388.. radii and angles
        bne lab4a
        rts
lab4a
        ldy #$03
lab4c
        lda GDP_XH,y
        sta $037b,y
        dey
        bpl lab4c
        lda #$01
        sta PY
        lda PY+1
        bne lab78
        lda $038a
        bne lab78
        lda #$80
lab66
        bit $0389
        bne lab78
        bit $038b
        bne lab78
        asl PY
        lsr
        cmp #$02
        bne lab66
lab78
        jsr arc_point
        nop
        nop
        nop
        ldy #$03
lab80
        lda TMP,y
        sta GDP_XH,y
        dey
        bpl lab80
lab89
        jsr arc_point
        lda TMP
        and #$0f
        sta TMP
        lda $0375
        and #$0f
        sta $0375
        jsr vector
        lda $038c
        cmp $038e
        bcc lab89
        bne labb1
        lda $038d
        cmp $038f
        bcc lab89
labb1
        nop
        nop
        nop
        ldy #$03
labb6
        lda $037b,y
        sta GDP_XH,y
        dey
        bpl labb6
        rts
arc_point
        lda PY+1
        sta $0380
        lda $0389
        sta $0381
        lda #$00
        jsr mul_sin
        lda $0383
        sta TMP4
        lda $0384
        sta TMP5
        lda $038a
        sta $0380
        lda $038b
        sta $0381
        lda #$01
        jsr mul_sin
        lda $0383
        sta TMP5+1
        lda $0384
        sta $037a
        lda $038c
        and #$03
        beq lac0d
        cmp #$03
        beq lac0d
        ldy #$07
        jsr negate16
        lda $038c
lac0d
        and #$02
        beq lac16
        ldy #$05
        jsr negate16
lac16
        clc
        lda $038d
        adc PY
        sta $038d
        bcc lac25
        inc $038c
lac25
        ldy #$03
        jsr lac2a
lac2a
        clc
        jsr lac2e
lac2e
        lda $037b,y
        adc TMP4,y
        sta TMP,y
        dey
        rts
mul_sin
        ldx $038d          ; r * sin(angle)
        eor $038c
        and #$01
        beq lac47
        txa
        eor #$ff
        tax
lac47
        lda sintab,x
        sta $0382
        lda #$08
        sta PX+1
        lda #$00
        sta $037f
        sta $0383
        sta $0384
        sta PX
        cmp $0381
        bne lac74
        cmp $0380
        bne lac74
        rts
lac6b
        asl $0381
        rol $0380
        rol $037f
lac74
        lsr $0382
        bcs lac7d
        beq lac91
        bne lac8c
lac7d
        clc
        ldy #$02
lac80
        lda $0383,y
        adc $037f,y
        sta $0383,y
        dey
        bpl lac80
lac8c
        dec PX+1
        bne lac6b
lac91
        rts
cursor
        nop                ; draw the cursor cross (XOR)
        nop
        nop
        lda MODECOPY
        ora #$04
        sta GDP_MODE
        lda GDP_CTRL1
        pha
        ldx #$00
laca3
        lda cursor_tab,x
        cmp #$ff
        beq lacd0
        sta GDP_DX
        inx
        lda cursor_tab,x
        sta GDP_DY
        lda FMT256         ; 256-line format: DY / 2
        beq lacbc
        lsr GDP_DY
lacbc
        inx
        lda cursor_tab,x
        sta GDP_CTRL1
        inx
        lda cursor_tab,x
        sta GDP_CMD
        jsr DRV_EXEC       ; LRE
        inx
        bne laca3
lacd0
        lda MODECOPY
        sta GDP_MODE
        pla
        sta GDP_CTRL1
        rts

;================================================================ data
devx
        !byte $89, $20, $00, $00, $00   ; LRE: 320.0 device width for PLOT/DPLOT/ARCUS (HSG: 512.0)
cursor_tab
        !byte $0a, $00, $00, $13, $14, $00, $03, $11         ; ace0 ........
        !byte $0a, $0a, $00, $13, $00, $14, $03, $15         ; ace8 ........
        !byte $00, $0a, $00, $11, $ff                        ; acf0 .....
msg_on
        !byte $0d
        !text "CBM GRAPHIC REV.2 ON - FORMAT 320 * ", 0   ; LRE: was 512
        !text "320", $0d, 0              ; format A (512 lines, not used on the LRE)
        !text "200", $0d, 0              ; format B (LRE: was 256)
tad25
        !byte $00, $00, $00
        !text "(C) 1984 COMMODORE ELECTRONICS LTD 324993-02"

; free ($AA)
devy2
        !byte $89, $48, $00, $00, $00   ; LRE: 400.0, halved by the init to DEVY = 200.0
free_ad
        !byte $aa, $aa, $aa                                  ; ad59 ...
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad5c ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad64 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad6c ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad74 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad7c ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad84 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad8c ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad94 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ad9c ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ada4 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adac ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adb4 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adbc ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adc4 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adcc ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; add4 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; addc ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ade4 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adec ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; adf4 ........
        !byte $aa, $aa, $aa, $aa                             ; adfc ....
; free (HRE: checksum/copy of the driver from $9003, removed for the LRE)
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae00 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae08 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae10 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae18 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae20 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae28 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae30 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae38 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae40 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff         ; ae48 ........
        !byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $aa         ; ae50 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae58 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae60 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae68 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae70 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae78 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae80 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae88 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae90 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; ae98 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; aea0 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; aea8 ........
        !byte $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa         ; aeb0 ........

;================================================================ jump tables
jmp_drv
        jmp DRV_CMD        ; LRE: driver entries (HRE: $8800.., LRE: $E900..)
        jmp DRV_EXEC       ; LRE
        jmp DRV_TEXT       ; LRE
        jmp DRV_GRAPH      ; LRE
        jmp DRV_MODE       ; LRE
        jmp DRV_READ       ; LRE
        jmp DRV_RTS        ; LRE
        jmp DRV_RESET      ; LRE
jmp_hsg
        jmp init           ; HSG compatible jump table (same addresses as the HSG ROM)
        jmp chrsize
        jmp chrori
        jmp linetype
        jmp display
        jmp DRV_CMD        ; LRE
        rts
        !byte $ea, $ea                                       ; aee3 ..
        jmp chrplot
        jmp strplot
        jmp plot
        jmp dplot
        jmp cursor
        jmp mode
        jmp b_hcopy
        jmp circle
        jmp arcus

;================================================================ keyword table (moved here for FONT/GFXBASIC/CAPS)
kw_pad
        !byte $ad                                            ; af00 .
keywords
        !text "INI",'T'|$80, "MA",'P'|$80, "PSPAC",'E'|$80, "PLO",'T'|$80
        !text "DPLO",'T'|$80, "CHPLO",'T'|$80, "CHROR",'I'|$80, "CHRSI",'Z'|$80
        !text "LINTY",'P'|$80, "CSC",'R'|$80, "DISPLA",'Y'|$80, "IDPLO",'T'|$80
        !text "IPLO",'T'|$80, "CURSO",'R'|$80, "MOD",'E'|$80, "HCOP",'Y'|$80
        !text "TST",'P'|$80, "TST",'B'|$80, "ICRC",'L'|$80, "ARCU",'S'|$80
        !text "FON",'T'|$80, "GFXBASI",'C'|$80, "CAP",'S'|$80, "DRIV",'E'|$80 ; LRE
        !byte $01                 ; end of table
coldhook
        lda #0             ; LRE: default unit not set, drive 0
        sta DUNIT
        sta DDRV
        sta $03d4          ; LRE: wedge RUNQ (wedge/wedge.asm)
        jsr gfxbasic_on    ; LRE: BASIC 4 cold start $D448 JMP $B3FF -> here
        jmp READY          ; LRE

b_drive
; DRIVE        show the default unit and drive, e.g. "8,0"
; DRIVE u      default unit u, drive 0
; DRIVE u,d    default unit u, drive d (0/1)
; used by LOAD/SAVE/VERIFY without unit and by the disk commands (disk/disk.asm)
        jsr CHRGOT
        beq drv_show
        jsr GETBYT
        cpx #4
        bcc drv_err
        stx DUNIT
        ldx #0
        stx DDRV
        jsr CHRGOT
        cmp #','
        bne drv_ret
        jsr CHRGET
        jsr GETBYT
        cpx #2
        bcs drv_err
        stx DDRV
drv_ret rts
drv_err jmp SNERR
drv_show
        lda DUNIT
        bne +
        lda #8
+       ldx #'0'-1
        sec
-       inx
        sbc #10
        bcs -
        adc #'0'+10
        pha
        txa
        cmp #'0'
        beq +
        jsr CHROUT
+       pla
        jsr CHROUT
        lda #','
        jsr CHROUT
        lda DDRV
        ora #'0'
        jsr CHROUT
        lda #$0d
        jmp CHROUT
b_drive_end

; free
free_af
        !fill $affe-*, $ff
             ; affd .
chksum
        !byte $be, $d7                                       ; affe ..
