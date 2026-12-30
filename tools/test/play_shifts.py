"""Plays Today's Shift on several days and checks the flow."""
from playdate_stub import PD, OUT
from PIL import Image
import collections, balance_chair, balance_vending, balance_ball, balance_stamp, balance_shredder, balance_soup, balance_home, balance_printer, sys
HOW_MANY=int(sys.argv[1]) if len(sys.argv)>1 else 6   # shifts to play; run a few copies at once to go quicker
p=PD(); p.day=37*int(sys.argv[2]) if len(sys.argv)>2 else 0; L=p.L; g=p.g
L.execute('local go=Game.go; function Game.go(s) CUR=s go(s) end Game.title()')
for c in ('Elevator','HatTrick','Coffee','Pour','Microwave','Plane','Chair','Pencil','Cooler','Vending','PaperBall','StampDuty','Shredder','Soup','HomeTime','PrinterError'): L.execute(f'REAL_{c}={c}.draw; {c}.draw=function(s) if not FAST then REAL_{c}(s) end end')
kinds=['Elevator','HatTrick','Coffee','Pour','Microwave','Plane','Chair','Pencil','Cooler','Vending','PaperBall','StampDuty','Shredder','Soup','HomeTime','PrinterError','ClockScene','IntroScene','ScoreScene','ResultsScene','TodayScene','TitleScene']
kind=lambda:next(k for k in kinds if L.eval(f'getmetatable(CUR)=={k}'))
shots=[];seen=set();first=collections.Counter();n=0
L.globals().FAST=True
F=[0.0,False]
sumo=balance_vending.Sumo(p,aim=.8,react=.12,heed=True,calm=.62)
fixer=balance_printer.Fixer(p)
catcher=balance_home.Catcher(p)
eater=balance_soup.Eater(p)
feeder=balance_shredder.Feeder(p)
clerk=balance_stamp.Clerk(p)
shooter=balance_ball.Shooter(p,spot=60)
driver=balance_chair.Driver(p,lag=.2,wobble=4)
def act(k,e):
    if k=='TitleScene' or k=='ScoreScene' and e.t>1 or k in ('ResultsScene','TodayScene') and e.t>1: return dict(btn=('a',))
    if k=='IntroScene' and e.t>.4: return dict(btn=('a',))
    if k=='Elevator' and e.state=='running':
        nxt=[s for s in e.signs.values() if s>e.x]
        if not e.air and (nxt and nxt[0]-e.x<e.speed*.27 or 42.5-e.x<.4): return dict(btn=('b',))
        if n%7==0: return dict(btn=('a',))
    if k=='HatTrick' and e.state=='swinging':
        p.crankat+=8.6
        return dict(crank=8.6,btn=('r',) if e.t>3 and 306<p.crankat%360<316 else ())
    p.held=['a'] if k=='Coffee' and not any(q.time and q.time<.25 for q in e.noises.values()) else []
    if k=='Coffee':
        import math; F[0]+=(-e.surface*.9-F[0])*.1; p.tilt=math.sin(math.radians(F[0]))
    if k=='Pour' and e.state=='pouring':
        if e.angle==0 and e.level==0: F[1]=False
        air=sum(f[2]*48/e.shape(e.level) for f in e.falling.values()); fl=max(0,(e.angle-25)/50)**1.2*.6*48/e.shape(e.level)
        if e.level+air+fl*.5*max(0,e.angle-25)/90>=e.line: F[1]=True
        return dict(crank=-7 if F[1] else (7 if e.angle<50 else 0))
    if k=='Microwave' and e.state=='cooking' and e.left<.2: return dict(btn=('a',))
    if k=='Chair': return driver.move(e)
    if k=='Vending': return sumo.move(e)
    if k=='PaperBall': return shooter.move(e)
    if k=='StampDuty': return clerk.move(e)
    if k=='PrinterError': return fixer.move(e)
    if k=='HomeTime': return catcher.move(e)
    if k=='Soup': return eater.move(e)
    if k=='Shredder': return feeder.move(e)
    if k=='Cooler':
        if e.state=='lifting' and n%7==0: return dict(btn=('a' if n%14 else 'b',))
        p.held=['a'] if e.state=='flying' and e.angle<175-50*(e.air-e.t) else []
    if k=='Pencil' and e.state=='sharpening': return dict(crank=e.limit(e)*.85*.02)
    if k=='Plane':
        if e.state=='ready' and e.t>.5: return dict(crank=20)
        if e.state=='flying': return dict(crank=max(-3,min(3,(e.nose-5)/.35)))
    return {}
shifts=0;path=[]
while shifts<HOW_MANY:
    n+=1; assert n<20000*6; k=kind();e=g.CUR
    if not path or path[-1]!=k: path.append(k)
    key=None
    if k=='IntroScene' and e.t>.35: key='i'+e.entry['class'].id+str(e.full)
    if k=='ScoreScene' and e.t>.9: key='s'+e.note[:4]+str(e.score>0)
    if k=='ResultsScene' and e.t>.9: key='r'
    if k=='ClockScene' and .3<e.t<.4: key='c'
    if key and key not in seen: L.globals().FAST=False; 
    p.step(**act(k,e)) if not(key and key not in seen) else p.step()
    if key and key not in seen: seen.add(key); shots.append(p.shot().copy()); L.globals().FAST=True
    if k=='TodayScene' and kind()=='TitleScene':
        shifts+=1; p.day+=1; print([x for x in path if x in kinds[:16]],g.Game.total(),'of',1000*len(g.Game.day),'by frame',n); first[path[2] if 0 else [x for x in path if x in kinds[:16]][0]]+=1; path=[]
print(first)
L.globals().FAST=False
p.run(.1); p.step(btn=('u',)); p.step(btn=('a',)); [p.step(btn=('d',)) for _ in range(3)]; p.step(); shots.append(p.shot().copy())
W=Image.new('L',(1616,((len(shots)+3)//4)*244),128)
for i,s in enumerate(shots): W.paste(s,(i%4*404,i//4*244))
W.save(OUT+(f'/shift-{sys.argv[2]}.png' if len(sys.argv)>2 else '/shift.png'))
