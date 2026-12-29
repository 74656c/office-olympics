"""Simulated Shred of Evidence players: late, uneven hands against ones who save nothing or ignore the tie."""
import random, statistics as S
class Feeder:
    """pace: turns a second. lag: seconds to react to a surprise. loose: how far off they stop for a page they saw
    coming, in seconds. misses: chance of not reading a page in time (worse when fast). fooled: chance a lookalike
    works. saves/ties: False ignores them. always: saves lookalikes too."""
    def __init__(s,p,pace=1.5,lag=.35,loose=.12,misses=.15,fooled=.2,wobble=.15,saves=True,ties=True,always=False,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.old=[]; s.v=0; s.plan=None
    def move(s,e):
        if e.state!='shredding': s.old=[]; s.v=0; return {}
        which=next((i for i in (1,2) if e.pages[i].picture and not e.pages[i].gone),None); back=False
        if which and s.saves:
            q=e.pages[which]; key=q.kind+q.name[1]; ahead=(which-1)*130-e.fed
            if s.plan is None or s.plan[0]!=key or s.plan[3]<ahead-100:
                want=q.kind=='keep' or s.always or s.r.random()<s.fooled
                aim=max(0,e.speed)*.1+8+s.r.gauss(0,s.loose)*max(60,e.speed)
                if s.r.random()<s.misses*(max(60,e.speed)/150)**2: aim=-max(60,e.speed)*s.lag        # only notices once it's being eaten
                s.plan=[key,want,aim,ahead,False]
            s.plan[3]=ahead
            if s.plan[1] and ahead<=s.plan[2]: s.plan[4]=True
            if s.plan[4] and which==2 and e.eaten-e.fed>=59: s.plan[4]=False; s.plan[2]=min(s.plan[2],55)   # too soon: let it in a bit more
            back=s.plan[4]
        else: s.plan=None
        s.old.append(e.tie>0 and s.ties); back=back or s.old[max(0,len(s.old)-1-int(s.lag*50))]
        s.v+=((-1.8 if back else s.pace)-s.v)*.2
        turn=s.v*(1+s.r.gauss(0,s.wobble)); s.p.crankat=(s.p.crankat+turn*7.2)%360
        return dict(crank=turn*7.2)
def shred(seed,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=Shredder.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Feeder(p,seed=seed,**kw); k=0
    while p.g.DONE is None:
        k+=1; assert k<4000
        p.step(**bot.move(e))
        if shots: shots(p,e)
    return p.g.DONE.s,e.saved,e.lost,e.chokes,e.junk,k*.02
def one(job): return shred(job[0],**job[1])
if __name__=='__main__':
    from multiprocessing import Pool
    good=dict(pace=2,lag=.22,loose=.05,misses=.03,fooled=.05,wobble=.08); clumsy=dict(pace=1.4,lag=.6,loose=.25,misses=.35,fooled=.5,wobble=.3)
    tests=[('good',good),('average',{}),('clumsy',clumsy),('timid',dict(pace=.7)),('average, flat out',dict(pace=2.6)),('good, flat out',dict(good,pace=2.6)),
           ('good, saves nothing',dict(good,saves=False)),('good, saves lookalikes too',dict(good,always=True)),('good, ignores tie',dict(good,ties=False)),
           ('whirls, never backwards',dict(pace=3,saves=False,ties=False)),('does nothing',dict(pace=0,saves=False,ties=False))]
    with Pool(4) as pool:
        for name,kw in tests:
            d=pool.map(one,[(s,kw) for s in range(24)]); m=[S.mean(x[i] for x in d) for i in range(6)]
            print(f"shredder {name}: {m[0]:4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  junk {m[4]:.1f}  saved {m[1]:.1f}  lost {m[2]:.1f}  tie eaten {m[3]:.1f}  {m[5]:.0f}s")
