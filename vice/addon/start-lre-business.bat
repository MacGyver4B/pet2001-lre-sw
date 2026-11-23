@echo off
rem PET 2001 LRE mit Business-Tastatur: ROM-Satz lre-card-b.bin, VICE-Tastatur "Business (us)"
rem Diese Datei in den Hauptordner des entpackten VICE legen (neben bin\ oder xpet.exe)
set D=%~dp0
set X=%D%bin\xpet.exe
if not exist "%X%" set X=%D%xpet.exe
start "" "%X%" -config "%D%lre\vice-lre-b.ini" +pethre +lreshiftlock +lreshiftlockb +lrebasic4 -model 3032 -keyboardtype 1 -ramsize 32 -petlre -lrecard "%D%lre\lre-card-b.bin" -lrechar "%D%lre\lre-char-demo.bin" %*
