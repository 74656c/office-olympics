"""Paper Plane throws at different skill levels."""
from playdate_stub import PD
import random,statistics as S
def fly(policy,seed,power):
    p=PD(); L=p.L
    L.execute('RES=nil Game.eventDone=function(c,s) RES=s end')
    P=L.eval(f'Plane.new(Rng.new({seed}))'); ds=[];ts=[]
    rnd=random.Random(seed)
    for th in range(3):
        P.nose=8;P.launch(P,power);t=0;noise=0
        while P.state=='flying':
            if int(t*50)%10==0: noise=rnd.uniform(-1,1)
            P.t+=.02; want=policy(P,t,noise)
            if want is not None and P.t>.35: P.nose=max(P.nose-1.05*4,min(P.nose+1.05*4,max(-50,min(50,want))))
            for _ in range(2):
                P.fly(P,.01)
                if P.y<=0: P.land(P);break
            t+=.02
        ds.append(P.x);ts.append(t);
        if th<2:P.startThrow(P)
    return max(ds),S.mean(ts)
import math
def path(P): return math.degrees(math.atan2(P.vy,P.vx))
pol={'hands off':lambda P,t,n:None,'human':lambda P,t,n:(lambda q:(q.append(P.nose+0),P.nose+max(-1.4,min(1.4,(6+5*n-P.nose)*.12)))[1])([]),'sloppy':lambda P,t,n:4+14*n,'steady 2':lambda P,t,n:2+2*n,'steady 6':lambda P,t,n:6+2*n,'level':lambda P,t,n:0,
'good':lambda P,t,n:path(P)+8+2*n if P.y<2.5 else path(P)+5+2*n,'expert':lambda P,t,n:path(P)+(9 if P.y<1 else 7) if P.y<4.6 else -4}
for k,f in pol.items():
    for pw in (0.6,1):
        r=[fly(f,s,pw) for s in range(1,13)]
        print(f'{k:10} power {pw}: best-of-3 avg {S.mean(a for a,_ in r):5.1f} m  max {max(a for a,_ in r):5.1f}  flight {S.mean(b for _,b in r):4.1f}s')
