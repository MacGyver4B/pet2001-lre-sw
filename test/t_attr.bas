10 rem lre editor-attribute: chr$(code) waehlt die schrift fuer folgende zeichen
20 poke 59468,14:dim c(15):for i=0 to 15:read c(i):next
30 data 144,5,28,159,156,30,31,158,129,149,150,151,152,153,154,155
40 print chr$(147)chr$(144)"Editor-Attribute: CHR$(code) = Schrift"
50 for i=0 to 15:print chr$(c(i));right$(" "+str$(i),3);" ";
60 print "Der Commodore PET 2001 kann jetzt":next
70 print chr$(144)"  (Bank 11 = leer)       weiter: Taste"
80 get k$:if k$="" then 80
100 print chr$(147)chr$(144)"Gemischt in einer Zeile:":print
110 print chr$(5)"normal "chr$(28)"fett "chr$(159)"kursiv "chr$(30)"unterstrichen"
120 print chr$(129)"C64 "chr$(149)"tiefer "chr$(18)chr$(28)"fett+revers"chr$(146)chr$(144)" ok"
130 print:print chr$(144)"Einfuegen/Loeschen (Schrift wandert mit):"
140 l$=chr$(157):a$=chr$(148):d$=chr$(20)
150 print chr$(28)"ABC"chr$(30)"DEF"chr$(5)"GHI";:for t=1 to 600:next
160 for i=1 to 5:print l$;:next:for t=1 to 600:next
170 print a$a$chr$(156)"++";:for t=1 to 600:next
180 for i=1 to 3:print d$;:for t=1 to 300:next:next
190 print:print:print chr$(144)"weiter: Taste (dann Scrollen)"
200 get k$:if k$="" then 200
300 print chr$(147);:for j=1 to 40
310 print chr$(c((j-1) and 7))"Zeile"j" Schrift"(j-1) and 7
320 for t=1 to 100:next:next
330 print chr$(144)"fertig - Schrift wieder 0"
