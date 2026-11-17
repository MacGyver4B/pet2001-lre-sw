@echo off
rem PET 2001 LRE, Start mit Satz 1 (BASIC 4 + Grafik): Taste wird nur beim Reset gehalten
rem Diese Datei in den Hauptordner des entpackten VICE legen (neben bin\ oder xpet.exe)
set D=%~dp0
set X=%D%bin\xpet.exe
if not exist "%X%" set X=%D%xpet.exe
start "" "%X%" -config "%D%lre\vice-lre.ini" +pethre +lreshiftlock -lrebasic4 -model 3032 -ramsize 32 -petlre -lrecard "%D%lre\lre-card.bin" -lrechar "%D%lre\lre-char-demo.bin" %*
