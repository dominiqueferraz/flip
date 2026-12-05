"""Render Zen scores for the Time book and package the approved Sunday Ink masters. Requires NumPy and ffmpeg with the ebur128 filter."""
from dataclasses import dataclass
from pathlib import Path
import re
import subprocess
import wave

import numpy as np

MUSIC = Path(__file__).resolve().parents[1]
ASSETS = MUSIC.parents[1] / "assets/music"
RATE = 32000
FRAMES = 60 * RATE
TAU = 2 * np.pi
MAJOR = (0, 2, 4, 5, 7, 9, 11)
DORIAN = (0, 2, 3, 5, 7, 9, 10)
MINOR = (0, 2, 3, 5, 7, 8, 10)


@dataclass(frozen=True)
class Score:
    chapter: str
    title: str
    key: int                     # MIDI tonic in the bass register
    scale: tuple
    bars: int                    # one minute, four beats to a bar
    harmony: tuple               # scale degree of each chord
    melody: tuple                # beat, scale steps above chord root, duration
    answer: tuple
    lead: str
    reply: str
    chords: str
    groove: str

    @property
    def file(self):
        return 'zen-' + self.title.lower().replace(' ', '-')


# Each opening states its subject inside one short run. The answers and the
# contrasting middle section also make sense when a longer run resumes there.
SCORES = (
    Score('Sundial', 'Shadow on Bronze', 38, MAJOR, 16, (0,3,5,4,0,5,3,4),
          ((0,4,1.4),(1.75,2,.65),(2.65,0,1.2)), ((.5,2,.7),(1.5,4,.8),(2.8,7,.9)),
          'bronze','silk','bow','shadow'),
    Score('Water Clock', 'Between Drops', 41, DORIAN, 18, (0,3,0,4,6,3),
          ((.25,0,.78),(1.2,4,.45),(1.85,7,1.15)), ((0,6,.7),(1,4,1),(3,2,.6)),
          'drop','flute','felt','drops'),
    Score('Hourglass', 'Grain by Grain', 45, MINOR, 20, (0,5,2,6,3,0,4,4),
          ((0,7,.58),(.75,6,.37),(1.25,4,.72),(2.5,2,1.1)), ((.5,0,1.1),(2,2,.55),(3,4,.8)),
          'glass','felt','haze','sand'),
    Score('Candle Clock', 'As the Wax Falls', 43, MAJOR, 15, (0,5,3,4,0),
          ((0,2,2.2),(2.65,1,.42),(3.23,0,.65)), ((.3,4,1.3),(2.15,5,.58),(3,4,.83)),
          'bow','wood','felt','wax'),
    Score('Incense Clock', 'A Thread of Smoke', 40, DORIAN, 14, (0,3,0,6,3,1,0),
          ((.35,4,2.3),(3.15,6,.65)), ((0,7,1.45),(2,4,1.4)),
          'flute','silk','haze','smoke'),
    Score('Pillar Clock', 'The Cedar Weight', 36, MAJOR, 18, (0,4,5,2,3,4),
          ((0,0,1.25),(1.55,4,.75),(2.75,2,1)), ((0,7,.85),(1.5,4,.7),(2.5,2,1.1)),
          'wood','reed','bow','weight'),

)


def voice(kind, midi, length):
    """Original oscillators. Struck metal and water have non-harmonic partials."""
    release = {'bronze':1.15,'glass':.78,'drop':.52,'haze':.48,'bow':.34,
               'flute':.23,'silk':.45,'felt':.32,'wood':.20,'pan':.19}.get(kind,.085)
    t = np.arange(round((length + release) * RATE)) / RATE
    f = 440 * 2 ** ((midi-69)/12)
    phase = TAU * f * t
    if kind in ('bronze','glass','drop','pan','wood','felt','silk'):
        partials, decay = {
            'bronze':((1,2.02,3.92,5.39),1.35), 'glass':((1,2.71,4.08),.98),
            'drop':((1,2.36,3.01),.67), 'pan':((1,2,2.99,4.12),.37),
            'wood':((1,3,4.02),.43), 'felt':((1,2,3,4),.90),
            'silk':((1,2,3,4,5,6),.70)}[kind]
        if kind == 'drop':
            phase += 2.4 * (1-np.exp(-38*t))
        signal = sum(np.sin(phase*p) * np.exp(-t*(1+i*1.9)/decay) / (1+i*1.4)
                     for i,p in enumerate(partials))
        attack = .007 if kind != 'felt' else .017
    elif kind in ('flute','reed','bow','haze'):
        phase += (.14 if kind=='flute' else .23)*np.sin(TAU*4.7*t)*(1-np.exp(-3*t))
        gains = {'flute':(1,.22,.07),'reed':(1,.14,.55,.09,.23),
                 'bow':(1,.51,.40,.22,.12,.10),'haze':(1,.23,.10)}[kind]
        signal = sum(g*np.sin((i+1)*phase) for i,g in enumerate(gains))
        signal *= .90+.10*np.sin(TAU*.91*t)
        attack = {'flute':.1,'reed':.045,'bow':.16,'haze':.24}[kind]
    else:
        gains = {'brass':(1,.64,.44,.28,.13),'wire':(1,.52,.13,.32,.10),
                 'clav':(1,.11,.67,.48,.17,.22),'organ':(1,.55,.04,.4,.12),
                 'bass':(1,.49,.28,.12)}[kind]
        signal = sum(g*np.sin((i+1)*phase)*np.exp(-t*i*(4 if kind=='clav' else 1.8))
                     for i,g in enumerate(gains))
        signal *= np.exp(-t*(3.2 if kind=='clav' else .56))
        attack = .032 if kind=='brass' else .009
    envelope = (1-np.exp(-3*t/attack)) * np.cos(np.pi/2*np.clip((t-length)/release,0,1))**2
    return signal*envelope


def drum(kind, rng):
    duration = {'kick':.26,'snare':.18,'hat':.076,'tick':.045,'brush':.16,'tom':.28}[kind]
    t = np.arange(round(RATE*duration))/RATE
    noise = rng.normal(0,.4,len(t))
    bright = np.diff(noise,prepend=0)
    if kind=='kick':
        sound=np.sin(TAU*(47*t+1.7*(1-np.exp(-38*t))))*np.exp(-17*t)
    elif kind=='snare':
        sound=(.78*bright+.24*np.sin(TAU*188*t))*np.exp(-21*t)
    elif kind=='tom':
        sound=np.sin(TAU*(86*t+1.2*(1-np.exp(-19*t))))*np.exp(-12*t)
    elif kind=='tick':
        sound=(np.sin(TAU*1018*t)+.36*np.sin(TAU*1530*t))*np.exp(-125*t)
    else:
        sound=bright*np.exp(-t*(68 if kind=='hat' else 27))
    return sound*np.minimum(1,t/.0025)*np.minimum(1,(duration-t)/.014)


def arrange(score):
    samples = np.zeros((FRAMES,2))
    beat = 60/(score.bars*4)
    rng = np.random.default_rng(sum(map(ord,score.file)))

    def mix(sound, at, gain, pan):
        frame = round(at*RATE) % FRAMES
        stereo = (sound*gain)[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])
        count = min(len(stereo),FRAMES-frame)
        samples[frame:frame+count] += stereo[:count]
        samples[:len(stereo)-count] += stereo[count:]

    def pitch(degree):
        octave, step = divmod(degree,7)
        return score.key+score.scale[step]+12*octave

    kit = {kind:drum(kind,rng) for kind in ('kick','snare','hat','tick','brush','tom')}
    for bar in range(score.bars):
        phrase = 0 if bar == score.bars-1 else bar
        chord = score.harmony[phrase%len(score.harmony)]
        middle = score.bars*.39 <= phrase < score.bars*.66
        answer = phrase%4 in (1,3)
        start = bar*4*beat

        def note(kind, degree, offset, duration, gain, pan=0):
            mix(voice(kind,pitch(degree),duration*beat),start+offset*beat,gain,pan)

        def hit(kind, offset, gain, pan=0):
            mix(kit[kind],start+offset*beat,gain,pan)

        melody = score.answer if answer else score.melody
        for index,(on,degree,hold) in enumerate(melody):
            instrument = score.reply if middle or (answer and phrase%4==3) else score.lead
            note(instrument,14+chord+degree,on,hold,.26,
                 .12 if answer else -.16)
        long_breath = score.groove in ('smoke','weight')
        bass_voice = 'bow' if long_breath or score.groove=='wax' else 'felt'
        note(bass_voice,chord,0,3.95 if long_breath else 3.3,.18,-.08)
        for i,interval in enumerate((4,7,9)):
            note(score.chords,7+chord+interval,.10+i*.16,2.7-i*.12,.072,.27-i*.21)
        # The measuring action forms part of the accompaniment.
        marks = {'shadow':(.0,2.5),'drops':(.5,2.17,3.62),'sand':(.5,1,1.5,2.5,3.5),
                 'wax':(2.85,), 'smoke':(.0,), 'weight':(0,1,2,3)}[score.groove]
        for i,on in enumerate(marks):
            if score.groove in ('wax','weight'):
                hit('tick',on,.054 if i%2==0 else .036,.28*(-1)**i)
            elif score.groove=='sand':
                hit('brush',on,.035,.3*(-1)**i)
            else:
                note('drop' if score.groove=='drops' else 'silk',
                     7+chord+(0,4,2)[i%3],on,.35,.09,.34*(-1)**i)
        if middle or phrase%4==2:
            note(score.lead if middle else score.reply,7+chord+4,1.3,1.3,.12,.28)
            note(score.reply,7+chord+7,3.1,.63,.10,.22)
    # Circular early reflections carry natural releases through the loop.
    dry=samples.copy()
    for delay,level in ((.047,.11),(.113,.075),(.207,.046)):
        samples+=np.roll(dry[:,::-1],round(delay*RATE),axis=0)*level
    return np.tanh(samples*1.2)


def write_wav(path,pcm):
    with wave.open(str(path),'wb') as out:
        out.setparams((2,2,RATE,0,'NONE','not compressed'))
        out.writeframes(pcm.tobytes())


def master(file, zen, samples):
    path = ASSETS/(file+'.wav')
    write_wav(path,np.rint(samples*32767).astype('<i2'))
    report = subprocess.run(['ffmpeg','-nostats','-i',str(path),'-af','ebur128=peak=true',
                             '-f','null','-'],capture_output=True,text=True,check=True).stderr.split('Summary:')[-1]
    loudness=float(re.search(r'I:\s*([-.\d]+) LUFS',report)[1])
    peak=float(re.search(r'Peak:\s*([-.\d]+) dBFS',report)[1])
    gain=min((-19.5 if zen else -17)-loudness,-2-peak)
    pcm=np.rint(samples*(32767*10**(gain/20))).astype('<i2')
    write_wav(path,pcm)
    write_join(file, pcm)
    print(file,round(loudness+gain,1),'LUFS',round(peak+gain,1),'dBTP',flush=True)


def render(score):
    master(score.file, True, arrange(score))


def write_join(name, pcm):
    seconds = 5 * RATE
    join = np.concatenate((pcm[-seconds:], pcm[:seconds])).tobytes()
    destination = MUSIC / 'joins' / (name + '.flac')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(RATE),
                    '-ac', '2', '-i', 'pipe:0', str(destination)], input=join, check=True)


def pack_press_time(master):
    raw = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(master),
                                   '-ar', str(RATE), '-ac', '2', '-f', 's16le', '-'])
    pcm = np.frombuffer(raw, dtype='<i2').reshape(-1, 2)
    if len(pcm) != FRAMES:
        raise ValueError(f'{master.name} must contain one minute of music')
    write_wav(ASSETS / (master.stem + '.wav'), np.tile(pcm, (2, 1)))
    write_join(master.stem, pcm)


if __name__=='__main__':
    for composition in SCORES:
        render(composition)
    for source in sorted((MUSIC / 'timed' / 'masters').glob('*.flac')):
        pack_press_time(source)
