"""Simulated players for Elevator Dash, by skill. Hat Trick has balance_hat.py."""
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
if __name__=='__main__':
    for rate in (3,4,5,6,7,8,9.5): 
        d=[dash(rate,s) for s in range(8)]; print(f'dash {rate} taps/s: {S.mean(a for a,_ in d):4.0f}',d[0][1])
    print('no jumping, 7/s',S.mean(dash(7,s,nojump=True)[0] for s in range(6)),'| no dive',S.mean(dash(7,s,nodive=True)[0] for s in range(6)), '| idle',dash(0,1))
