"""Original electronics for the Challenge book. Run with NumPy and ffmpeg to render the twelve loops."""
from functools import lru_cache
from pathlib import Path
import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from timed.render import FRAMES, RATE, master

from zen import (a_line_of_blue, arms_of_violet, at_the_limb, last_light_around,
                 light_through_lace, two_tails)

TAU = 2*np.pi


def edges(t, duration, attack, release):
    return (np.sin(np.pi/2*np.minimum(t/min(attack,duration*.4),1))**2 *
            np.sin(np.pi/2*np.clip((duration-t)/min(release,duration*.52),0,1))**2)


@lru_cache(maxsize=240)
def synth(kind, midi, frames, slide=0, color=1.0):
    """Band-limited oscillator banks and FM pairs; the gate includes the release."""
    t = np.arange(frames)/RATE
    duration = (frames-1)/RATE
    freq = 440*2**(midi/12-69/12)
    # The glide reaches its destination within the note, including very short gates.
    ramp = np.minimum(t/min(duration*.54,.24),1)
    bend = slide*(1-ramp)**2
    phase = TAU*np.cumsum(freq*2**(bend/12))/RATE
    sin = np.sin
    if kind in ('acid','amp','razor','reed'):
        count = min(34, int(RATE*.43/(freq*2**(max(slide,0)/12))))
        result = np.zeros_like(t)
        if kind=='acid':
            cutoff = 1.8+color*15*np.exp(-t/(.046+duration*.16))
        elif kind=='amp':
            cutoff = 6+color*12*np.exp(-5*t)
        elif kind=='razor':
            cutoff = 5+color*14*(.5+.5*np.cos(TAU*2.3*t))
        else:
            cutoff = 2+color*7*np.sin(np.pi*t/duration)**2
        for n in range(1,count+1):
            weight = 1/(1+(n/cutoff)**4)
            if kind=='acid':
                weight += 1.45*np.exp(-((n-cutoff)/(1+cutoff*.19))**2)
            if kind=='amp':
                weight *= np.cos(n*.41)*(.45+.55*np.cos(n*.22))
            if kind=='reed' and n%2==0:
                weight *= .12
            result += sin(n*phase)*weight/n
        if kind=='amp':
            result = np.tanh(3.8*result+.14)-np.tanh(.14)
        elif kind=='razor':
            result = np.tanh(2.1*(result+.4*sin(phase*1.004)))
        else:
            result = np.tanh(1.45*result)
        attack,release=(.0028,.018) if kind!='reed' else (.12,.24)
    elif kind in ('fm','chip','ping','spring','keys'):
        ratio,index,decay = {
            'fm':(2,3.8,.14),'chip':(3,2.0,.053),'ping':(2,.85,.35),
            'spring':(2.99,1.45,.65),'keys':(1,.56,.58)}[kind]
        result = sin(phase+color*index*np.exp(-t/decay)*sin(phase*ratio))
        if kind=='chip':
            result = np.round(12*np.tanh(1.75*result))/12
        result *= np.exp(-t/({'fm':.48,'chip':.29,'ping':1.3,'spring':2.8,'keys':1.2}[kind]))
        attack,release=(.005,.09) if kind not in ('spring','keys') else (.028,.36)
    elif kind in ('vapor','ribbon','undertow','bloom'):
        if kind=='vapor':
            result = (sin(phase+.18*sin(phase*2))+.25*sin(phase*2.003)+
                      .21*sin(phase*.998)+.09*sin(phase*4.001))
            result *= .82+.18*sin(TAU*.71*t)
        elif kind=='ribbon':
            vibrato = .23*sin(TAU*4*t)*np.minimum(t/.65,1)
            result = sin(phase+vibrato+.40*sin(phase*2+vibrato))
        elif kind=='undertow':
            result = .77*sin(phase)+.23*sin(phase*2+.18*sin(phase))
        else:
            result = np.tanh(1.8*(sin(phase)+.36*sin(phase*2)+.12*sin(phase*4)))
            result *= (.19+.81*np.sin(np.pi*.5*t/duration)**2)
        attack,release={'vapor':(.24,.38),'ribbon':(.14,.24),'undertow':(.11,.23),
                        'bloom':(.44,.39)}[kind]
    elif kind in ('sub','reese','rubber','pluck'):
        if kind=='reese':
            # The detuned upper component leaves the fundamental centered.
            result = .63*sin(phase)+.48*np.tanh(2.7*(sin(2*phase)+sin(2.008*phase)))
        elif kind=='rubber':
            result = sin(phase+1.5*np.exp(-t/.074)*sin(phase))
        elif kind=='pluck':
            result = (sin(phase)+.35*sin(phase*2)+.19*sin(phase*4))*np.exp(-t/.41)
        else:
            result = .83*sin(phase)+.23*sin(phase*2)
        attack,release=(.008,.06) if kind!='pluck' else (.012,.13)
    else:
        raise ValueError(kind)
    return result*edges(t,duration,attack,release)


@lru_cache(maxsize=100)
def percussion(kind, variant=0):
    rng = np.random.default_rng(113+variant*127+sum(map(ord,kind)))
    length = {'kick':.24,'slam':.28,'snare':.18,'ghost':.11,'hat':.074,'open':.20,
              'rim':.12,'metal':.26,'grain':.037,'tom':.25}[kind]
    t = np.arange(round(length*RATE))/RATE
    n = rng.standard_normal(len(t))
    air = np.diff(n,prepend=n[0])*.44
    if kind in ('kick','slam','tom'):
        low = {'kick':48,'slam':43,'tom':92}[kind]*(1+.018*variant)
        x = np.sin(TAU*(low*t+2.4*(1-np.exp(-t*38))))*np.exp(-t*16)
        if kind=='slam':
            x = np.tanh(2.1*(x+.18*n*np.exp(-t*90)))
    elif kind in ('snare','ghost'):
        body = np.sin(TAU*(178+variant*7)*t)*np.exp(-t*31)
        x = (.89*body + air*.90*np.exp(-t*(24 if kind=='snare' else 40)))
        x = np.tanh(x*1.45)
    elif kind=='rim':
        x = (.55*np.sin(TAU*537*t)+.55*np.sin(TAU*799*t)+.17*air)*np.exp(-50*t)
    elif kind=='metal':
        x = (np.sin(TAU*307*t+2*np.sin(TAU*837*t))+.23*air)*np.exp(-19*t)
    else:
        x = air*np.exp(-t*({'hat':65,'open':19,'grain':120}[kind]))
    return x*edges(t,t[-1],.0018,.012)


class Mix:
    def __init__(self, bpm):
        self.beat = 60/bpm
        self.bus = np.zeros((FRAMES,2))

    def sound(self, at, sound, volume, pan=0):
        at = round(at*self.beat*RATE)%FRAMES
        stereo = (sound*volume)[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])
        n = min(len(sound),FRAMES-at)
        self.bus[at:at+n] += stereo[:n]
        self.bus[:len(sound)-n] += stereo[n:]

    def note(self, kind, at, pitch, beats, volume, pan=0, slide=0, color=1):
        frames = round(beats*self.beat*RATE)
        self.sound(at,synth(kind,pitch,frames,slide,color),volume,pan)

    def line(self, kind, at, tonic, events, volume, pan=0, color=1):
        for on,degree,length in events:
            self.note(kind,at+on,tonic+degree,length,volume,pan,color=color)

    def hit(self, kind, at, volume, pan=0, variant=0):
        self.sound(at,percussion(kind,variant),volume,pan)

    def dyad(self, kind, at, pitch, interval, length, volume, width):
        self.note(kind,at,pitch,length,volume,-width)
        self.note(kind,at,pitch+interval,length,volume*.76,width)

    def finish(self):
        # Remove DC before the soft bus limiter. A circular filter also
        # removes the biased drive's subsonic component at the loop join.
        freq = np.fft.rfftfreq(FRAMES,1/RATE)
        highpass = 1-np.exp(-(freq/17)**2)
        clean = np.fft.irfft(np.fft.rfft(self.bus,axis=0)*highpass[:,None],n=FRAMES,axis=0)
        return np.tanh(clean*1.17)


def drumline(m,t,kind,events,gain,pan=0):
    for i,on in enumerate(events):
        m.hit(kind,t+on,gain*(1 if i==0 else .84),pan,i%3)


def charge_sign(m):
    # A short, choked amp riff punches holes in a lopsided big beat. At the
    # middle cut only the bass and snare answer; the final refrain doubles wide.
    riffs = (
        ((0,0,.38),(.75,0,.20),(1.5,7,.29),(2.25,3,.35),(3.5,0,.31)),
        ((.25,0,.27),(1,7,.39),(1.75,10,.19),(2.5,7,.22),(3,3,.55)),
        ((0,12,.40),(.75,7,.20),(1.25,3,.45),(2.75,0,.28),(3.25,7,.49)),
        ((0,3,.63),(1,0,.31),(1.75,7,.32),(2.5,6,.20),(2.75,7,.34)))
    for bar in range(40):
        t=bar*4
        root=(40,40,43,40,45,45,43,40)[bar%8]
        cut=15<=bar<21
        riff=riffs[(bar+int(bar>=28))%4]
        for j,(on,n,gate) in enumerate(riff):
            m.note('rubber',t+on,root+n%12,gate+.07,.41)
            if not cut or j==0:
                m.dyad('amp',t+on,root+12+n,7,gate,.26 if bar<28 else .30,.37)
        drumline(m,t,'slam',(0,1.5,2.75) if bar%2==0 else (0,.75,2.5),.62)
        drumline(m,t,'snare',(1,3) if bar%4!=3 else (1,),.43,-.06)
        if not cut:
            drumline(m,t,'hat',(.5,1.25,1.75,2.5,3.5),.145,.37)
        if bar%4==2:
            m.line('fm',t,root+24,((.5,12,.31),(1.25,10,.2),(1.55,7,.26),(2.75,3,.51)),.21,.32)
        if bar%4==3:
            for j,on in enumerate((3,3.5,3.75)):
                m.hit('snare',t+on,.18+.075*j,.21-j*.13,j)
    m.note('reese',159.8,40,.52,.19)


def one_more_turn(m):
    # One acid circuit in seven eighths. Slides and moving resonance carry
    # the tune; a metallic two-step ticks across the odd-length measures.
    figures=(
        ((0,0,.64,0),(.75,12,.44,-12),(1.25,10,.34,2),(1.75,7,.69,3),(2.75,3,.43,4),(3.25,0,.22,3)),
        ((0,0,.35,0),(.5,7,.65,-7),(1.25,15,.39,-3),(2,12,.68,3),(3,7,.42,5)),
        ((.25,12,.47,0),(.75,7,.43,5),(1.25,3,.68,4),(2.25,10,.35,-3),(2.75,7,.69,3)),
        ((0,3,.66,0),(.75,0,.4,3),(1.25,7,.65,-7),(2.25,6,.20,0),(2.5,7,.25,-1),(3,0,.48,7)))
    for bar in range(48):
        t=bar*3.5;root=(43,43,38,43,46,46,41,43)[bar%8]
        stripped=20<=bar<27
        for j,(on,n,gate,glide) in enumerate(figures[(bar+(bar>=32))%4]):
            resonance=.40+1.05*(.5+.5*np.sin(TAU*(bar/12+j*.12)))
            m.note('acid',t+on,root+n,gate,.46, -.10 if bar%2 else .10,
                   slide=glide,color=resonance)
        drumline(m,t,'kick',(0,1.5,2.5) if not stripped else (0,2.5),.55)
        drumline(m,t,'rim',(1,2.75),.31,.20)
        if not stripped:
            drumline(m,t,'hat',(.5,1.25,1.75,2.25,3.25),.17,-.35)
        if stripped:
            m.line('ping',t,root+24,((.37,7,.65),(1.62,3,.68),(2.84,0,.54)),.17,.49)
        if bar%4==1:
            m.note('fm',t+1.85,root+26,.19,.15,.38)
            m.note('fm',t+2.13,root+27,.33,.175,.38)
        if bar%4==3:
            drumline(m,t,'open',(2.25,3.20),.18,.28)
    m.note('sub',167.75,43,.69,.19)


def break_tape(m):
    """Record two original drum bars, ready for chopping at eighth-note boundaries."""
    sec=m.beat
    data=np.zeros(round(8*sec*RATE))
    def strike(at,kind,gain,variant=0):
        i=round(at*sec*RATE)
        hit=percussion(kind,variant)
        n=min(len(hit),len(data)-i)
        data[i:i+n]+=gain*hit[:n]
    for on in (0,1.5,2.75,4,4.75,6.5):strike(on,'kick',.78)
    for on in (1,3,5,7):strike(on,'snare',.73,int(on)%3)
    for on in (.85,2.38,3.65,5.75,6.2,7.73):strike(on,'ghost',.27)
    for j in range(16):strike(j*.5+.025,'hat' if j%4!=3 else 'open',.22 if j%2 else .12)
    return np.tanh(1.8*data)


def scatter_plot(m):
    tape=break_tape(m)
    # Reorder actual pieces of the drum recording rather than retriggering
    # all the drums. Signed slice numbers play that eighth backwards.
    orders=((1,2,3,4,5,6,7,8),(9,10,3,12,13,6,15,16),
            (1,4,11,4,5,-6,15,8),(9,10,3,-4,13,14,-15,3))
    for bar in range(44):
        t=bar*4;root=(37,37,44,39,40,40,44,37)[bar%8]
        half=16<=bar<24
        for j,slice_id in enumerate(orders[(bar+(bar>=32))%4]):
            if half and j%2:continue
            base=(abs(slice_id)-1)*.5
            clip=tape[round(base*m.beat*RATE):round((base+.5)*m.beat*RATE)]
            if slice_id<0:clip=clip[::-1]
            if half:
                clip=np.interp(np.arange(len(clip)*2)/2,np.arange(len(clip)),clip)
            repeats=3 if bar%8==7 and j>=6 else 1
            for r in range(repeats):
                seg=clip[:len(clip)//repeats]
                time=np.arange(len(seg))/RATE
                m.sound(t+j*.5+r*.5/repeats,seg*edges(time,time[-1],.0015,.005),
                        .69-.08*r,((j%3)-1)*.12)
        m.note('reese',t,root,1.55,.39,slide=7 if bar%4==2 else 0)
        m.note('reese',t+2.05,root+(7 if bar%2 else 0),1.42,.33,slide=-5 if bar%2 else 0)
        darts=(((.25,19,.18),(1.25,12,.33),(2.75,15,.22),(3.15,14,.16),(3.42,15,.29)),
               ((0,12,.48),(.85,7,.19),(1.85,10,.31),(3,7,.68)))
        m.line('chip' if not half else 'reed',t,root+12,darts[bar%2],.205,-.31)
    m.note('sub',175.83,37,.55,.18)


def ring_of_light(m):
    # Half-time pressure, hollow FM replies and a sharply gated metal room.
    # At the second drop the drums double their pace while the sub stays put.
    for bar in range(37):
        t=bar*4;root=(42,42,47,42,40,40,45,42)[bar%8]
        double=20<=bar<28
        m.note('sub',t,root-5 if bar%8==6 else root,1.63,.52,slide=-5)
        m.note('sub',t+2.55,root,.92,.38,slide=7)
        drumline(m,t,'slam',(0,2.75) if bar%2 else (0,1.75,3.25),.63)
        drumline(m,t,'snare',(1,3) if double else (2,),.52)
        drumline(m,t,'hat',(.37,.75,1.37,2.37,3.37) if double else (.75,2.75),.14,.48)
        call=(((.38,0,.56),(1.13,12,.23),(1.50,7,.36)),
              ((.13,7,.30),(.63,10,.43),(1.38,12,.49)))
        m.line('fm',t,root+19,call[bar%2],.28,-.29,color=1.55)
        for j,(on,n) in enumerate(((2.23,0),(2.68,7),(3.12,12))):
            m.note('ping',t+on,root+24+n,.35,.23-j*.045,.52-j*.13)
        if bar%4==3:
            for j in range(3):
                m.hit('metal',t+3.25+j*.23,.19-j*.038,-.45+.39*j)
    m.note('ping',147.68,54,.85,.18,.27)


def across_the_array(m):
    # Five eighths answered by seven. The stereo voices hocket a single
    # phrase; the far side becomes the caller during the exposed middle.
    a=((0,0,.31),(.5,7,.30),(1,12,.17),(1.3,10,.20),(1.75,7,.50),
       (2.5,3,.36),(3.25,0,.36),(3.75,7,.20),(4.25,15,.32),(5,12,.47))
    b=((.25,12,.36),(.85,7,.26),(1.25,3,.40),(2,0,.30),
       (2.75,10,.32),(3.25,7,.37),(4,3,.38),(4.63,2,.20),(4.90,3,.23),(5.5,0,.31))
    for pair in range(26):
        t=pair*6;root=(39,44,46,39,42,44,46,39)[pair%8]
        for j,(on,n,gate) in enumerate(a if pair%2==0 else b):
            left=(j+(9<=pair<16))%2==0
            m.note('chip' if left else 'fm',t+on,root+19+n,gate,.275,
                   -.51 if left else .51,color=.62 if left else 1.38)
        for j,(on,n) in enumerate(((0,0),(1.5,7),(2.5,0),(4,3),(5.25,7))):
            m.note('rubber',t+on,root+n,.48,.39,slide=-7 if j==3 else 0)
        drumline(m,t,'kick',(0,1.5,2.5,4.25),.56)
        drumline(m,t,'rim',(1,3.5,5.5),.40,-.22)
        if pair not in (10,11,12,13):
            drumline(m,t,'hat',(.5,1.25,2,3,3.75,4.75,5.25),.15,.27)
        if pair%3==2:
            drumline(m,t,'tom',(4.88,5.38,5.75),.27)
    m.note('rubber',155.72,39,.62,.18)


def inside_the_barrel(m):
    # A machine march in alternating four and three. Gated saw chords leave
    # long spaces against the motor bass; the middle passage drops the snare.
    for pair in range(23):
        t=pair*7;root=(38,38,41,36,38,43,41,38)[pair%8]
        build=8<=pair<14
        for j,on in enumerate((0,.5,1.5,2,3,3.5,4,4.75,5.5,6.25)):
            gate=.21 if j%3 else .37
            m.note('reese' if build else 'amp',t+on,root+(12 if j in (5,8) else 0),
                   gate,.37,slide=-5 if build and j==6 else 0)
        for j,on in enumerate((.75,2.5,4.25,6)):
            length=(.39,.76,.52,.35)[j]
            m.dyad('razor',t+on,root+12+(7 if j==2 else 0),7,length,
                   .16 if build else .225,.43)
        drumline(m,t,'slam',(0,1.5,3,4,5.5,6.5),.64)
        drumline(m,t,'tom',(1,2.75,4.5,6),.31,-.12)
        if not build:
            drumline(m,t,'snare',(1,3,5),.45)
            drumline(m,t,'open',(.5,2.5,4.5,6.5),.14,.35)
        melody=(((0,12,.60),(1,10,.36),(1.75,7,.62),(3,3,.49),(4,7,.70),(5.25,6,.22),(5.5,7,.62)),
                ((.25,7,.63),(1.5,3,.48),(2.25,0,.80),(4.25,12,.48),(5,15,.37),(5.75,12,.75)))
        m.line('reed' if build else 'acid',t,root+19,melody[pair%2],.195,.22,color=.69)
    m.note('reese',160.70,38,.66,.18)


# The tempos make the written forms exactly one minute.
SCORES = (
    ('Light Through Lace',True,72,light_through_lace),
    ('Charge Sign',False,160,charge_sign),
    ('At the Limb',True,80,at_the_limb),
    ('One More Turn',False,168,one_more_turn),
    ('Two Tails',True,84,two_tails),
    ('Scatter Plot',False,176,scatter_plot),
    ('A Line of Blue',True,64,a_line_of_blue),
    ('Ring of Light',False,148,ring_of_light),
    ('Arms of Violet',True,96,arms_of_violet),
    ('Across the Array',False,156,across_the_array),
    ('Last Light Around',True,64,last_light_around),
    ('Inside the Barrel',False,161,inside_the_barrel),
)


if __name__=='__main__':
    for title,zen,bpm,compose in SCORES:
        mix=Mix(bpm)
        compose(mix)
        filename=('zen-' if zen else 'sunday-ink-')+title.lower().replace(' ','-')
        master(filename,zen,mix.finish())
        synth.cache_clear()
