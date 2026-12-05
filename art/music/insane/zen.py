"""Six chamber-electronic scores. Times are in quarter notes; pitches are MIDI."""
from functools import lru_cache
import numpy as np
from timed.render import RATE

TAU = 2 * np.pi


@lru_cache(maxsize=144)
def instrument(name, pitch, frames, bend):
    t = np.arange(frames) / RATE
    hz = 440 * 2 ** ((pitch - 69) / 12)
    wobble = {'bow': .11, 'choir': .085, 'wire': .038, 'glass': .018}.get(name, .012)
    cents = wobble * np.sin(TAU * (4.1 + pitch % 5 * .18) * t) * (1 - np.exp(-4*t))
    phase = TAU * np.cumsum(hz * 2 ** ((bend*np.exp(-9*t) + cents)/12)) / RATE
    length = t[-1]
    if name in ('wire', 'glass', 'wood', 'tines'):
        modes, levels, decays = {
            'wire': ((1, 2.001, 3.006, 4.014, 6.025), (1,.50,.21,.15,.12), (1.7,.96,.72,.38,.19)),
            'glass': ((1, 2.71, 4.09, 5.77), (1,.30,.24,.10), (1.2,.52,.24,.15)),
            'wood': ((1, 3.98, 8.99), (1,.59,.22), (.30,.09,.038)),
            'tines': ((1, 2, 3.01, 6.98), (1,.28,.18,.15), (2.1,.73,.43,.21)),
        }[name]
        wave = sum(level*np.sin(ratio*phase)*np.exp(-t/decay)
                   for ratio, level, decay in zip(modes, levels, decays) if hz*ratio < .45*RATE)
        if name == 'tines':
            wave *= .88 + .12*np.cos(TAU*3.7*t)
        attack, release = (.004, .12) if name != 'wire' else (.013, .23)
    elif name == 'choir':
        # Two vowel shapes share a glottal source. Each singer changes vowel
        # through the note; the formants stay in place as the melody moves.
        openness = np.sin(np.pi*t/length)**2
        wave = np.zeros_like(t)
        for n in range(1, min(36, int(4500/hz))+1):
            f = n*hz
            oo = np.exp(-((f-390)/145)**2) + .62*np.exp(-((f-880)/200)**2)
            ah = np.exp(-((f-700)/220)**2) + .60*np.exp(-((f-1190)/230)**2)
            throat = (.26/n + (oo*(1-openness) + ah*openness)/np.sqrt(n))
            wave += throat * (np.sin(n*phase) + .32*np.sin(n*phase*1.0028+.32*n))
        wave *= .70
        attack, release = .28, .31
    elif name == 'bow':
        drive = sum(np.sin(n*phase) * np.cos(.49*n)/n
                    for n in range(1, min(17, int(5800/hz))+1))
        wave = .88*np.tanh(2.6*drive) + .12*np.sin(phase*2.002)
        attack, release = .09, .18
    elif name == 'poly':
        wave = sum((np.sin(n*phase) + .52*np.sin(n*phase*1.004+.25*n)) *
                   np.exp(-n*(.14+.35*(1-np.exp(-2*t))))/n
                   for n in range(1, min(14, int(5000/hz))+1))
        attack, release = .055, .19
    elif name == 'cane':
        # Chalumeau register: an odd-harmonic bore plus filtered breath.
        air = np.random.default_rng(pitch).standard_normal(frames)
        air = np.convolve(air, np.ones(9)/3, mode='same')
        wave = (np.sin(phase) + .46*np.sin(3*phase) + .24*np.sin(5*phase)
                + .095*np.sin(7*phase) + .035*air*(1+.4*np.sin(phase)))
        wave *= .77 + .23*np.sin(np.pi*t/length)
        attack, release = .072, .13
    elif name == 'bridge':
        # A plucked string grazing its bridge. The buzz dies before the pitch.
        pluck = np.sin(phase) + .52*np.sin(2*phase) + .24*np.sin(3*phase)
        rattle = np.tanh(5*(pluck-.36)) + np.tanh(5*.36)
        wave = .73*pluck*np.exp(-t/.66) + .30*rattle*np.exp(-t/.13)
        attack, release = .003, .14
    elif name == 'backglass':
        modes = ((1,.85),(2.02,.25),(3.97,.19),(5.31,.10))
        wave = sum(gain*np.sin(ratio*phase) for ratio,gain in modes)
        wave *= np.exp((t-length)/max(.09,length*.26))
        attack, release = .075, .045
    elif name == 'mute':
        # A narrow bell resonance; pressure opens the harmonics after the lip attack.
        pressure = 1-np.exp(-t/.091)
        wave = np.zeros_like(t)
        for n in range(1,min(22,int(5500/hz))+1):
            bell = np.exp(-((n*hz-1540)/470)**2)
            wave += (.62/n + pressure*.49*bell/np.sqrt(n))*np.sin(n*phase)
        wave *= .87+.13*np.sin(np.pi*t/length)
        attack, release = .048, .11
    elif name == 'rotor':
        rotor = TAU*3.45*t
        wave = (.67*np.sin(phase+.17*np.sin(rotor)) + .29*np.sin(2*phase)
                + .28*np.sin(3*phase+.34*np.sin(rotor)) + .15*np.sin(4*phase))
        wave *= .78+.22*np.cos(rotor)
        attack, release = .018, .065
    elif name == 'slidebass':
        # A stopped fretless string with the upper harmonics blooming into the note.
        wave = (.82*np.sin(phase)+.42*np.sin(2*phase)
                + .34*np.sin(3*phase)*(1-np.exp(-t/.085))*np.exp(-t/.65)
                + .13*np.sin(4*phase))
        wave *= np.exp(-t/1.6)
        attack, release = .027, .095
    elif name == 'clay':
        wave = (np.sin(phase+2.3*(1-np.exp(-38*t)))*np.exp(-t/.20)
                + .44*np.sin(2.65*phase)*np.exp(-t/.065)
                + .22*np.sin(4.22*phase)*np.exp(-t/.023))
        attack, release = .0028, .051
    elif name == 'mouth':
        # Stagger the little vowel grains and scan from EE to AH. They remain
        # pitch synchronous, so a note can answer a slide without masking its attack.
        wave = np.zeros_like(t)
        aperture = np.sin(np.pi*t/length)**2
        for n in range(1,min(26,int(4200/hz))+1):
            f=n*hz
            first = np.exp(-((f-(320+340*aperture))/115)**2)
            second = np.exp(-((f-(2150-950*aperture))/240)**2)
            wave += (.34/n + (first+.68*second)/np.sqrt(n))*np.sin(n*phase)
        wave *= .52+.48*np.cos(TAU*(10*t+2*t*t))**2
        attack, release = .017, .065
    else:
        raise ValueError(name)
    attack = min(attack, length*.3)
    release = min(release, length*.44)
    return wave * np.sin(np.minimum(t/attack, 1)*np.pi/2)**2 * np.sin(
        np.clip((length-t)/release,0,1)*np.pi/2)**2


def play(m, voice, at, pitch, duration, level, pan=0, bend=0):
    frames = round(duration*m.beat*RATE)
    m.sound(at, instrument(voice, pitch, frames, bend), level, pan)


def phrase(m, voice, at, notes, level, pan=0):
    for start, pitch, duration in notes:
        play(m, voice, at+start, pitch, duration, level, pan)


def light_through_lace(m):
    # One six-beat breath per line. The bent bridge answers the low reed.
    # Reversed glass peaks at the hand-off; only the answering chirps use delay.
    lines = (
        (38,(54,57,62),(66,64,62)), (35,(54,50,47),(62,66,69)),
        (43,(55,59,57),(67,71,69)), (45,(57,52,61),(69,64,73)),
        (42,(54,57,61),(69,73,76)), (40,(55,52,59),(71,67,64)),
        (43,(59,55,50),(74,71,67)), (45,(57,61,64),(76,73,69)),
        (35,(59,54,50),(74,69,66)), (43,(55,59,62),(71,74,67)),
        (45,(62,61,57),(74,73,69)), (38,(57,54,50),(69,66,62)))
    for i,(root,reed,high) in enumerate(lines):
        t=6*i
        middle=4<=i<8
        m.note('undertow',t,root,2.48 if middle else 4.02,.18)
        if middle:
            for j,on in enumerate((0,.72,1.5,2.25,3.75,4.85)):
                play(m,'bridge',t+on,high[(0,1,0,2,1,2)[j]],.82,.36,-.32,1.6 if j==3 else 0)
            phrase(m,'cane',t,((2.52,reed[0],1.10),(4,reed[2],1.72)),.26,.16)
        else:
            for j,(on,g) in enumerate(((0,1.89),(2.18,.61),(3.03,1.46))):
                play(m,'cane',t+on,reed[j],g,.34,.12,-.58 if j==0 else 0)
            for j,on in enumerate((.72,2.84,4.48,5.12)):
                play(m,'bridge',t+on,high[(0,2,1,2)[j]],(.9,.62,.61,.85)[j],
                     .30,-.43,1.7 if j==2 else 0)
        # A third player comes in backwards: the peak, then silence, then a reply.
        if i in (0,2,3,5,7,8,10,11):
            play(m,'backglass',t+2.91,high[1],1.49,.24,.52)
        if i in (1,3,6,8,9,11):
            for on,n in ((4.45,high[0]),(5.16,high[2])):
                m.note('chip',t+on,n+12,.24,.16,.40,color=.47)
                m.note('chip',t+on+.34,n+12,.17,.054,-.43,color=.4)


def at_the_limb(m):
    # Offbeat rotary organ and palm-sized drum hits frame a muted horn.
    # In the eclipse the horn gives its last three notes to an acid bass.
    bars = (
        (38,(53,57,64)),(43,(53,59,62)),(36,(52,55,62)),(41,(52,57,60)),
        (38,(53,57,60)),(43,(53,59,64)),(45,(52,55,60)),(45,(52,57,61)),
        (41,(53,57,60)),(43,(53,59,62)),(40,(52,55,59)),(45,(52,57,60)),
        (38,(53,57,60)),(43,(53,59,62)),(36,(52,55,59)),(45,(52,57,61)),
        (38,(53,57,64)),(41,(53,57,60)),(45,(52,55,62)),(45,(52,55,61)))
    horn = (
        ((0,69,.84),(.91,72,.41),(1.49,74,1.34)), ((.66,71,.75),(1.66,69,.41),(2.34,67,1.44)),
        ((.34,67,.43),(1,71,.83),(2.16,74,.48),(2.83,72,.91)), ((.66,69,1.25),(2.51,65,1.08)),
        ((0,65,.52),(.83,69,.92),(2.25,72,1.27)), ((.33,71,.48),(1,74,1.1),(2.66,69,.84)),
        ((.66,72,.85),(1.67,71,.51),(2.51,69,1.21)), ((0,69,.98),(1.5,64,.43),(2.16,61,1.25)))
    for bar,(root,chord) in enumerate(bars):
        t=4*bar
        shadow=8<=bar<14
        # Organ stabs have a single tape return across the room.
        stabs=((1.42,.6),(3.30,.57)) if bar%2==0 else ((.49,.4),(2.50,.7))
        for on,g in stabs[:1] if shadow else stabs:
            for j,n in enumerate(chord):
                play(m,'rotor',t+on+.009*j,n,g,.19,-.41+.075*j)
                play(m,'rotor',t+on+.73,n,.45,.061,.56)
        if shadow:
            for j,on in enumerate((0,.67,1.33,2.32,3.16)):
                n=(chord[2]-12,chord[1]-12,root,chord[0]-12,root)[j]
                m.note('acid',t+on,n,(.54,.55,.80,.65,.71)[j],.36,.03,
                       slide=3 if j==2 else 0,color=.45 if j%2 else .74)
        else:
            m.note('sub',t+.06,root,1.32,.30)
            m.note('rubber',t+2.36,root+(7 if bar%2 else 0),.95,.24)
            line=horn[bar%8]
            if bar>=14:
                line=(((.25,67,1.25),(2,64,1.58)), ((0,69,.9),(1.66,64,.44),(2.45,61,1.19)),
                      ((0,65,.87),(1,69,.55),(1.86,74,1.59)), ((.5,72,.44),(1.16,69,.75),(2.5,65,1.03)),
                      ((0,64,.79),(1,67,.57),(2.35,74,1.1)), ((.33,73,1.02),(1.8,69,1.79)))[bar-14]
            for j,(on,n,g) in enumerate(line):
                play(m,'mute',t+on,n,g,.33,.20,-1.35 if j==0 else 0)
        m.hit('kick',t,.31)
        if bar%2==0: m.hit('kick',t+2.68,.18)
        for on in ((2.05,) if shadow else (1.04,3.05)):
            m.hit('rim',t+on,.207,-.20)
            m.hit('ghost',t+on+.044,.119,.29,bar%3)
        for j,on in enumerate((.67,1.68,2.67,3.67)):
            if not shadow or j%2: m.hit('open',t+on,.073,.43,j%3)


def two_tails(m):
    # Tail one is a fretless glissando; tail two is a chopped vowel that picks
    # up its last pitch. The clay drum is tuned and has its own seven-eighth riff.
    roots=(48,53,45,43,48,41,50,43)
    sliders=((0,7,12),(4,7,4),(0,3,7),(7,4,0),(0,12,7),(4,7,12),(3,7,3),(7,2,0))
    replies=((12,16,19),(4,9,7),(7,12,15),(0,7,4),(7,16,12),(12,9,4),(3,7,10),(0,2,0))
    for bar in range(24):
        t=3.5*bar
        i=bar%8
        root=roots[i]
        quiet=8<=bar<14
        # The clay shell carries the downbeats; its higher tapped rim answers.
        for j,on in enumerate((0,.76,1.50,2.51,3.00) if not quiet else (0,2)):
            n=root+(0,12,7,0,12)[j]
            play(m,'clay',t+on,n,.53,(.44,.19,.31,.35,.18)[j],-.17 if j%2==0 else .35)
        if quiet:
            play(m,'glass',t,root+19,2.45,.19,.45)
            play(m,'slidebass',t+.23,root+sliders[i][1],2.04,.34,-.22,-4)
            play(m,'mouth',t+2.29,root+replies[i][2]+12,1.03,.33,.30)
            continue
        for j,(on,g) in enumerate(((0,.91),(1.25,.42),(1.76,.84))):
            play(m,'slidebass',t+on,root+sliders[i][j],g,.39,-.23,
                 (0,-2,-4)[j] if bar%2==0 else (2,0,3)[j])
        # A high, dry radio tick marks the join between the bass and vowel tails.
        m.note('fm',t+2.39,root+replies[i][0]+12,.19,.14,-.48,color=1.35)
        for j,on in enumerate((2.50,2.87,3.14)):
            play(m,'mouth',t+on,root+replies[i][j]+12,(.31,.23,.34)[j],
                 (.34,.26,.32)[j],.44)
        if bar>=14:
            # The two tails cross here: the vowel starts over the bass entrance
            # and the fretless string catches the vowel's last note from below.
            play(m,'mouth',t+.47,root+replies[i][1]+12,.55,.26,.25)
            play(m,'slidebass',t+3.04,root+replies[i][2],.44,.24,-.12,-2)
        if i in (1,4,6):
            play(m,'glass',t+.52,root+19,1.66,.15,.56)


def a_line_of_blue(m):
    # Four-beat guitar phrases framed by changing open-string inversions.
    # A quiet picked interlude answers the opening sustained melody; a second
    # guitar harmonizes the reprise. The outer voices settle onto A and E.
    roots=(45,40,42,38,45,47,38,40,42,38,45,40,38,42,40,45)
    shapes=((57,64,69),(59,64,68),(57,61,66),(57,62,66),
            (57,64,69),(59,62,66),(57,62,66),(56,59,64))
    solos=(
        ((0,76,1.42,-2),(1.5,73,.68,0),(2.4,71,.55,0),(3,69,.93,0)),
        ((0,68,1.75,-1),(2,71,.68,0),(2.85,76,1.12,-2)),
        ((0,78,2.12,-2),(2.35,76,.63,0),(3.1,73,.83,0)),
        ((.15,74,1.65,-2),(2,69,1.9,0)),
        ((0,69,.85,0),(1,73,.78,0),(2,76,1.92,-3)),
        ((.25,78,.66,0),(1,74,1.42,0),(2.66,71,1.26,0)),
        ((0,74,1.26,-2),(1.42,73,.48,0),(2,69,1.9,0)),
        ((0,71,1.68,0),(2,68,1.90,-2)))
    reprise=(
        ((0,78,1.65,-2),(1.8,76,.73,0),(2.7,74,1.22,0)),
        ((0,73,.94,0),(1,76,.72,0),(2,78,1.90,-2)),
        ((0,76,.87,0),(1,71,.90,0),(2,69,.76,0),(3,68,.88,0)),
        ((0,69,1.3,-1),(1.5,73,.69,0),(2.32,69,1.60,0)))
    for bar,root in enumerate(roots):
        t=4*bar
        keys = {45:shapes[0],40:shapes[7],42:shapes[2],38:shapes[3],47:shapes[5]}[root]
        interlude=8<=bar<12
        for j,on in enumerate((0,.72,1.5,2.5,3.25) if interlude else (0,.055,.11,2.5,2.56)):
            n=keys[(0,1,2,1,2)[j]]
            play(m,'wire',t+on,n,1.55 if j<3 else 1.18,.23 if interlude else .145,-.48)
            play(m,'wire',t+on+.48,n,.80,.061,.46)
        m.note('sub',t,root-12,3.78,.23)
        if interlude:
            phrase(m,'wire',t,((.35,keys[2]+7,.75),(1.68,keys[1]+12,.82),(2.86,keys[2]+7,.90)),.25,.28)
            continue
        solo = solos[bar%8] if bar<8 else reprise[bar-12]
        for j,(on,n,g,b) in enumerate(solo):
            play(m,'bow',t+on,n,g,.34,.05,b)
            play(m,'bow',t+on+.43,n,g*.72,.072,.53,b)
            if bar>=12:
                harmony=((74,73,69),(69,73,73),(71,68,64,64),(64,69,64))[bar-12][j]
                play(m,'bow',t+on+.045,harmony,g*.93,.185,-.39)
        if bar>=4:
            for j,on in enumerate((0,2.55,3.34) if bar%2 else (0,2.5)):
                m.hit('tom',t+on,.205 if j==0 else .135,.18*j,j)


def arms_of_violet(m):
    # A soft house pulse and a syncopated, independently voiced chord hook.
    # During the breakdown the bass takes over the tune in its upper register.
    roots=(37,42,39,44,37,46,42,44)
    chords=((53,56,60,63),(53,56,58,61),(54,58,61,65),(54,58,60,63),
            (53,56,60,63),(53,56,61,65),(53,56,58,61),(51,54,60,63))
    hook=((68,72,75,73),(70,68,65,66),(70,73,77,75),(75,72,70,68),
          (73,68,65,68),(70,73,77,73),(73,70,68,66),(68,70,72,68))
    for bar in range(24):
        t=bar*4
        i=bar%8
        root=roots[i]
        bridge=8<=bar<16
        tones=chords[i]
        for j,on in enumerate((.5,1.75,2.5,3.5) if not bridge else (.75,2.75)):
            for k,n in enumerate(tones):
                play(m,'poly',t+on+.012*k,n,(.64,.48,.74,.39)[j] if not bridge else 1.13,
                     .115 if not bridge else .082,-.57+.38*k)
        for j,on in enumerate((0,.75,1.5,2.25,3.25)):
            if bridge:
                n=(root+12,hook[i][0]-12,hook[i][1]-12,hook[i][2]-12,hook[i][3]-12)[j]
            else:
                n=root+(0,7,12,7,0)[j]
            m.note('rubber',t+on,n,(.65,.53,.43,.73,.56)[j],.34 if bridge else .24)
        if bridge:
            if i in (0,2,4,6): m.hit('kick',t,.24)
            continue
        for j,n in enumerate(hook[i]):
            on=(.25,1,2.25,3)[j] if bar<8 else (0,1.25,2,3.25)[j]
            play(m,'poly',t+on,n,(.59,.88,.46,.64)[j],.21,.18)
            if bar>=16 and j in (0,2):
                play(m,'tines',t+on+.5,tones[2]+12,.61,.15,-.32)
        for j in range(4):
            m.hit('kick',t+j,.35 if j==0 else .285)
            m.hit('open',t+j+.51,.061,.47,j%3)
        for on in (1.01,3.01): m.hit('rim',t+on,.145,-.25)


def last_light_around(m):
    # Composed in four voices. Interlocking inhalations and a low clockwork
    # beat give way to unaccompanied voices; a held suspension closes to E.
    rows=(
        (40,47,55,59),(38,50,54,59),(36,48,55,59),(35,47,54,57),
        (33,48,52,59),(36,48,55,60),(35,47,54,59),(35,47,51,57),
        (40,47,52,55),(43,47,55,62),(36,48,55,64),(33,48,57,60),
        (38,50,57,62),(35,47,54,62),(35,47,54,59),(40,47,55,59))
    raised=((0,63,1.5),(1.5,62,.6),(2.25,59,1.6))
    for bar,(bass,tenor,alto,top) in enumerate(rows):
        t=bar*4
        naked=8<=bar<12
        for n,on,g,v,p in ((bass,0,3.95,.29,-.08),(tenor,.13,3.71,.22,-.46),
                            (alto,.31,3.60,.235,.41)):
            play(m,'choir',t+on,n,g,v,p)
        if bar in (1,5,11,13,14):
            before={1:62,5:64,11:64,13:64,14:60}[bar]
            play(m,'choir',t, before,1.51,.31,.12)
            play(m,'choir',t+1.55,top,2.4,.34,.12)
        else:
            play(m,'choir',t+.07,top,3.83,.33,.12)
        if naked:
            continue
        for j,on in enumerate((0,2.73) if bar%2==0 else (0,1.72,3.28)):
            m.note('reese',t+on,bass-12 if bass>=36 else bass,.79 if j==0 else .45,
                   .20 if j==0 else .14)
            m.hit('kick',t+on,.245 if j==0 else .14)
        m.hit('metal',t+2.02,.15,.42,bar%3)
        if bar in (3,7,13):
            for j in range(3): m.hit('grain',t+3.4+j*.18,.12-j*.023,-.48+j*.24,j)
        if bar in (2,6,12):
            play(m,'glass',t+.7,alto+12,2.52,.107,-.54)
        if bar==14:
            phrase(m,'choir',t,raised,.165,-.3)
