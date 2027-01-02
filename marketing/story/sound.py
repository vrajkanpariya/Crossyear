import numpy as np, json
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
SR=48000; DUR=35.0; N=int(SR*DUR)
L=np.zeros(N); R=np.zeros(N)
rng=np.random.default_rng(7)
def add(sig,t,g=1.0,pan=0.0):
    i=int(t*SR); j=min(N,i+len(sig))
    if i>=N: return
    s=sig[:j-i]*g
    L[i:j]+=s*np.sqrt(0.5*(1-pan)); R[i:j]+=s*np.sqrt(0.5*(1+pan))
def tt(d): return np.arange(int(d*SR))/SR
def env(t,a,d): return np.minimum(1,t/max(a,1e-4))*np.exp(-t/d)
def bp(x,lo,hi): return sosfilt(butter(2,[lo,hi],btype='band',fs=SR,output='sos'),x)
def lp(x,f): return sosfilt(butter(2,f,btype='low',fs=SR,output='sos'),x)

def click():       # crisp trackpad click: tick + soft body
    t=tt(.09); tick=bp(rng.standard_normal(len(t)),2500,7000)*np.exp(-t/.004)*.9
    body=np.sin(2*np.pi*(210-60*t/ .09)*t)*env(t,.001,.025)*.6
    return tick+body
def key():
    t=tt(.05); return bp(rng.standard_normal(len(t)),1800,6000)*np.exp(-t/.006)*.5+np.sin(2*np.pi*520*t)*env(t,.001,.012)*.25
def pop(f):        # bubbly pop with slight pitch drop
    t=tt(.16); ph=2*np.pi*np.cumsum(f*(1+.6*np.exp(-t/.012)))/SR
    return np.sin(ph)*env(t,.002,.045)
def pluck(f,d=.5):
    t=tt(d); return (np.sin(2*np.pi*f*t)+.35*np.sin(2*np.pi*2*f*t)*np.exp(-t/.08))*env(t,.003,d/4)
def bell(f,d=2.2):
    t=tt(d); return (np.sin(2*np.pi*f*t)*np.exp(-t/(d/3))+.45*np.sin(2*np.pi*f*2.76*t)*np.exp(-t/(d/7))+.25*np.sin(2*np.pi*f*5.4*t)*np.exp(-t/(d/14)))*np.minimum(1,t/.004)
def whoosh(d=.7,lo=300,hi=3000):
    t=tt(d); n=rng.standard_normal(len(t)); out=np.zeros_like(n); seg=len(t)//24
    for k in range(24):
        a=k*seg; b=len(t) if k==23 else a+seg
        p=k/23; c=lo*(hi/lo)**np.sin(np.pi*p*.5)
        out[a:b]=bp(n[max(0,a-400):b],c*.7,min(c*1.4,20000))[-(b-a):]
    e=np.sin(np.pi*np.minimum(1,t/d))**2
    return out*e*.5
def swell(d=.5,f0=400,f1=900):  # sheet slide
    t=tt(d); f=f0+(f1-f0)*t/d; return np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/d)**2*.25+whoosh(d,500,2500)*.5

ev=json.load(open('events.json'))
PENT=[523.25,587.33,659.25,783.99,880.0,1046.5,1174.66,1318.5]
# --- music bed: soft pad, Cmaj7 Am7 Fmaj7 G6 ---
chords=[[130.81,196.0,246.94,329.63],[110.0,164.81,196.0,261.63],[87.31,130.81,164.81,220.0],[98.0,146.83,196.0,246.94]]
bar=60/96*4
pad=np.zeros(N); t=np.arange(N)/SR
for k in range(int(DUR/bar)+1):
    c=chords[k%4]; a=int(k*bar*SR); b=min(N,int((k+1)*bar*SR)+int(.6*SR))
    if a>=N: break
    tl=np.arange(b-a)/SR; e=np.minimum(1,tl/.6)*np.minimum(1,np.maximum(0,(bar+.6-tl)/.6))
    for f in c:
        for dt in (-.6,.6):
            pad[a:b]+=np.sin(2*np.pi*f*(1+dt/1200)*tl+rng.random()*6)*e*.035
pad=lp(pad,1400)
# soft plucked arpeggio on eighths, light
arp=np.zeros(N)
for k in range(int(DUR/(bar/8))):
    tk=k*bar/8; c=chords[int(tk//bar)%4]; f=c[[0,2,3,1,2,3,1,2][k%8]]*2
    s=pluck(f,.5); i=int(tk*SR); j=min(N,i+len(s)); arp[i:j]+=s[:j-i]*.04
fade=np.minimum(1,t/1.5)*np.minimum(1,np.maximum(0,(DUR-t)/2.0))
duck=np.ones(N)
bed=(pad+arp)*fade
L+=bed; R+=bed

# --- intro: crosses appear ---
for i,x in enumerate(sorted(ev['intro'])): add(pop(PENT[i%8]*0.5*(1+i/80)),x,.16,pan=((i%12)/11-.5)*.6)
add(bell(523.25,2.4),0.95,.35); add(bell(783.99,2.4),1.1,.25)
# --- scene whooshes ---
for x in [3.45,9.85,14.35,19.35,23.35]: add(whoosh(.7,250,2200),x,.35)
add(whoosh(1.1,200,1800),29.8,.4)
# --- cursor clicks ---
for x in [5.2,8.1,11.35,21.0,24.65,26.05]: add(click(),x-.01,1.3)
# add activity
add(swell(.5,380,760),5.45,.8)
for x in [6.45,6.7,6.95]: add(key(),x,.7)
add(swell(.45,760,380),8.75,.6)
add(pop(660),9.05,.35); add(pluck(880,.6),9.1,.2)   # Gym tab appears
# log today: cross pop + success
add(pop(700),11.62,.55); add(bell(1318.5,1.4),11.66,.28); add(bell(1975.5,1.2),11.82,.2)
add(pop(520),11.85,.2)   # toast
# fill: many small pops rising
for i,x in enumerate(sorted(ev['fill'])):
    f=PENT[(i//6)%8]*(1+ (i%3)*.002)
    add(pop(f*(1+i/400)),x,.15,pan=rng.uniform(-.5,.5))
add(bell(1046.5,1.8),18.7,.25)
# tabs: switch
add(whoosh(.35,800,3500),21.1,.3); add(pluck(659.25,.4),21.15,.18)
# coach: sheet up, sparkle, typing dots, reply, suggestion
add(swell(.5,400,800),24.9,.7)
for i,f in enumerate([1318.5,1567.98,1975.5,2637.0]): add(pluck(f,.35),24.7+i*.06,.12)
add(pop(600),26.45,.35)                       # message sent
for x in np.arange(26.6,27.4,.27): add(pop(900),x,.08)   # typing dots
add(pop(500),27.42,.35); add(pluck(659.25,.5),27.45,.15) # reply
add(pop(780),28.05,.35); add(bell(1046.5,1.5),28.1,.2)  # suggestion card
# outro
add(bell(523.25,3.0),30.35,.45); add(bell(659.25,3.0),30.38,.3); add(bell(783.99,3.0),30.41,.3); add(bell(1046.5,3.0),30.44,.22)
for i in range(4): add(pop(PENT[2+i]),31.45+i*.15,.3)
add(pop(520),32.35,.45); add(bell(1567.98,2.0),32.4,.22)

mix=np.stack([L,R],1)
mix=np.tanh(mix*1.2)/np.tanh(1.2)
mix=mix/np.max(np.abs(mix))*0.89
wavfile.write('sound.wav',SR,(mix*32767).astype(np.int16))
print('ok',mix.shape)
