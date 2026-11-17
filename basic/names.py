import os as _os
ROOT = _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))
# names and comments for gen.py (lre_a000.asm)
B=0xA000
d=open(ROOT + '/basic/lre-a000.bin','rb').read()
w=lambda a:d[a-B]|d[a-B+1]<<8
ENTRIES=[0xa000,0xa00d,0xa01f,0xa02a,0xa0be,0xa0ef,0xa91b,0xaf77]
ENTRIES+=[w(a)+1 for a in range(0xa030,0xa05e,2)]+list(range(0xaeb8,0xaf00,3))
ZP={}
WORDS={0xa030:0xa05e}; WORDADD={a:1 for a in range(0xa030,0xa05e,2)}
TEXTS={}
def textlit(b): return '"'+b.decode('latin1')+'"'

# ---------------------------------------------------------------- external symbols
EXT={
 0x04:('ENDCHR',''), 0x09:('DORES','crunch: quote/DATA flag'), 0x1f:('INDEX',''), 0x20:('INDEX+1',''),
 0x36:('CURLIN',''), 0x37:('CURLIN+1',''), 0x5c:('LOWTR','FNDLIN result'), 0x61:('FACMO','FAC mantissa, QINT result hi'),
 0x62:('FACLO','QINT result lo'), 0x70:('CHRGET',''), 0x76:('CHRGOT',''), 0x77:('TXTPTR',''), 0x78:('TXTPTR+1',''),
 0x96:('STATUS',''), 0xd1:('FNLEN',''), 0xd2:('LA',''), 0xd3:('SA',''), 0xd4:('FA',''),
 0x0200:('BUF','input buffer'),
 # graphics BASIC variables ($033A-$0390)
 0x033a:('MAPX0','-xmin (MAP)'), 0x033f:('MAPXW','xmax-xmin'), 0x0344:('MAPY0','-ymin'), 0x0349:('MAPYW','ymax-ymin'),
 0x034e:('PSX0','PSPACE x offset'), 0x0353:('PSXW','PSPACE x width'), 0x0358:('PSY0','PSPACE y offset'), 0x035d:('PSYW','PSPACE y height'),
 0x0362:('SCALEX','PSXW/MAPXW'), 0x0367:('SCALEY','PSYW/MAPYW'), 0x036c:('DEVY','device height (float), X uses DEVX'),
 0x0371:('FMT256','1 = 256-line format (halves Y of circles/cursor)'), 0x0372:('MODECOPY','copy of the mode register'),
 0x0373:('TMP','work area $0373-$0391'), 0x0377:('TMP4',''), 0x0378:('TMP5',''),
 0x0385:('PX','integer x for plot/dplot'), 0x0387:('PY','integer y'),
 0x03bd:('CURATTR','editor: current font bank'), 0x03bf:('GFLAG','0 = text shown, 1 = graphics shown'),
 # HRE register file: RAM copy of the EF9365 registers of the HSG card ($AF70.. on the HSG)
 0x03a0:('GDP_CMD','HSG $AF70 command / status'), 0x03a1:('GDP_CTRL1','HSG $AF71 0=move 1=erase 3=draw'),
 0x03a2:('GDP_CTRL2','HSG $AF72 line type, char orientation'), 0x03a3:('GDP_CSIZE','HSG $AF73 char size'),
 0x03a5:('GDP_DX','HSG $AF75 delta x'), 0x03a7:('GDP_DY','HSG $AF77 delta y'),
 0x03a8:('GDP_XH','HSG $AF78 x hi'), 0x03a9:('GDP_XL','HSG $AF79 x lo'), 0x03aa:('GDP_YH','HSG $AF7A y hi'), 0x03ab:('GDP_YL','HSG $AF7B y lo'),
 0x03b0:('GDP_MODE','HSG $AF00 mode register'), 0x03b1:('GDP_DATA','HSG $AF20 image byte (read)'),
 # LRE hardware
 0x8800:('ATTRRAM','attribute RAM $8800-$8BE7'), 0x8900:('ATTRRAM+$100',''), 0x8a00:('ATTRRAM+$200',''), 0x8b00:('ATTRRAM+$300',''),
 0x8f80:('LRE_ON','text mode: bit0 graphics on, bit1 ATTREN'), 0x9f80:('LRE_OFF','graphics mode: bit0 graphics off'),
 0xe84c:('VIA_PCR','bit1: character set'),
 # BASIC 4.0 (names after the C64 ROM convention)
 0xb000:('STMDSP','statement dispatch table'), 0xb0b2:('RESLST','keyword table'), 0xb3ff:('READY',''), 0xb406:('MAIN','main loop: get a line'),
 0xb425:('MAIN1C','MAIN1 after CRUNCH: insert numbered line'), 0xb5a3:('FNDLIN',''),
 0xb74a:('NEWSTT',''), 0xb77c:('GONEDIR','execute crunched direct line'), 0xb8f6:('LINGET',''), 0xb930:('LET',''),
 0xbadf:('CRDO','print CR'), 0xbb46:('OUTDO','print char'), 0xbd84:('FRMNUM',''), 0xbd89:('CHKSTR',''),
 0xbd98:('FRMEVL',''), 0xbeef:('CHKCLS',''), 0xbef2:('CHKOPN',''), 0xbef5:('CHKCOM',''), 0xbf00:('SNERR',''),
 0xc12b:('PTRGET',''), 0xc4bc:('GIVAYF',''), 0xc8d4:('GETBYT','-> X'), 0xc986:('FSUB','FAC = mem - FAC'),
 0xc99d:('FADD','FAC = mem + FAC'), 0xcaf2:('FONE','float 1.0'), 0xcb5e:('FMULT','FAC = mem * FAC'),
 0xcc45:('FDIV','FAC = mem / FAC'), 0xccd8:('MOVFM','FAC = mem'), 0xcd0d:('MOVMF','mem(X/Y) = FAC'),
 0xcdd1:('QINT','FAC -> 32 bit integer'), 0xcf83:('LINPRT','print number'), 0xd14b:('NEGOP','FAC = -FAC'),
 0xd399:('CHRGETROM','CHRGET image in ROM'),
 0xf2e0:('CLOSEK','kernal CLOSE (BASIC 4)'), 0xf563:('OPENK','kernal OPEN (BASIC 4)'),
 0xffc9:('CHKOUT',''), 0xffcc:('CLRCHN',''), 0xffd2:('CHROUT',''), 0xffe1:('STOP',''),
 # LRE GDP driver at $E900 (HRE driver 324992-02, adapted)
 0xe900:('DRV_CMD','A = command: store to GDP_CMD and execute'), 0xe903:('DRV_EXEC','execute command in GDP_CMD'),
 0xe906:('DRV_TEXT','show text'), 0xe909:('DRV_GRAPH','show graphics'), 0xe90c:('DRV_MODE','A = mode register'),
 0xe90f:('DRV_READ','command $0F: read image byte -> GDP_DATA, status'), 0xe912:('DRV_RTS',''),
 0xe915:('DRV_RESET','mode 1, command 7: clear screen, reset registers'),
}
EXTHDR={0x04:'\n; zero page', 0x0200:'\n; RAM', 0x03a0:'\n; HRE register file (EF9365 registers of the HSG card, emulated by the driver)',
        0x8800:'\n; LRE hardware', 0xb000:'\n; BASIC 4.0 (names after the C64 ROM convention)', 0xe900:'\n; LRE GDP driver at $E900',
        0xe84c:''}

# ---------------------------------------------------------------- labels
cmds=['INIT','MAP','PSPACE','PLOT','DPLOT','CHPLOT','CHRORI','CHRSIZ','LINTYP','CSCR','DISPLAY',
      'IDPLOT','IPLOT','CURSOR','MODE','HCOPY','TSTP','TSTB','ICRCL','ARCUS','FONT','GFXBASIC','CAPS']
LABELS={w(0xa030+2*i)+1:'b_'+c.lower() for i,c in enumerate(cmds)}
LABELS.update({
 0xa000:'gfxbasic_on', 0xa00d:'taxsled', 0xa01f:'gfxbasic_off', 0xa02a:'chrget_patch', 0xa030:'dispatch',
 0xa05e:'getarg', 0xa0be:'chrget_wedge', 0xa0ef:'gone_ret', 0xa0f5:'gone', 0xa109:'gone_ext', 0xa113:'gone_b4',
 0xa120:'gone_hsg', 0xa12f:'gone_let', 0xa132:'gone_snerr', 0xa136:'main_ext', 0xa151:'crunch', 0xa20a:'list',
 0xa2ca:'b_init', 0xa333:'print_msg', 0xa339:'set_one', 0xa3d5:'map_scale', 0xa455:'arg_y_ipen', 0xa46c:'arg_ipen',
 0xa527:'arg_ixy', 0xa580:'read_pixel', 0xa5b9:'tst_ret', 0xa7b7:'hc_cr', 0xa7bf:'hc_ctrl', 0xa7d4:'hc_bytes', 0xa7e5:'hc_ff2',
 0xa7ed:'hc_title', 0xa816:'sintab', 0xa916:'f512pi', 0xa91b:'wait',
 0xa925:'init', 0xa937:'chrsize', 0xa93e:'chrori', 0xa94b:'linetype', 0xa955:'set_ctrl2', 0xa95f:'cscr', 0xa961:'command',
 0xa968:'set_ipen', 0xa97a:'set_ctrl1', 0xa984:'set_ctrl1b', 0xa994:'ipen_invert', 0xa9a0:'display', 0xa9ae:'set_mode',
 0xa9bb:'mode', 0xa9d7:'chrplot', 0xa9da:'chrplot1', 0xaa04:'chr_cr', 0xaa28:'strplot', 0xaa3b:'plot', 0xaa52:'dplot',
 0xaa69:'move_to', 0xaa6c:'vector', 0xaa84:'vector_rel', 0xaad0:'get_delta', 0xaadf:'sub_coord', 0xaaf2:'copy_coord',
 0xab06:'abs_delta', 0xab0d:'negate16', 0xab1b:'circle', 0xab44:'arcus', 0xabc0:'arc_point', 0xac39:'mul_sin',
 0xac92:'cursor', 0xacdb:'devx', 0xace0:'cursor_tab', 0xacf5:'msg_on', 0xad28:'copyright',
 0xaeb8:'jmp_drv', 0xaed0:'jmp_hsg', 0xaf00:'kw_pad', 0xaf01:'keywords', 0xaf77:'coldhook',
 0xaf7d:'free_af', 0xad54:'free_ad', 0xaffe:'chksum',
})
DATALABELS=[0xa030,0xa916,0xacdb,0xace0,0xacf5,0xad25,0xad54,0xaf00,0xaf01,0xaf7d,0xaffe]

# ---------------------------------------------------------------- raw blocks (replace bytes)
def kwtext():
    s=d[0xaf01-B:0xaf76-B]; words=[]; cur=''
    for b in s:
        if b&0x80: words.append('"%s",\'%s\'|$80'%(cur,chr(b&0x7f))); cur=''
        else: cur+=chr(b)
    lines=[]
    for i in range(0,len(words),4): lines.append('        !text '+', '.join(words[i:i+4]))
    return '\n'.join(lines)+'\n        !byte $01                 ; end of table'
RAW={
 0xa7ed:(0xa816,'        !byte $0d, $01\n        !text "     COMMODORE HIGH RESOLUTION GRAPHIC"\n        !byte $00'),
 0xa916:(0xa91b,'        !byte $88, $22, $f9, $38, $65   ; 162.97 = 512/pi (ARCUS: angle in rad -> sintab index)'),
 0xacdb:(0xace0,'        !byte $8a, $00, $00, $00, $00   ; 512.0 device width for PLOT/DPLOT/ARCUS (LRE: 320 wide!)'),
 0xacf5:(0xad25,'        !byte $0d\n        !text "CBM GRAPHIC REV.2 ON - FORMAT 320 * ", 0   ; LRE: was 512\n'
                '        !text "320", $0d, 0              ; format A (512 lines, not used on the LRE)\n'
                '        !text "200", $0d, 0              ; format B (LRE: was 256)'),
 0xad25:(0xad54,'        !byte $00, $00, $00\n        !text "(C) 1984 COMMODORE ELECTRONICS LTD 324993-02"'),
 0xaf01:(0xaf77,kwtext()),
}
assert d[0xacf5-B:0xad25-B]==b'\rCBM GRAPHIC REV.2 ON - FORMAT 320 * \x00320\r\x00200\r\x00', d[0xacf5-B:0xad25-B]

# ---------------------------------------------------------------- comments
COMMENTS={
 0xa000:'copy "JMP chrget_wedge" into CHRGET ($70)', 0xa00a:'set defaults, init GDP, print start message',
 0xa00d:'(unused? kept from the HSG ROM)', 0xa021:'restore the original CHRGET',
 0xa0c5:'stack: return address of the CHRGET caller', 0xa0c9:'called from $B4xx (main loop after INLIN)?',
 0xa0cd:'-> return to $B4BD instead (main_ext via the BASIC 4 code there)', 0xa0d5:'called from $BFxx',
 0xa0dc:'with return address lo $23 (statement fetch)?', 0xa0e0:'-> return to gone_ret instead',
 0xa0ec:'continue with the normal CHRGOT',
 0xa0ef:'execute statement with extended tokens', 0xa0f2:'next statement',
 0xa0f7:'< $80: LET', 0xa0fb:'$80-$A2: BASIC statement', 0xa0ff:'$A3-$CA: function/operator -> SNERR',
 0xa101:'$CB-$DA (BASIC 4 disk commands) -> $23-$32', 0xa105:'$DB..: graphics BASIC',
 0xa109:'LIST ($9B)?', 0xa120:'graphics token -> index',
 0xa136:'main loop continuation (line in BUF)', 0xa148:'numbered line: line number', 0xa14b:'tokenize',
 0xa151:'tokenizer for BASIC 4 + graphics keywords', 0xa189:'search the BASIC 4 keyword table first',
 0xa1ec:'$00: end of the BASIC 4 table', 0xa1f0:'continue with the graphics keywords (LRE: moved to $AF01)',
 0xa20a:'LIST with graphics tokens (same as BASIC 4 LIST otherwise)', 0xa2bd:'graphics token: own table (LRE: $AF01)',
 0xa2ca:'clear $033A-$0390', 0xa2d3:'MAPXW, MAPYW, PSXW, PSYW, SCALEX, SCALEY := 1.0',
 0xa2fe:'DEVY := DEVX (512.0)', 0xa309:'GDP init', 0xa30c:'print "CBM GRAPHIC REV.2 ON - FORMAT 320 * "',
 0xa312:'Y hi := 1: is Y >= 256 outside the format?', 0xa315:'command $0F: read (status bit 3 = outside)',
 0xa31d:'no: 512 lines (HSG format A)', 0xa31f:'256-line format (always on the LRE):',
 0xa322:'DEVY /2 (exponent - 1) = 256.0', 0xa325:'message "200" instead of "320"',
 0xa339:'(A/Y) := 1.0',
 0xa348:'MAP(xmin,xmax,ymin,ymax)', 0xa390:'PSPACE(x0,x1,y0,y1)', 0xa3d5:'SCALEX = PSXW/MAPXW, SCALEY = PSYW/MAPYW',
 0xa405:'PLOT(x,y,ipen): device x = ((x+MAPX0)*SCALEX+PSX0)*DEVX',
 0xa437:'device y = ((y+MAPY0)*SCALEY+PSY0)*DEVY', 0xa455:'* DEVY, QINT -> PY', 0xa46c:',ipen) -> X, A/Y = PX',
 0xa47b:'DPLOT(dx,dy,ipen): relative, scaled with SCALE*DEV', 0xa4af:'CHPLOT(a$,ipen)', 0xa4d4:'LINTYP(n)',
 0xa4e1:'CHRORI(n)', 0xa4ee:'CHRSIZ(w,h)', 0xa50e:'DISPLAY(n)', 0xa51b:'MODE(n)', 0xa527:'(x,y, integer pixels -> PX, PY',
 0xa550:'ICRCL(r,ipen)', 0xa56e:'IDPLOT(dx,dy,ipen): relative, pixels', 0xa577:'IPLOT(x,y,ipen): pixels',
 0xa580:'read the image byte at the current position', 0xa59d:'TSTP(v): v = -1 if the pixel is set, else 0',
 0xa5cb:'TSTB(v): v = image byte', 0xa5d4:'ARCUS(rx,ry,a0,a1,ipen): angles in rad', 0xa656:'HCOPY: hardcopy to printer 4 (not adapted to 320x200)',
 0xa91b:'HSG: wait for GDP ready (HRE: not needed)',
 0xa925:'clear CTRL1, mode 1, clear screen', 0xa937:'A: bits 0-3 width, 4-7 height', 0xa93e:'A: char orientation',
 0xa94b:'A: line type 0-3', 0xa95f:'CSCR: command 4 = clear screen', 0xa961:'A = GDP command',
 0xa968:'X = IPEN (0 move, 1 draw, 2 erase, 3 invert) -> CTRL1, Z = move', 0xa9a0:'X bit 0: display on/off',
 0xa9bb:'X: bit0 -> mode bit1, bit1 -> mode bit4', 0xa9d7:'A = char, X = IPEN', 0xa9eb:'PETSCII -> ASCII for the GDP',
 0xaa04:'CR: next text line (y - 8*height)', 0xaa28:'(INDEX) = string, Y = length, X = IPEN',
 0xaa3b:'A/Y -> 4 bytes x hi,lo, y hi,lo, X = IPEN', 0xaa52:'A/Y -> 4 bytes dx, dy (two complement), X = IPEN',
 0xaa69:'draw from the current position to (INDEX)', 0xaa84:'split long vectors into GDP steps <= 255',
 0xab1b:'A/Y = radius, X = IPEN', 0xab39:'256-line format: Y radius / 2 (LRE: circles become ellipses)',
 0xab44:'X = IPEN, $0388.. radii and angles', 0xac39:'r * sin(angle)',
 0xac92:'draw the cursor cross (XOR)', 0xacb4:'256-line format: DY / 2',
 0xaeb8:'driver entries (HRE: $8800.., LRE: $E900..)', 0xaed0:'HSG compatible jump table (same addresses as the HSG ROM)',
 0xaf77:'BASIC 4 cold start $D448 JMP $B3FF -> here',
}
BLOCKS={
 0xa000:'\n;================================================================ graphics BASIC on/off, CHRGET wedge',
 0xa030:'\n; dispatch table for the tokens $DB.. (address-1)',
 0xa05e:'''
;================================================================ LRE additions (were the keyword table)
; optional byte argument: none / n / (n) -> X (X unchanged without argument)''',
 0xa074:'''; FONT        attribute RAM := 0, ATTREN on
; FONT n      attribute RAM := n (0..15), ATTREN on   (also FONT(n))''',
 0xa0a5:'''; CAPS        upper case + graphics  (POKE 59468,12)
; CAPS 0      upper/lower case       (POKE 59468,14);  CAPS n<>0 = CAPS
; (the 2001 BASIC 4 editor ignores CHR$(14)/CHR$(142), so VIA PCR bit 1 directly)''',
 0xa0b9:'; GFXBASIC    switch the graphics BASIC off (SYS 40960 switches it on again)',
 0xa0be:'\n; CHRGET wedge: redirects the BASIC main loop and the statement fetch',
 0xa136:'\n;================================================================ tokenizer, LIST',
 0xa2ca:'\n;================================================================ BASIC commands',
 0xa656:'\n;================================================================ HCOPY',
 0xa7ed:'\n;================================================================ tables',
 0xa91b:'\n;================================================================ GDP routines (HSG names), called via jmp_hsg',
 0xacdb:'\n;================================================================ data',
 0xad54:'\n; free ($AA)',
 0xae00:'; free (HRE: checksum/copy of the driver from $9003, removed for the LRE)',
 0xaeb8:'\n;================================================================ jump tables',
 0xaf00:'\n;================================================================ keyword table (moved here for FONT/GFXBASIC/CAPS)',
 0xaf7d:'\n; free',
}

# immediate operands shown as symbols
IMM={0xa189:'#>RESLST',0xa18d:'#<RESLST',0xa1f0:'#>keywords',0xa1f4:'#<keywords',0xa2bd:'#>keywords',0xa2c1:'#<keywords',
     0xa0e0:'#>gone_ret-1',0xa0e5:'#<gone_ret-1'}
