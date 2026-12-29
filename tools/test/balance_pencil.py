"""Simulated Pencil Sharpening players: uneven, late hands against ones who ignore the point."""
import math, random, statistics as S
def sharpen(seed,pace=400,lag=.4,wobble=.1,lump=.12,care=.85,ignore=False,shots=None):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=Pencil.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; r=random.Random(seed); old=[]; drift=0; turn=0; v=0; k=snaps=0
    while p.g.DONE is None:
        k+=1; assert k<4000
        want=0
        if e.state=='sharpening':
            want=pace
            if not ignore:
                want=min(want,e.limit(e)*care)      # eases off as the point gets finer
                if e.stress>.15: want*=.75      # it's rattling: ease off
        old.append(want); seen=old[max(0,len(old)-1-int(lag*50))]
        v+=(seen-v)*.15; drift=drift*.97+r.gauss(0,wobble)*.24
        turn+=v*.02; now=max(0,v*(1+drift+lump*math.sin(math.radians(turn))))   # nobody cranks a perfect circle
        p.step(crank=now*.02)
        if shots: shots(p,e)
    return p.g.DONE.s,e.snaps,k/50,e.count
if __name__=='__main__':
    players=[('good',dict(pace=620,lag=.2,wobble=.05,lump=.08,care=.92)),('average',dict(pace=520)),('clumsy',dict(pace=520,lag=.6,wobble=.25,lump=.25)),('timid',dict(pace=200))]
    players+=[(f'never eases off, {v}',dict(pace=v,ignore=True)) for v in (350,400,450,500,600,900)]+[('does nothing',dict(pace=0))]
    for name,kw in players:
        d=[sharpen(s,**kw) for s in range(8)]
        print(f"pencil {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  snaps {S.mean(x[1] for x in d):.1f}  pencils {S.mean(x[3] for x in d):.1f}")
