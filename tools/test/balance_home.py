"""Simulated Home Time players: shaky hands tilting towards what they saw a moment ago."""
import random, math, statistics as S
class Catcher:
    """lag: seconds behind what's on screen. sway/shake: wobble of the hands, slow and fast, in degrees. sloppy: how far off
    they judge a spot, in pixels. crooked: how it's held at the start. guess: how well they allow for things moving."""
    def __init__(s,p,lag=.3,sway=2.5,shake=4,sloppy=9,crooked=0,guess=.7,tries=True,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.old=[]; s.n=0; s.f=0; s.off=0; s.last=0
    def move(s,e):
        r=s.r; s.p.held=(); s.n=s.n*.95+r.gauss(0,s.sway)*.31; want=0
        if e.state!='flying': s.old=[]
        else:
            if not s.old: s.off=r.gauss(0,s.sloppy)
            s.old.append((e.x,e.speed,e.whereabouts(e)[2] if e.t>.6 else None)); i=len(s.old)-1-int(s.lag*50)
            if s.tries and i>=5 and s.old[i-5][2] is not None:
                x,v,at=s.old[i]; x+=v*s.lag*.8; goal=at+(at-s.old[i-5][2])*10*s.lag*s.guess+s.off
                d=goal-x; want=0 if abs(d)<5 else max(-20,min(20,d*.25+(3.5 if d>0 else -3.5)))
        s.f+=(want-s.f)*.2
        s.p.tilt=math.sin(math.radians(s.f+s.n+s.crooked))+r.gauss(0,math.radians(s.shake))
        return {}
def home(seed,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=HomeTime.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    bot=Catcher(p,seed=seed,**kw); p.tilt=math.sin(math.radians(bot.crooked)); p.step(); e=p.g.EV; k=0
    while p.g.DONE is None:
        k+=1; assert k<4000
        p.step(**bot.move(e))
        if shots: shots(p,e)
    return p.g.DONE.s,*(bool(e.wearing[i]) for i in (1,2,3)),k*.02
def one(job): return home(job[0],**job[1])
if __name__=='__main__':
    from multiprocessing import Pool
    tests=[('good',dict(lag=.2,sway=1.5,shake=2.5,sloppy=4,guess=.9)),('average',{}),('clumsy',dict(lag=.45,sway=5,shake=7,sloppy=16,guess=.4)),('average, held crooked',dict(crooked=10)),
           ('hands shake, never moves',dict(tries=False)),('does nothing',dict(tries=False,sway=0,shake=0))]
    with Pool(4) as pool:
        for name,kw in tests:
            d=pool.map(one,[(s*7+1,kw) for s in range(60)]); m=[S.mean(x[i] for x in d) for i in range(5)]
            print(f"home {name}: {m[0]:4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  hat {m[1]:.0%}  coat {m[2]:.0%}  umbrella {m[3]:.0%}  {m[4]:.0f}s")
