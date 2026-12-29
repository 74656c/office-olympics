"""Simulated Water Cooler players: mashing speed and shaky timing."""
import random, statistics as S
def change(seed,rate=6.5,late=.04,greed=1,one=False,anytime=False,hold=False,noslam=False,fix=None,arms=('a','b'),shots=None):
    """rate: presses a second. late: how badly they time letting go, in seconds.
    greed: go for more turns when there's this many times the air they need. one: only ever uses A.
    fix: seconds to notice a bad angle and nudge it. arms: which button they spin with, then the other."""
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=Cooler.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; r=random.Random(seed); k=acc=0; arm='a'; was=None; stop=None
    while p.g.DONE is None:
        k+=1; assert k<6000; btn=(); p.held=[]
        if e.state!=was: was=e.state; stop=None
        if e.state=='lifting':
            acc+=rate*.02*r.uniform(.6,1.4)
            if acc>=1: acc-=1; arm='a' if one or arm=='b' else 'b'; btn=(arm,)
        elif e.state=='flying' and not noslam and e.t>.2:        # takes a moment to stop bashing
            if stop is None:
                turns=max([0]+[n for n in (1,2) if (180+360*n)/e.spin*greed+.3<e.air])
                goal=180+360*turns; begin=.2
                need=(goal-50*(e.air-begin))/(e.spin-50)                 # it drifts on after you let go
                stop=r.uniform(.3,e.air) if anytime else begin+need+r.gauss(0,late)
            if hold or e.t<stop: p.held=[arms[0]]
            elif fix and e.t>stop+fix and not anytime:
                way=1 if arms[0]=='a' else -1; will=e.angle*way+e.way*way*50*(e.air-e.t)
                if abs(will-goal)>14: p.held=[arms[1] if will>goal else arms[0]]
        p.step(btn=btn)
        if shots: shots(p,e)
    return p.g.DONE.s,[x for x in e.results.values()],k*.02
if __name__=='__main__':
    for name,kw in (('good',dict(rate=8,late=.025,fix=.25)),('good, spins left',dict(rate=8,late=.025,fix=.25,arms=('b','a'))),('average',dict(greed=1.15,fix=.4)),('clumsy',dict(rate=5.5,late=.08,greed=1.15,fix=.6)),('fast but cautious',dict(rate=8,late=.025,greed=9)),
                    ('slow masher',dict(rate=4.5,late=.025)),('lets go at random',dict(anytime=True)),('always holds',dict(hold=True)),('never spins',dict(noslam=True)),
                    ('only uses A',dict(one=True)),('does nothing',dict(rate=0))):
        d=[change(s,**kw) for s in range(12)]
        print(f"cooler {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  each {[round(S.mean(x[1][i] for x in d)) for i in range(3)]}  {S.mean(x[2] for x in d):.0f}s")
