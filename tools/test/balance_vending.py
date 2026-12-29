"""Simulated Vending Machine players: shoving in rhythm against ones who ignore it."""
import random, statistics as S
class Sumo:
    """Shoves as it swings through upright, a bit late. aim: the lean they're happy with.
    react: seconds before they brace. heed: eases off when it hums.
    calm: shoves against the sway when it comes through faster than this (0.7 will tip it).
    metronome: shoves left, right at a fixed beat instead."""
    def __init__(s,p,late=.04,aim=.85,react=.2,brace=True,metronome=0,oneway=False,mash=0,heed=False,calm=0,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.wait=None; s.was=0; s.top=0; s.next=.5; s.way='r'; s.fear=0; s.peak=0
    def move(s,e):
        s.p.held=[]; btn=()
        if e.state=='ready':
            s.was=0; s.wait=None; s.peak=s.top=0
            return dict(btn=('r',)) if e.t>.6 else {}
        if e.state!='sumo': return {}
        beat=s.metronome or s.mash
        if beat:
            s.next-=.02
            if s.next<=0:
                s.next=beat*s.r.uniform(.9,1.1); btn=(s.way,)
                if not s.oneway: s.way='l' if s.way=='r' else 'r'
        elif s.late is not None:
            s.top=max(s.top,abs(e.lean)/e.edge)
            if e.lean*s.was<0 or (s.was==0 and e.lean!=0): s.wait=max(0,s.r.gauss(.03,s.late)); s.peak,s.top=s.top,0
            if e.lean: s.was=e.lean
            if s.wait is not None:
                s.wait-=.02
                if s.wait<=0:
                    s.wait=None; fast=abs(e.speed)/(e.sway*e.edge)
                    if s.calm and fast>s.calm: btn=('l' if e.speed>0 else 'r',)
                    elif s.peak<s.aim-(.25 if s.heed and e.kickIn<.7 else 0): btn=('r' if e.speed>0 else 'l',)
        s.fear=s.fear+.02 if abs(e.lean)/e.edge>.93 and e.lean*e.speed>0 else 0
        if s.brace and s.fear>s.react: s.p.held=['d']
        return dict(btn=btn)
def fight(seed,shots=None,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=Vending.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Sumo(p,seed=seed,**kw); k=0
    while p.g.DONE is None:
        k+=1; assert k<5000
        p.step(**bot.move(e))
        if shots: shots(p,e)
    return p.g.DONE.s,e.count,bool(e.tipped),k*.02,e.worth
if __name__=='__main__':
    for name,kw in (('good',dict(late=.03,react=.12,aim=.8,heed=True,calm=.62)),('average',dict(late=.07,aim=.72,react=.25,heed=True,calm=.66)),('clumsy',dict(late=.14,aim=.8,react=.4)),('timid',dict(late=.05,aim=.45)),
                    ('never stops, braces',dict(late=.05,aim=99)),('never stops, never braces',dict(late=.05,aim=99,brace=False)),
                    ('steady beat .7s',dict(metronome=.7,brace=False)),('steady beat .5s',dict(metronome=.5,brace=False)),
                    ('mashes both',dict(mash=.12)),('mashes one side',dict(mash=.15,oneway=True)),('does nothing',dict(late=None))):
        d=[fight(s,**kw) for s in range(10)]
        print(f"vending {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d)} to {max(x[0] for x in d)})  snacks {S.mean(x[1] for x in d):.0f} worth {S.mean(x[4] for x in d):.0f}  tipped {sum(x[2] for x in d)}/10  {S.mean(x[3] for x in d):.0f}s")
