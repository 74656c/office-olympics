"""Simulated Paper Ball players: shaky timing and a rough eye for the wind."""
import math, random, statistics as S
def lands(e,angle,v,wind):
    """Where it comes down to rim height, and when it passes the blocker and how high."""
    hx,hy=e.x+24,154; a=math.radians(angle); vx,vy=math.cos(a)*v,math.sin(a)*v; t=(vy+math.sqrt(vy*vy+2*420*(168-hy)))/420
    u=max(0,(258-hx)/(vx+wind*.35)); return hx+vx*t+wind*t*t/2, u, hy-vy*u+210*u*u
class Shooter:
    """late: seconds off when letting go. eye: how much of the wind they allow for, and how far they misjudge the
    distance in pixels. spot: where they stand. wary: waits until the blocker won't be in the way.
    fixed: always holds this long. tap: never holds."""
    def __init__(s,p,late=.03,eye=(.9,6),spot=100,wary=True,fixed=None,hot=None,seed=0):
        # hot: where they move to once they have two in a row
        s.__dict__.update(locals()); s.r=random.Random(seed); s.shot=0; s.hold=None
    def move(s,e):
        s.p.held=[]
        if e.state=='charging':
            if e.held<s.hold: s.p.held=['a']
            return {}
        if e.state!='aiming': s.shot=0; return {}
        if s.shot!=e.shot: s.shot=e.shot; s.wait=s.r.uniform(1,1.8); s.settled=False; s.place=s.hot if s.hot and e.streak>1 else s.spot; s.want=s.r.gauss(62,4)
        if abs(e.x-s.place)>3 and not s.settled: s.p.held=['l' if e.x>s.place else 'r']; return {}
        s.settled=True
        angle=60+22*math.sin(e.phase+e.pace(e)*.02)
        if e.t<s.wait or abs(angle-s.want)>3: return {}
        if s.fixed is not None: s.hold=s.fixed
        else:
            guess=e.wind*s.eye[0]; goal=336+s.r.gauss(0,s.eye[1]*(336-e.x)/200)
            v=min(range(200,421),key=lambda q:abs(lands(e,angle,q,guess)[0]-goal)); s.hold=(v-200)/220*e.chargeTime(e)
            if e.kind.block and s.wary and e.t<6.5:
                u,y=lands(e,angle,v,guess)[1:]; when=e.jumpIn-s.hold-u
                if y>216-114-52 and (-.65<when<0 or -.65<when+1.75<0): return {}
            s.hold=max(.02,s.hold+s.r.gauss(0,s.late))
        return dict(btn=('a',))
def game(seed,idle=False,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=PaperBall.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Shooter(p,seed=seed,**kw); k=0
    while p.g.DONE is None:
        k+=1; assert k<5000
        p.step(**({} if idle else bot.move(e)))
        if shots: shots(p,e)
    return p.g.DONE.s,e.made,k*.02,[int(x>0) for x in e.results.values()]
if __name__=='__main__':
    skill=dict(good=dict(late=.03,eye=(.9,5)),average=dict(late=.06,eye=(.7,10)),clumsy=dict(late=.1,eye=(.4,18),wary=False))
    tests=[(f'{n}, {w}',dict(k,spot=x)) for n,k in skill.items() for w,x in (('up close',165),('middle',110),('far back',60))]
    tests+=[(f'{n}, back then {w} on a streak',dict(k,spot=60,hot=x)) for n,k in skill.items() for w,x in (('close',165),('middle',110))]
    for name,kw in tests+[('good, ignores blocker',dict(skill['good'],spot=60,wary=False)),('good, ignores wind',dict(late=.03,eye=(0,5),spot=60)),('same power always',dict(fixed=.8,spot=100)),('just taps',dict(fixed=.02)),('does nothing',dict(idle=True))]:
        d=[game(s,**kw) for s in range(40)]
        print(f"ball {name}: {S.mean(min(1000,x[0]) for x in d):4.0f}  made {S.mean(x[1] for x in d):.1f}/5  each {[round(S.mean(x[3][i] for x in d),1) for i in range(5)]}  {S.mean(x[2] for x in d):.0f}s")
