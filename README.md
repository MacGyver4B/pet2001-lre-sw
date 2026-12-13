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
| `wedge/` | DOS-Wedge-Kurzbefehle im Direktmodus (`@ > ! @$ / ↑ #`), beide Sätze |
| `attr/` | Editor-Erweiterungen: Schrift pro Zeichen (C64-Farbcodes), Tastenwiederholung |
| `rom/` | Boot-Code, Zusammenbau von `lre-card.bin`, Zeichen-EPROM-Generator |
| `roms/` | benötigte Original-ROMs von Commodore |
| `tools/` | BASIC-Tokenizer, Werkzeuge für den BASIC-2-Port |
| `test/`, `demo/` | Testprogramme und Demos (Quelltexte) |
| `vice/` | VICE-Patch, Workflow, Add-on mit Startdateien |
| `dist/` | fertige `lre-card.bin` (Grafiktastatur), `lre-card-b.bin` (Business-Tastatur), `lre-char-demo.bin`, Add-on-Zip |
| `docs/` | GAL-Gleichungen |

## Bauen

Benötigt `acme` und Python 3 mit `py65`.

    ./build.sh

erzeugt `dist/lre-card.bin` (Grafiktastatur) und `dist/lre-card-b.bin` (Business-Tastatur), je ein 27512 mit Satz 0 = BASIC 2 und Satz 1 = BASIC 4, und gibt die CRCs aus.

Die Business-Variante baut auf den unveränderten Original-Editoren 901474-01 (BASIC 2) und 901474-02 (BASIC 4) auf; `build_card.py` prüft deren MD5 und jede Patchstelle Byte für Byte. Unterschiede zur Grafik-Variante (`attr/bkey.asm`):

- Dauerwiederholung ohne zweite Taste in beiden Sätzen (wie in der Grafik-Variante),
- **REPEAT** schaltet den Zeichensatz um (Groß/Klein ↔ Groß/Grafik),
- **SHIFT+REPEAT** schaltet die Anzeige um (Text ↔ 320×200-Grafik, wie TEXT/GRAPHIC),
- `PRINT CHR$(8)` sperrt beide Umschaltungen, `PRINT CHR$(9)` gibt sie frei (wie SHIFT+C= am C64); beim Start sind sie frei,
- Startzustand wie beim Original-Business-PET: Groß/Kleinschrift.

Attribute, Scrollen, DRIVE und alle übrigen Erweiterungen sind identisch.
Aktueller Stand: **6F80F822** (Grafiktastatur), **2F9BE9BD** (Business).

Der Zeichensatz-Generator `rom/build_char3.py` braucht zusätzlich die Repos PET-FunFonts und
SemiGraphicGen (Pfade über `FUNFONTS`, `SEMIGFX`).

## DOS-Wedge-Kurzbefehle (beide Sätze, nur Direktmodus, am Zeilenanfang)

Schreibweise wie die CBM DOS Wedge von petsd.net, eingebaut statt nachgeladen, mit
demselben Standardgerät wie DRIVE, `,u` und `Uu`:

| Befehl | Wirkung |
|---|---|
| `@` oder `>` | Fehlerkanal des Standardgeräts anzeigen |
| `@befehl`, `>befehl` | DOS-Befehl senden, still (`@S:name`, `@V`, `@I`, `@N:name,id` …) |
| `!` / `!befehl` | wie `@`, nach dem Befehl wird der Fehlerkanal angezeigt |
| `@$`, `@$muster`, `@$1:muster` | Inhaltsverzeichnis mit Muster; Leertaste hält an, STOP bricht ab |
| `/name` | laden (Satz 0 `LOAD"name`, Satz 1 `DLOAD"name`) |
| `↑name` | laden und starten (Satz 0 `DRUN`, Satz 1 `DLOAD` + `RUN`; bei Ladefehler kein RUN) |
| `#n` / `#` | Standardgerät setzen (4–30) / anzeigen |

`%` bleibt frei (bei anderen Wedges „absolut laden“).

Satz 0 (BASIC 2) außerdem: LOAD/VERIFY von IEEE-Geräten liest nach dem Öffnen den
Fehlerkanal und meldet `?FILE NOT FOUND ERROR` wie BASIC 4 (der Kernal 2 wartet sonst
ewig); `DIRECTORY muster` geht jetzt auch mit Leerzeichen hinter DIRECTORY.

## Danke

Commodore-HSG-ROM-Disassembly von Bodo Hinüber (Rabenauge):
https://gitlab.com/rabenauge/commodore-hsg
