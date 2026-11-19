# PET 2001 LRE – Software

ROMs, Grafiktreiber, Grafik-BASIC und Testprogramme für das PET 2001 LRE
(320×200-Grafik und 16 Zeichensätze für PETs ohne CRTC). Hardware: `pet2001-lre-hw`,
Emulation: Fork `VICE-LRE` (Branch `lre`).

## Inhalt

| Ordner | Inhalt |
|---|---|
| `driver/` | Grafiktreiber bei $E900 (aus dem HRE-Treiber 324992-02, C64-Bitmap-Layout, 320×200) |
| `basic/` | Grafik-BASIC $A000–$AFFF für BASIC 4, kommentierter Quelltext `lre_a000.asm` (HSG/HRE 324993-02 + LRE) |
| `ext2/` | dasselbe Grafik-BASIC für BASIC 2 (Relokation + Hooks) |
| `disk/` | Standardgerät/-laufwerk (DRIVE), LOAD/SAVE ohne Gerät, BASIC-4- und Basic-Expand-Hooks |
| `attr/` | Editor-Erweiterungen: Schrift pro Zeichen (C64-Farbcodes), Tastenwiederholung |
| `rom/` | Boot-Code, Zusammenbau von `lre-card.bin`, Zeichen-EPROM-Generator |
| `roms/` | benötigte Original-ROMs von Commodore |
| `tools/` | BASIC-Tokenizer, Werkzeuge für den BASIC-2-Port |
| `test/`, `demo/` | Testprogramme und Demos (Quelltexte) |
| `vice/` | VICE-Patch, Workflow, Add-on mit Startdateien |
| `dist/` | fertige `lre-card.bin`, `lre-char-demo.bin`, Add-on-Zip |
| `docs/` | GAL-Gleichungen |

## Bauen

Benötigt `acme` und Python 3 mit `py65`.

    ./build.sh

erzeugt `dist/lre-card.bin` (27512, Satz 0 = BASIC 2, Satz 1 = BASIC 4) und gibt die CRC aus.
Aktueller Stand: **CCDA18BE**.

Der Zeichensatz-Generator `rom/build_char3.py` braucht zusätzlich die Repos PET-FunFonts und
SemiGraphicGen (Pfade über `FUNFONTS`, `SEMIGFX`).

## Danke

Commodore-HSG-ROM-Disassembly von Bodo Hinüber (Rabenauge):
https://gitlab.com/rabenauge/commodore-hsg
