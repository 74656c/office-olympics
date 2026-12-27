"""Simulated players for Coffee Carry (rough) and Perfect Pour, by skill."""
import balance_9am as m, random, math, statistics as S
def carry(lag,seed,noise=2,slow=True,shots=None,active=True,pad=False,walk=True):
    p,e=m.new('Coffee',seed); r=random.Random(seed); f=0;n=0;k=0
    while p.g.DONE is None:
        k+=1; n=n*.95+r.gauss(0,noise)*.3
        if active: f+=(-e.lean-f)*min(1,.02/lag)
        p.tilt=math.sin(math.radians(f+n)) if not pad else 0.0
        h=['a'] if walk and not(slow and (any(q.time and q.time<.25 for q in e.noises.values()))) else []
        if pad: h.append('l' if e.lean+e.pad>4 else 'r' if e.lean+e.pad<-4 else 'x')
        p.held=h; p.step()
        if shots: shots(p,e)
        assert k<6000
    return p.g.DONE.s,p.g.DONE.n,e.clock
def pour(rate,err,seed,shots=None,lead=True,top=50):
    p,e=m.new('Pour',seed); r=random.Random(seed);k=0;mug=0
    while p.g.DONE is None:
        k+=1
        if e.mug!=mug: mug=e.mug; miss=r.gauss(0,err); back=False
        c=0
        if e.state=='pouring':
            air=sum(f[2]*48/e.shape(e.level) for f in e.falling.values()) if lead else 0
            flow=max(0,(e.angle-25)/50)**1.2*.6*48/e.shape(e.level); 
            if e.level+air+flow*.5*max(0,(e.angle-25))/(rate*.25)>=e.line+miss: back=True
            c=-rate*.02 if back else (rate*.02 if e.angle<top else 0)
        p.step(crank=c)
        if shots: shots(p,e)
        assert k<6000
    return p.g.DONE.s,p.g.DONE.n
if __name__=='__main__':
    A=lambda f,n=8:[f(s) for s in range(n)]
    for lag in (.1,.2,.35,.5): d=A(lambda s:carry(lag,s)); print('carry lag',lag,round(S.mean(x[0] for x in d)),d[0])
    for kw in (dict(slow=False),dict(active=False),dict(pad=True),dict(walk=False,active=False)): 
        try: d=A(lambda s:carry(.25,s,**kw)); print('carry',kw,round(S.mean(x[0] for x in d)),d[0])
        except AssertionError: print(kw,'never starts, as expected')
    for err in (.0,.03,.06,.1): print('pour err',err,round(S.mean(x[0] for x in A(lambda s:pour(360,err,s)))))
    print('pour ignoring the fall',round(S.mean(x[0] for x in A(lambda s:pour(360,0,s,lead=False)))),'full tilt',round(S.mean(x[0] for x in A(lambda s:pour(500,.03,s,top=75)))),'dribble',round(S.mean(x[0] for x in A(lambda s:pour(200,0,s,top=33)))))
