"""Simulated players for Elevator Dash and Badge Swipe, by skill."""
from playdate_stub import PD
from PIL import Image
import random,math,statistics as S
DRAW=False
def new(cls,seed):
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end'); p.L.execute(f'EV={cls}.new(Rng.new({seed})) local d=true Game.go(EV)' + ('' if DRAW else ' EV.draw=function() end')); p.step(); return p,p.g.EV
def dash(rate,seed,react=.08,skill=.35,shots=None,nojump=False,nodive=False):
    p,e=new('Elevator',seed); r=random.Random(seed); acc=0; k=0; out=[]
    while p.g.DONE is None:
        k+=1; btn=[]
        if e.state=='running':
            acc+=rate*.02*r.uniform(.7,1.3)
            nxt=[s for i,s in e.signs.items() if s>e.x]
            lead=e.speed*.27+r.gauss(0,react*e.speed)*.5
            line=45-2.5-e.x
            if not e.air and not e.trip:
                if nxt and nxt[0]-e.x<lead and not nojump: btn=['b']
                elif line<max(.05,skill*e.speed*.3+0.02*e.speed) and not nodive: btn=['b']
            if not btn and acc>=1: btn=['a']; acc-=1
        p.step(btn=btn)
        if shots is not None: shots(p,e)
        assert k<4000
    return p.g.DONE.s,p.g.DONE.n
def swipe(lag,seed,noise=.15,mistake=0,shots=None,fixed=None):
    """lag: seconds to react to advice. mistake: chance of mishearing it at first. fixed: always this speed."""
    p,e=new('Badge',seed); r=random.Random(seed); v=0; k=0; heard=say=None; key=None; wait=fix=0; pace=1
    while p.g.DONE is None:
        k+=1; now=(e.door,e.step) if e.state=='swiping' else None
        if now!=key:
            key=now; wait=lag*r.uniform(.7,1.4); fix=0
            say=e.steps[e.step].order if now else None
            if say and r.random()<mistake: fix=1.2; say=r.choice(['slow','fast','stop','back'])
            pace=math.exp(r.gauss(0,noise))
        wait-=.02
        if e.jammed and e.nagTime>.2+lag: pace=1                    # they adjust once it's clearly not working
        if wait<=0:
            heard=say
            if fix and wait<-fix: heard=say=e.steps[e.step].order if now else None
        want=fixed if fixed is not None else {'slow':210,'fast':650,'stop':0,'back':-230,None:0}[heard]*pace
        v+=(want-v)*.12
        p.step(crank=v*.02*(1+r.gauss(0,.1)))
        if shots is not None: shots(p,e)
        assert k<5000
    return p.g.DONE.s,list(e.results.values()),k*.02
if __name__=='__main__':
    for rate in (3,4,5,6,7,8,9.5): 
        d=[dash(rate,s) for s in range(8)]; print(f'dash {rate} taps/s: {S.mean(a for a,_ in d):4.0f}',d[0][1])
    print('no jumping, 7/s',S.mean(dash(7,s,nojump=True)[0] for s in range(6)),'| no dive',S.mean(dash(7,s,nodive=True)[0] for s in range(6)), '| idle',dash(0,1))
    for name,kw in (('good',dict(lag=.35)),('average',dict(lag=.6,noise=.25,mistake=.1)),('clumsy',dict(lag=.9,noise=.4,mistake=.25)),
                    ('always 200',dict(lag=0,fixed=200)),('always 390',dict(lag=0,fixed=390)),('always 700',dict(lag=0,fixed=700)),('never cranks',dict(lag=0,fixed=0))):
        d=[swipe(seed=s,**kw) for s in range(16)]
        print(f"swipe {name}: {S.mean(x[0] for x in d):4.0f}  {S.mean(x[2] for x in d):.0f}s  per door {[x[1] for x in d[:3]]}")
