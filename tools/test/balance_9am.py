"""Simulated players for Elevator Dash and Badge Swipe, by skill."""
from playdate_stub import PD
from PIL import Image
import random,statistics as S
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
def swipe(noise,lag,seed,shots=None,fixed=None):
    p,e=new('Badge',seed); r=random.Random(seed); v=0;w=0;k=0
    while p.g.DONE is None:
        k+=1
        if e.state=='done' or e.t<.5 and e.state=='ready': v=0
        else:
            want=fixed or e.target(e); w=w*.93+r.gauss(0,noise)*.37*want   # human wobble
            v+=(want-v)*min(1,.02/lag)
        p.step(crank=max(0,v+w)*.02 if v else 0)
        if shots is not None: shots(p,e)
        assert k<4000
    return p.g.DONE.s,p.g.DONE.n
if __name__=='__main__':
    for rate in (3,4,5,6,7,8,9.5): 
        d=[dash(rate,s) for s in range(8)]; print(f'dash {rate} taps/s: {S.mean(a for a,_ in d):4.0f}',d[0][1])
    print('no jumping, 7/s',S.mean(dash(7,s,nojump=True)[0] for s in range(6)),'| no dive',S.mean(dash(7,s,nodive=True)[0] for s in range(6)), '| idle',dash(0,1))
    for n,l in ((.02,.15),(.1,.25),(.2,.3),(.35,.4)): print('swipe wobble',n,round(S.mean(swipe(n,l,s)[0] for s in range(8))))
    print('swipe constant 360:',S.mean(swipe(.05,.2,s,fixed=360)[0] for s in range(6)),' constant 900:',swipe(.05,.2,1,fixed=900),' 100:',swipe(.05,.2,1,fixed=100))
