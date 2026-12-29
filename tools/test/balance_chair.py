"""Simulated Chair Sprint players: late, wobbly hands against ones who ignore the point."""
import math, random, statistics as S
class Driver:
    """Looks for the clear way past the next row, points the crank there and kicks."""
    def __init__(s,p,lag=.4,wobble=8,seed=0,every=.72,blind=False,ahead=300):
        s.p,s.lag,s.wobble,s.every,s.blind,s.ahead=p,lag,wobble,every,blind,ahead
        s.r=random.Random(seed); s.old=[]; s.n=0; s.aim=90.0; s.next=0
    def want(s,e):
        rows=[t for t in e.things.values() if e.x-10<t.x<e.x+s.ahead]
        if not rows or s.blind: return 90
        first=min(t.x for t in rows); row=[t for t in rows if t.x<first+60]
        free=max((68,133,198),key=lambda y:min(min(abs(y-t.y),66) for t in row)*3-abs(y-e.y)*.25)
        dx=max(30,first-e.x-40); time=max(.35,dx/max(80,e.vx))
        up=(free-e.y)/time-e.vy; along=(170 if abs(free-e.y)<30 or dx>90 else 40)-e.vx   # the speed they're missing
        return 90+math.degrees(math.atan2(up,max(along,25)))
    def move(s,e):
        s.old.append(s.want(e)); seen=s.old[max(0,len(s.old)-1-int(s.lag*50))]
        s.n=s.n*.95+s.r.gauss(0,s.wobble)*.31
        s.aim+=(seen-s.aim)*.15; s.p.crankat=s.aim+s.n
        s.next-=.02
        if s.next<=0 and s.every and (e.state=='rolling' or e.t>.8): s.next=s.every*s.r.uniform(.9,1.3); return dict(btn=('r',))
        return {}
def ride(seed,shots=None,draw=False,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end'); p.L.execute(f'EV=Chair.new(Rng.new({seed})) Game.go(EV)'+('' if draw else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; d=Driver(p,seed=seed,**kw); k=hits=0; dizzy=0
    while p.g.DONE is None:
        k+=1; p.step(**d.move(e)); hits+=e.dizzy>dizzy; dizzy=e.dizzy
        if shots: shots(p,e)
        assert k<4000
    return p.g.DONE.s,e.clock,hits,bool(e.home)
if __name__=='__main__':
    for name,kw in (('good',dict(lag=.2,wobble=4)),('average',dict(lag=.4,wobble=10,every=.8)),('clumsy',dict(lag=.6,wobble=20,every=1)),
                    ('mashes',dict(lag=.4,wobble=10,every=.12)),('never steers',dict(blind=True)),('never kicks',dict(every=0))):
        d=[ride(s,**kw) for s in range(10)]
        print(f"chair {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d)} to {max(x[0] for x in d)})  {S.mean(x[1] for x in d):.0f}s  crashes {S.mean(x[2] for x in d):.1f}  got out {sum(x[3] for x in d)}/10")
