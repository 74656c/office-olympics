"""Simulated Hot Soup players: wobbly breath into a noisy mic, or holding B."""
import random, statistics as S
class Eater:
    """aim: how hard they try to blow (1 is the most the soup takes). wobble: how uneven, from puff to puff and within one.
    lag: seconds to notice the steam or a splash. nerve: heat at which they eat (0.3 is ready). button: holds B instead.
    power: mic level of a natural blow. gentle: how far they ease off for noodles (0.5 is right)."""
    def __init__(s,p,aim=.75,wobble=.18,lag=.35,nerve=.3,button=False,power=.24,gentle=.53,eats=True,lungs=2.2,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.old=[]; s.puff=0; s.rest=0; s.t=0; s.ease=1
    def move(s,e):
        r=s.r; s.p.held=(); s.p.mic=.05+abs(r.gauss(0,.01))
        if e.state=='testing' and s.aim: s.p.mic=min(1,.05+s.power*max(0,1+r.gauss(0,s.wobble))); return {}
        if e.state!='blowing': s.old=[]; s.t=0; s.rest=.1; s.ease=1; return {}
        s.old.append((e.heat,e.breath)); heat,breath=s.old[max(0,len(s.old)-1-int(s.lag*50))]
        if s.eats and len(s.old)>s.lag*50 and heat<=s.nerve: s.old=[]; return dict(btn=('a',))
        if s.aim==0: return {}
        if s.rest>0:
            s.rest-=.02
            if s.rest<=0: s.t=0; s.puff=max(.1,s.aim*(1+r.gauss(0,s.wobble)))*(s.gentle/.5 if s.button and e.course==2 else s.gentle if e.course==2 else 1)
            return {}
        s.t+=.02
        if s.button:
            s.p.held=('b',)
            if breath>=s.puff*.97: s.rest=.25
        else:
            if breath>1 and s.aim<=1: s.ease*=.97                                         # notices, eases off
            s.p.mic=min(1,.05+max(0,1.25*s.power*s.puff*s.ease*(1+r.gauss(0,s.wobble))))
            if s.t>s.lungs: s.rest=.5                                                      # breathes in
        return {}
def eat(seed,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.hasmic=not kw.get('button'); p.mic=.05
    p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=Soup.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Eater(p,seed=seed,**kw); k=0
    while p.g.DONE is None:
        k+=1; assert k<4000
        p.step(**bot.move(e))
        if shots: shots(p,e)
    assert not p.micon
    return p.g.DONE.s,e.spoons,e.burns,e.spilled,k*.02
def one(job): return eat(job[0],**job[1])
if __name__=='__main__':
    from multiprocessing import Pool
    good=dict(aim=.85,wobble=.08,lag=.22); clumsy=dict(aim=.8,wobble=.35,lag=.6)
    tests=[('good',good),('average',{}),('clumsy',clumsy),('timid',dict(aim=.35)),('blows hard',dict(aim=1.6,gentle=1)),('forgets noodles are light',dict(gentle=1)),('soft lungs',dict(power=.1)),('huge lungs',dict(power=.6)),('impatient, eats it hot',dict(nerve=.5)),
           ('good, holding B',dict(good,button=True)),('average, holding B',dict(button=True)),('clumsy, holding B',dict(clumsy,button=True)),
           ('only eats, never blows',dict(aim=0,nerve=2)),('does nothing',dict(aim=0,eats=False))]
    with Pool(4) as pool:
        for name,kw in tests:
            d=pool.map(one,[(s,kw) for s in range(24)]); m=[S.mean(x[i] for x in d) for i in range(5)]
            print(f"soup {name}: {m[0]:4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  spoonfuls {m[1]:.1f}  burns {m[2]:.1f}  spilled {m[3]:.1f}  {m[4]:.0f}s")
