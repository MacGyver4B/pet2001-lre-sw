5 if peek(800)<>80 then poke800,80:poke801,0:print chr$(147)"lre 320x200 - taste = weiter":poke36736,1
10 if peek(801)=0 then poke801,1:load"girl-lre",8
20 if peek(801)=1 then gosub 500:poke801,2:load"rx8a-lre",8
30 if peek(801)=2 then gosub 500:poke801,3:load"rx8b-lre",8
40 if peek(801)=3 then gosub 500:poke801,4:load"rx8m-lre",8
50 gosub 500
60 poke40832,1:poke800,0:print chr$(147);:end
500 poke158,0:wait158,1:poke158,0:return
