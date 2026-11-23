; PET 2001 LRE - key repeat for the 2001 editors (held key: first repeat after DELAY, then every RATE IRQs)
; acme -DSET=0|1 [-DKB=1] -o rpt$SET.bin -l rpt$SET.lbl rpt.asm   (KB=1: BASIC 2 business editor)
RPTCNT  = $03bb
KBCODE  = $a6           ; key found by this scan ($FF = none)
LSTKEY  = $97
KEYCNT  = $9e
DELAY   = 25            ; IRQs (~0.4-0.5 s)
RATE    = 4
!if SET = 1 {
        *= $e50e
NEWKEY  = $e4ef         ; STA LSTKEY:TAX:BMI ...   (A = key)
PUTKEY  = $e4f4         ; LDA table,X ... into the keyboard buffer (X = key)
OUT     = $e50b
} else {
        *= $ae90
!ifdef KB { !if KB = 1 {        ; business editor 901474-01: CMP LSTKEY:BEQ OUT at $e6b6
NEWKEY  = $e6ba
PUTKEY  = $e6bf
OUT     = $e6e4
} } else {
NEWKEY  = $e6c8
PUTKEY  = $e6cd
OUT     = $e6e4
}
}
rpt     cmp LSTKEY              ; replaces CMP LSTKEY:BEQ OUT
        beq same
        ldx #DELAY
        stx RPTCNT
        jmp NEWKEY
same    tax
        bmi out                 ; no key held
        ldy KEYCNT
        bne out                 ; only when the buffer is empty
        dec RPTCNT
        bne out
        ldy #RATE
        sty RPTCNT
        jmp PUTKEY
out     jmp OUT
rptend
!warn "rpt end ", *
