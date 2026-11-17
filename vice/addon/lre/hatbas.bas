1 rem *** mtu spiral hat - pet 2001 lre (320x200) mit graphic-befehlen ***
2 rem nach data becker hires 8000 sample (ceffy 2017)
3 rem schneller: sin-tabelle per drehung, sin(3t)=3sin(t)-4sin(t)^3,
4 rem wurzel per newton-schritt, symmetrie,
5 rem verdeckte linien per horizont (vorne nach hinten) statt cline
10 sys40960:init:display(1)
20 chrsiz(1,1):iplot(0,191,0):a$="PET 2001 LRE 320X200":chplot(a$,1)
30 iplot(236,191,0):a$="MTU SPIRAL HAT":chplot(a$,1)
40 xp=144:xf=1.5*3.14159265/xp:yf=56:zp=64:q=xp/zp:dim h(290),m(319)
45 w=xf/2:sd=sin(w):cd=cos(w):sn=0:cs=1:e=2.2*yf:f=1.6*yf
50 for i=0 to 290:h(i)=sn*(e-f*sn*sn)+100:v=sn*cd+cs*sd:cs=cs*cd-sn*sd:sn=v:next
60 c=2:d=.5:a=160:pp=xp*xp
70 for z=zp to -zp step -1
80 t=z*q:s=t*t:l=int(d+sqr(pp-s)):r=abs(t):b=a+z
90 for x=0 to l
100 if s<1 then r=x:goto 120
110 r=(r+(x*x+s)/r)/2
120 y=int(h(r*c+d)-z+d):u=b+x:if y>m(u) then m(u)=y:iplot(u,y,0):idplot(0,0,1)
130 u=b-x:if y>m(u) then m(u)=y:iplot(u,y,0):idplot(0,0,1)
140 next x,z
150 get k$:if k$="" then 150
160 display(0)
