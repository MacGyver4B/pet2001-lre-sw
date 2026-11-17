5 if peek(800)<>81 then poke800,81:poke801,0
10 if peek(801)=0 then poke801,1:print"lade bilder ins ram...":load"rx8a-ram",8
20 if peek(801)=1 then poke801,2:load"rx8b-ram",8
30 if peek(801)=2 then poke801,3:load"flick-ml",8
40 poke800,0:print"flackern: abwechselnd kopieren, taste = ende"
50 t=ti:sys24576:t=ti-t
60 n=peek(816)+256*peek(817)
70 print n"kopien in"t"jiffies"
80 if n>0 then print "=";int(t/n*100+.5)/100;"frames pro bild"
90 if t>0 then print "=";int(n*6000/t+.5)/100;"bilder pro sekunde"
