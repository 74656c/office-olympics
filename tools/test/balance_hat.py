"""Simulated Hat Trick players: shaky timing against ones who ignore the point."""
import random, statistics as S
def throw(seed,turns=430,late=.04,wait=2.5,aim=312,anytime=False,never=False,shots=None):
    """turns: crank degrees a second. late: how badly they time letting go, in seconds. aim: arm angle to let go at."""
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=HatTrick.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.crankat=180.0; p.step(); e=p.g.EV; r=random.Random(seed); v=0; k=0; now=0; go=None
    while p.g.DONE is None:
        k+=1; assert k<5000
        if e.throw!=now: now=e.throw; go=None; hold=wait*r.uniform(.8,1.3)*(1.5 if now==2 else 1)
        btn=()
        if e.state=='swinging':
            v+=(turns*r.uniform(.8,1.2)-v)*.08; before=p.crankat%360; p.crankat+=v*.02
            if go is None and e.t>hold and not never and v>50:
                if anytime: go=k
                else:                       # pick the next time round, and get it a bit wrong
                    go=k+max(0,round((((aim-before)%360)/v+r.gauss(0,late))*50))
            if go is not None and k>=go: btn=('r',)
        else: v*=.95
        p.step(crank=v*.02 if e.state=='swinging' else 0,btn=btn)
        if shots: shots(p,e)
    return p.g.DONE.s,[x for x in e.results.values()],k*.02
if __name__=='__main__':
    for name,kw in (('good',dict(late=.025)),('average',dict(late=.05)),('clumsy',dict(late=.09,turns=480)),('random release',dict(anytime=True)),
                    ('too slow',dict(turns=250)),('whirls it',dict(turns=1000,late=.05)),('never lets go',dict(never=True)),('does nothing',dict(turns=0,never=True))):
        d=[throw(s,**kw) for s in range(16)]
        print(f"hat {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d)} to {max(x[0] for x in d)})  each {[round(S.mean(x[1][i] for x in d)) for i in range(3)]}  {S.mean(x[2] for x in d):.0f}s")
