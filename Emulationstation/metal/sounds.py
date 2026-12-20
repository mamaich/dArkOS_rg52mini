import math, struct, wave
from pathlib import Path
D=Path(__file__).parent
for name,tones in [('lock',[(160,42,.13,.15),(1350,320,.046,.023)]),('slide',[(62,151,.15,.046),(721,113,.034,.021)])]:
 rate=44100
 with wave.open(str(D/'ui'/(name+'.wav')),'wb') as f:
  f.setparams((1,2,rate,0,'NONE','not compressed'))
  for i in range(round(max(t[2] for t in tones)*rate)):
   y=0;t=i/rate
   for start,end,dur,vol in tones:
    if t>=dur:continue
    k=math.log(end/start)/dur
    phase=start*math.expm1(k*t)/k
    amp=vol*min(1,t/.005)*math.exp(math.log(.0001/vol)*max(0,t-.005)/(dur-.005))
    y+=2/math.pi*math.asin(math.sin(phase*math.tau))*amp
   f.writeframesraw(struct.pack('<h',round(y*32767)))
