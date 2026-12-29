"""Original short, non-musical impact/air sounds. Mono, little-endian PCM."""
from math import exp, pi, sin, tanh
from random import Random
from struct import pack

RATE = 22050
LENGTHS = dict(dash=.16, recall=.34, chip=.112, counter=.215, burst=.47, window=.15, finish=.42)
LENGTHS.update(volt=.193, aegis=.203, tuber=.234, maw=.206, blade=.19, blister=.22)


def samples(name):
    rng = Random(771)
    size = round(RATE * LENGTHS[name])
    low = band = 0.0
    waveform = []
    for i in range(size):
        t, x = i / RATE, i / size
        noise = rng.uniform(-1., 1.)
        low += (noise-low)*(.13+.25*x)
        band += (low-band)*.042
        air = low-band
        whirr = sin(2*pi*(1160*t-1360*t*t))
        snap = sin(2*pi*(2470*t+21*t*t))*.33 + sin(2*pi*1396*t)*.4
        thud = sin(2*pi*(54*t+2.3*(1-exp(-47*t))))
        if name == "dash":
            value = (.86*air+.06*whirr)*sin(pi*x)**1.7 + .28*thud*exp(-28*t)
        elif name == "recall":
            value = (air+.21*sin(2*pi*(125*t+1070*t*t)))*sin(pi*x**2)**1.4
            value += .38*thud*exp(-31*abs(t-.287))
        elif name == "chip":
            value = (snap+whirr*.25)*exp(-38*t) + .74*noise*exp(-163*t)
        elif name == "counter":
            value = .72*thud*exp(-25*t) + (snap+noise)*exp(-44*t)+air*sin(pi*x)*.61
        elif name == "window":
            # Short metallic double click, audible in a crowd without a long tail.
            value = (snap + .33*noise)*(exp(-75*t) + .72*exp(-90*abs(t-.06)))
        elif name == "finish":
            # A quick draw-in followed by a descending kick and a spray of grit.
            value = air*exp(-30*abs(t-.045))
            u = max(0, t-.051)
            if u:
                value += sin(2*pi*(68*u+3.6*(1-exp(-56*u))))*exp(-11*u)
                value += (.63*noise+.48*snap)*exp(-42*u)+air*exp(-8*u)
        elif name == "volt":
            value = (noise-.5*air)*(.52+.48*sin(155*t))*exp(-14*t) + .45*whirr*exp(-23*t)
        elif name == "aegis":
            value = (snap+.35*air)*exp(-22*t) + .5*thud*exp(-46*t)
        elif name == "tuber":
            value = .82*air*exp(-14*t) + .37*sin(2*pi*(95*t+1500*t*t))*exp(-21*abs(t-.07))
        elif name == "maw":
            value = (1.4*air+thud)*exp(-18*t) + (.47*noise+.44*thud)*exp(-48*abs(t-.054))
        elif name == "blade":
            value = (.74*air+.35*whirr)*sin(pi*x)**1.7 + .25*snap*exp(-30*t)
        elif name == "blister":
            value = .67*thud*exp(-17*t)+(.9*air+.17*noise)*exp(-26*t)+.18*whirr*exp(-38*abs(t-.059))
        else:
            value = 1.17*thud*exp(-10*t) + (air+snap*.24)*exp(-6*t)
            value += (.37*whirr+noise)*exp(-35*abs(t-.059))*.47
        envelope = min(1.,i/15,(size-1-i)/235)
        waveform.append(tanh(value*1.34)*envelope)
    maximum = max(map(abs, waveform))
    return pack(f"<{size}h", *(round(v*25800/maximum) for v in waveform))
