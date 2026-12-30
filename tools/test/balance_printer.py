"""Simulated Printer Error players. Shaking also swings the crank and rustles the mic, as it would for real."""
import random, math, statistics as S
class Fixer:
    """lag: seconds to read an error and start. muddle: chance of doing the wrong thing. weak: how feebly they shake and
    blow (1 is normal). buttons: uses B and the D-pad instead. mash: hammers A and nothing else. late: keeps going for this
    long after it has worked."""
    def __init__(s,p,lag=.6,muddle=.08,weak=1,buttons=False,mash=False,late=.15,tries=True,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.n=-1; s.k=0; s.after=0
    def move(s,e):
        r=s.r; p=s.p; s.k+=1; p.held=(); p.mic=.05+abs(r.gauss(0,.01)); p.tilt=r.gauss(0,.03)
        if not s.tries or e.state not in ('error','jammed'): return {}
        if s.mash: return dict(btn=('a',) if s.k%7==0 else ())
        if e.asked!=s.n:                                   # a new error: finish off the last move first
            if s.n>0: s.after=s.late
            s.old=getattr(s,'do',None); s.n=e.asked; s.do=e.want if r.random()>s.muddle else r.randint(1,4); s.start=max(.2,r.gauss(s.lag,s.lag*.25))
        if e.state=='jammed': return {}
        if s.after>0 and s.old!=4 and not s.buttons: s.after-=.02; return s.act(s.old)
        return s.act(s.do) if e.t>s.start else {}
    def act(s,do):
        r=s.r; p=s.p
        if s.buttons and do in (2,3): return dict(btn=(('l','r')[s.k//6%2] if do==2 else 'b',) if s.k%6==0 else ())
        if do==1: p.tilt=r.gauss(0,.1); p.mic+=abs(r.gauss(0,.03)); return dict(crank=r.uniform(5,11))
        if do==2: p.tilt=1.1*s.weak*math.sin(s.k*.02*2*math.pi*4); p.mic+=abs(r.gauss(0,.12)); return dict(crank=r.uniform(-9,9))
        if do==3: p.mic=.05+max(0,.28*s.weak*(1+r.gauss(0,.3))); return {}
        return dict(btn=('a',) if s.k%8==0 else ())
def fix(seed,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.mic=.05; p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=PrinterError.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Fixer(p,seed=seed,**kw); k=0
    while p.g.DONE is None:
        k+=1; assert k<4000
        p.step(**bot.move(e))
        if shots: shots(p,e)
    assert not p.micon
    return p.g.DONE.s,e.pages,e.jams,k*.02
def one(job): return fix(job[0],**job[1])
if __name__=='__main__':
    from multiprocessing import Pool
    tests=[('good',dict(lag=.4,muddle=.02)),('average',{}),('clumsy',dict(lag=.95,muddle=.2,late=.3)),('never muddled',dict(muddle=0)),('never muddled, slow to stop',dict(muddle=0,late=.35)),('feeble shakes and puffs',dict(weak=.55)),
           ('average, buttons only',dict(buttons=True)),('random actions',dict(muddle=1)),('mashes A',dict(mash=True)),('does nothing',dict(tries=False))]
    with Pool(4) as pool:
        for name,kw in tests:
            d=pool.map(one,[(s*7+1,kw) for s in range(24)]); m=[S.mean(x[i] for x in d) for i in range(4)]
            print(f"printer {name}: {m[0]:4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  pages {m[1]:.1f}  jams {m[2]:.1f}  {m[3]:.0f}s")
