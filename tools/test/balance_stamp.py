"""Simulated Stamp Duty players: loose rhythm against ones who mash. Also checks the music stays on the beat."""
import random, statistics as S
KEYS={1:'a',2:'b',3:'l',4:'r'}
class Clerk:
    """loose: seconds off the beat. slips: chance of the wrong button. fooled: chance of stamping a DO NOT STAMP.
    skips: chance of not getting to one. mash: presses this often instead, any button or the one in 'only'."""
    def __init__(s,p,loose=.03,slips=.01,fooled=.03,skips=.01,late=0,mash=0,only=None,all4=False,seed=0):
        s.__dict__.update(locals()); s.r=random.Random(seed); s.song=None; s.next=0
    def move(s,e):
        if e.now is None or e.ending is not None: s.song=None; return {}
        if s.song is None:
            s.song=[]
            for n in e.notes.values():
                if n.button==5: go,key=s.r.random()<s.fooled,s.r.choice('ablr')
                else: go,key=s.r.random()>=s.skips,(s.r.choice('ablr') if s.r.random()<s.slips else KEYS[n.button])
                if go: s.song.append((n.time+s.late+s.r.gauss(0,s.loose),key))
            s.song.sort(); s.next=2
        now=e.now+.01; btn=[]
        if s.mash:
            if now>s.next: s.next=now+s.mash*s.r.uniform(.9,1.1); btn=list('ablr') if s.all4 else [s.only or s.r.choice('ablr')]
        else:
            while s.song and s.song[0][0]<=now: btn.append(s.song.pop(0)[1])
        return dict(btn=tuple(btn))
def song(seed,idle=False,shots=None,hiccup=False,**kw):
    from playdate_stub import PD
    p=PD(); p.L.execute('Game.eventDone=function(c,s,n) DONE={s=s,n=n} end')
    p.L.execute(f'EV=StampDuty.new(Rng.new({seed})) Game.go(EV)'+('' if shots else ' EV.draw=function() end'))
    p.step(); e=p.g.EV; bot=Clerk(p,seed=seed,**kw); k=0; r=random.Random(seed)
    while p.g.DONE is None:
        k+=1; assert k<5000
        if hiccup and r.random()<.1: p.ms+=r.choice([15,40,60])          # slow frames
        p.step(**({} if idle else bot.move(e)))
        if shots: shots(p,e)
    return p.g.DONE.s,e.best,e.total,k*.02,p,e
if __name__=='__main__':
    p,e=song(1,hiccup=True)[4:]
    due=sorted({round(e.slotTime(e,i)+e.start,3) for i in range(e.slots)})
    print('music notes booked',len(p.booked),'| furthest off the beat',f'{max(min(abs(w-d) for d in due) for _,w,_ in p.booked)*1000:.1f} ms | booked too late',sum(w<t for t,w,_ in p.booked))
    for name,kw in (('good',dict(loose=.025)),('average',dict(loose=.045,slips=.05,fooled=.15,skips=.03)),('clumsy',dict(loose=.075,slips=.12,fooled=.35,skips=.1)),
                    ('good, always 60ms late',dict(loose=.025,late=.06)),('mashes at random',dict(mash=.15)),('mashes A',dict(mash=.12,only='a')),('mashes all four',dict(mash=.12,all4=True)),('does nothing',dict(idle=True))):
        d=[song(s,**kw) for s in range(12)]
        print(f"stamp {name}: {S.mean(x[0] for x in d):4.0f} (from {min(x[0] for x in d):.0f} to {max(x[0] for x in d):.0f})  best run {S.mean(x[1] for x in d):.0f} of {S.mean(x[2] for x in d):.0f}  {S.mean(x[3] for x in d):.0f}s")
