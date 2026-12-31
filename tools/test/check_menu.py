"""Walks the menu: Today's Shift and Arcade both save each event's best score."""
from playdate_stub import PD, OUT
from PIL import Image
p=PD(); L=p.L; shots=[]
L.execute('local go=Game.go; function Game.go(s) CUR=s go(s) end Game.title()')
press=lambda *b:[(p.step(btn=(x,)),p.step()) for x in b]
snap=lambda:(p.step(),shots.append(p.shot().copy()))
best=lambda i:L.eval(f'Save.events["{i}"]')
at=lambda s:L.eval(f'getmetatable(CUR)=={s}')
finish=lambda n:(L.execute(f'Game.eventDone(CUR and Game.day[Game.index].class,{n},"note")'),p.run(1))
def into_event():
    p.run(.5); press('a'); p.run(.1)
p.run(.1); snap()
# Arcade: the second event in the list
press('d'); snap(); press('a'); assert at('ArcadeScene'); snap(); press('d'); snap(); id=L.eval('CUR.events[CUR.row].class.id')
press('a'); assert at('IntroScene'); into_event(); finish(500); assert best(id)==500; snap()
press('a'); finish(300); assert best(id)==500                    # A plays it again; a worse score changes nothing
press('a'); finish(600); assert best(id)==600
press('b'); assert at('ArcadeScene') and L.eval('CUR.row')==2; snap()
press('u','u'); assert L.eval('CUR.row')==16; snap()             # wraps round
p.held=('d',); p.step(btn=('d',)); p.run(1); p.held=(); r=L.eval('CUR.row'); assert 5<=r<=10,r; snap()   # holding down scrolls
press('b'); assert at('TitleScene') and L.eval('CUR.row')==2
# Today's Shift: one go a day. Every event's score is saved, and the total
def to_event():
    while not at('IntroScene'): p.run(.1); assert not at('ResultsScene')
    into_event()
def play(score): to_event(); e=L.eval('Game.day[Game.index].class.id'); first=repr(L.eval('Game.index')); finish(score); return e
ids=lambda:[d['class'].id for d in L.eval('Game.day').values()]
press('d'); snap(); press('a'); assert at('TodayScene'); p.answer(); p.online=[('ann',8000),('bob',7000)]; p.run(.5); press('b')
assert L.eval('CUR.row')==3; press('a'); p.answer(); assert L.eval('Online.state')=='ready' and p.posts==(); snap()   # the scoreboard, before playing
assert L.eval('Save.shift()') is None; p.run(.5); press('b'); p.online=None
press('d'); assert L.eval('CUR.row')==1; press('a')
for k in (1,2): e=play(700+k); assert best(e)==700+k; press('a')
while not at('IntroScene'): p.run(.1)
plan=ids(); L.execute('MENU["quit shift"]()'); p.run(.1); snap()                         # quit before an event: nothing lost
press('a'); p.run(.1); assert L.eval('Game.index')==3 and ids()==plan and L.eval('Game.total()')==1403
to_event(); L.execute('MENU["quit shift"]()'); p.run(.1)                                  # quit during one: it counts as 0
press('a'); p.run(.1); assert L.eval('Game.index')==4 and L.eval('Game.scores[3].score')==0
n=3
while n<9: n+=1; play(700+n); press('a')
total=1403+sum(700+i for i in range(4,10)); p.run(.1); assert at('ResultsScene') and L.eval('Save.shift().total')==total==L.eval('Save.bestShift')
p.answer(); p.answer(); p.run(1); snap(); press('a'); assert at('TodayScene') and L.eval('Online.state')=='loading'; snap()
p.answer(); p.answer(); assert L.eval('Online.state')=='failed' and not L.eval('Save.shift().posted'); snap()             # not in Catalog
p.run(.5); press('b'); assert at('TitleScene'); snap(); press('a'); assert at('TodayScene')                             # no second go
p.answer(); p.answer(); p.online=[(f'player{i}',9000-i*150) for i in range(14)]; p.run(.5); press('b','a'); p.answer(); p.answer()   # the board turns up: posted now
assert p.posts==(total,) and L.eval('Save.shift().posted'); snap()
p.run(.5); press('b','a'); p.answer(); assert p.posts==(total,) and p.waiting==()                                        # but only once
# History: today's is there with its rank, and older days behind it
assert L.eval('#History')==1 and L.eval('History[1].rank')==15 and L.eval('History[1].total')==total
L.execute('for d=1,2 do table.insert(History,1,{day=20251231-d,total=8000-d*3000,scores={900,900,900,900,900,900,900,900,900},events={"hat","coffee","printer","soup","pencil","ball","shredder","gone","home"}}) end')
p.run(.5); press('l'); snap(); press('l'); snap(); press('l'); snap(); press('l'); assert L.eval('CUR.back')==3   # stops at the oldest
press('r','r','r','r'); assert L.eval('CUR.back')==0 and at('TodayScene')
p.run(.5); press('b'); p.day+=1; p.run(.1); snap(); assert L.eval('Save.shift()') is None
L.execute('Save.rank(1)'); assert L.eval('History[#History].rank')==15                                                   # yesterday's rank is final
# Everyone gets the same shift, however they play it
def seeds(burn):
    q=PD(); q.L.execute('Game.title() local new=Rng.new; SEEDS={} function Rng.new(s) SEEDS[#SEEDS+1]=s return new(s) end Game.startShift("daily")')
    q.L.execute(f'for i=1,9 do local e=Game.day[Game.index] Game.playEvent(e) local r=Rng.new(1) for _=1,{burn} do r:next() end Save.finishEvent(0) Game.nextEvent() end'); return list(q.g.SEEDS.values())
assert seeds(0)==seeds(7) and len(set(seeds(0)))>=11
for c in L.eval('Schedule.built()').values():                      # everything fits beside the scores and the badge
    w=L.eval('function(s) return Fonts.body:getTextWidth(s) end')(c['class'].name); assert w<=192,(c['class'].name,w)
for g in list(L.eval('Strings.arcade.grades').values()): w=L.eval('function(s) return Fonts.small:getTextWidth(s) end')(g); assert w<=140,(g,w)
# Reset, from the Playdate's menu, halfway through an event
def ask(): L.execute('MENU["reset scores"]()'); p.run(.1); assert at('ResetScene')
def hold(sec): p.held=('a',); p.step(btn=('a',)); p.run(sec); p.held=()
L.execute('Game.startShift("arcade",Schedule.built()[2])'); p.run(.1); into_event(); was=best(id); assert was
p.held=('a',); ask(); p.run(2.5); assert best(id)==was          # A still down from the menu doesn't count
p.held=(); p.run(.1); hold(.9); snap(); p.run(1); assert best(id)==was and L.eval('CUR.fed')==0   # let go early
press('b'); assert at('TitleScene') and best(id)==was
ask(); hold(1.7); snap(); assert best(id) is None and L.eval('next(Save.events)') is None and L.eval('Save.seen')[id]
p.run(2); assert at('TitleScene')
L.execute('Save.beginShift() Save.beginEvent(1)'); L.execute('Save.reset()'); assert L.eval('Save.shift().started')==1 and L.eval('#History')==0   # reset isn't another go
W=Image.new('L',(3*404,-(-len(shots)//3)*244),128)
for i,s in enumerate(shots): W.paste(s,(i%3*404,i//3*244))
W.save(OUT+'/menu.png')
for a in (*L.eval('Strings.title.about').values(),*L.eval('Strings.title.menu').values()): w=L.eval('function(s) return Fonts.small:getTextWidth(s) end')(a); assert w<=194,(a,w)
print('menu ok: arcade saves bests, today is one go and posts once, reset needs a full hold')
