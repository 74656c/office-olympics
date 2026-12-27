"""Coffee Carry with shaky, slow-reacting human hands. Trust this one for coffee."""
import balance_9am as m, random, math, statistics as S,sys
def carry(lag,seed,sway=4,shake=5,active=True,slow=True,P=.7,offset=0,G=1.4):
    p,e=m.new('Coffee',seed); r=random.Random(seed); f=n=0;k=0;h=[]
    while p.g.DONE is None:
        k+=1; n=n*.95+r.gauss(0,sway)*.31; h.append((e.surface,e.held-e.level))
        su,ti=h[-int(lag*50)-1] if len(h)>lag*50+1 else (0,0)   # what they saw a moment ago
        want=max(-22,min(22,-su*G/P))
        if active: f+=(want-f)*.12
        p.tilt=math.sin(math.radians(f+n+offset))+r.gauss(0,math.radians(shake))
        p.held=['a'] if k>60 and not(slow and (any(q.time and q.time<.25 for q in e.noises.values()))) else []
        p.step(); assert k<6000
    return p.g.DONE.s,e.coffee
A=lambda **k:(round(S.mean(x[0] for x in (carry(seed=s,**k) for s in range(10)))),round(100*S.mean(x[1] for x in (carry(seed=s,**k) for s in range(10)))))
P=float(sys.argv[1]) if len(sys.argv)>1 else 1.5
print('good',A(lag=.25,sway=2,shake=3,P=P),'average',A(lag=.4,P=P),'clumsy',A(lag=.6,sway=7,shake=8,P=P),'rushing',A(lag=.4,slow=False,P=P),'held crooked',A(lag=.4,offset=10,P=P),'never tilts',A(lag=1,active=False,P=P))
