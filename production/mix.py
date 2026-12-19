import wave,random,math,array,pathlib
from math import sin,pi,exp
random.seed(42)
rate=22050
def read(s):
 with wave.open('audio/'+s+'.wav') as f:return [v/32768 for v in array.array('h',f.readframes(f.getnframes()))]
def save(s,a):
 with wave.open('audio/'+s+'.wav','wb') as f:
  f.setparams((1,2,rate,len(a),'NONE','NONE'))
  f.writeframes(array.array('h',[int(max(-1,min(1,v))*32000) for v in a]))
def blank(sec):return [0.0]*int(sec*rate)
def mix(a,b,t,amp=1.0):
 j=int(t*rate)
 for i,v in enumerate(b):a[(i+j)%len(a)]+=v*amp
def note(a,t,hz,vol,d=1.0,sharp=12):
 for i in range(int(rate*d*4)):
  x=i/rate; z=x*2*pi*hz
  a[(int(t*rate)+i)%len(a)]+=vol*(sin(z)+.29*sin(2.002*z)+.12*sin(3*z))*exp(-x/d)*(1-exp(-sharp*x))
def hiss(sec,v):return [v*random.uniform(-1,1) for i in range(int(sec*rate))]
a=blank(1.1)
for t in [.09,.51]:
 note(a,t,206,.62,.045,1900);note(a,t,388,.34,.038,1850)
 mix(a,[x*exp(-i/180) for i,x in enumerate(hiss(.07,.38))],t)
save('knock',a)
for s,notes in [('click',[820]),('found',[554,831,1108]),('bell',[1174,1480,2348])]:
 a=blank(1.8 if s!='click' else .15)
 for i,n in enumerate(notes):note(a,.105*i,n,.23,.036 if s=='click' else .31,450)
 save(s,a)
for name,sec,parts in [('review',47,[(2,'ask'),(11,'yes'),(20,'license'),(33,'knock')]),('cut',11,[(.4,'license'),(6,'yes')]),('real',16,[(.4,'try'),(5,'next'),(7.5,'name'),(10,'take'),(12,'bag'),(13.8,'bell')])]:
 a=hiss(sec,.005)
 if name=='review':
  for j in range(22):note(a,4+j*1.6,[523,587,659,784,659,587][j%6],.038*sin((j+1)*pi/23),.44,22)
 for t,p in parts:
  b=read(p);mix(a,b,t,.94);mix(a,b,t+.052,.1)
 save(name,a)
 if name=='review':
  for i,(start,end) in enumerate([(0,15),(15,30),(30,47)]):save('clip'+str(i),a[start*rate:end*rate])
a=blank(32); low=0.0
for i,x in enumerate(hiss(32,.036)):
 low=.91*low+x
 a[i]=low*.43+x*.3+.011*sin(2*pi*54*i/rate)
for _ in range(720):
 note(a,random.random()*32,random.randrange(820,2400),random.uniform(.004,.016),.02,600)
save('rain',a)
a=blank(48)
for k,bass in enumerate([38,34,41,36,38,34,41,33]):
 def hz(m):return 440*2**((m-69)/12)
 for j in [0,7,12]:note(a,k*6+j*.031,hz(bass+j),.063,2.2,3)
for j,n in enumerate([69,72,76,77,76,72,69,65,67,69,62,64,65,64,60,57,69,72,76,81,79,76,74,72,69,65,64,62,60,62,64,61]):
 t=j*1.5+(.48 if j%4==2 else 0)
 note(a,t,hz(n),.086,1.1,90);note(a,t+.38,hz(n),.022,1.31,50)
save('night',a)
