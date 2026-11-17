HRE-Treiber 324992-02 zerlegt (wieder zusammenbaubar)
=====================================================

324992-02 ($9000-$9FFF) besteht aus
  $9000-$902D  Lader: kopiert 8 Seiten $9100 -> $8800 (mit Pruefung), dann JMP $A000
  $90C0        Copyright-Text, $90FF Pruefbyte $A1
  $9100-$98FF  Treiber-Image, laeuft ab $8800 (benutzt bis $8E61, $8EFF = Pruefbyte $DF)

Dateien
  hredrv.asm      Treiber-Quelltext (ACME), ohne feste Adresse: in "*= DRV" einbinden
  rom324992.asm   komplettes ROM 324992-02 -> rebuild-324992.bin (bitgleich zum Original)
  build_orig.asm  nur Treiber bei $8800 -> rebuild8800.bin (bitgleich)
  build_e900.asm  Treiber bei $E900 fuer das LRE -> drv-e900.bin (34 Adress-High-Bytes verschoben)
  gen.py          Generator (Code-Verfolgung ab den 8 Einspruengen $8800..$8815)

Aufbau des Treibers
  $8800-$8815  Einsprungtabelle (STA $03A0 / JMP ...), 324993 ruft genau diese 8 Adressen
  $8829-$883E  Kennung "NK-84" CR "HIRES 256A/02/2"
  $883F-$8C3F  Code (507 Befehle), inkl. 2x BIT-Trick (ueberlappende Befehle)
  $8C40-$8C77  Tabellen (Bitmasken, CRTC-Werte)
  $8C78-$8E57  Font 96 Zeichen x 5 Spalten (Spalten rechts->links, Bit0 = oben)
  $8E58-$8E61  2 Zusatz-Glyphen (Codes $80/$81)

Hinweis LRE: Image bei $E900 nur bis $EF61 uebernehmen - ab $EF80 liegt BOOT!
Hardwarezugriffe, die fuer das LRE umgebaut werden muessen: $E888 (HRE-Register), $E880/$E881 (CRTC).
