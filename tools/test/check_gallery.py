"""Opens every screen in the gallery, checks each gets where it should and leaves nothing behind."""
from playdate_stub import PD, OUT
from PIL import Image
p=PD(); L=p.L; L.execute('local go=Game.go; function Game.go(s) CUR=s go(s) end Game.title()')
STATE='''local n=0 local s="" for k,v in pairs(Save) do if type(v)~="function" and type(v)~="table" then s=s..k..tostring(v) end end
 for _,t in ipairs{Save.events,Save.seen,History} do for _ in pairs(t) do n=n+1 end end return s..n..tostring(Save.today)..Online.state..Game.mode..tostring(Mic.on)'''
before=L.execute(STATE); p.run(.1); p.step(btn=('b',)); p.step(); assert L.eval('getmetatable(CUR)==Gallery')
n=L.eval('Gallery.count()'); shots=[]; bad=[]
for i in range(n):
    name=L.eval('CUR:name()')
    if L.eval('Gallery.unreached'): bad.append(name)
    L.execute('CUR.label=0'); p.step(); s=p.shot().copy(); shots.append((name,s))
    p.step(btn=('a',)); p.run(.3); p.step(btn=('a',))            # let it move for a moment
    p.step(btn=('r',))
assert L.eval('CUR.at')==1; p.step(btn=('d',)); assert L.eval('CUR.at')>1; p.step(btn=('u',)); assert L.eval('CUR.at')==1
p.step(btn=('b',)); p.step(); assert L.eval('getmetatable(CUR)==TitleScene') and L.execute(STATE)==before
assert not p.notes,'it made a sound'
from PIL import ImageDraw
for k in range(0,n,30):
    W=Image.new('L',(5*404,6*260),128); d=ImageDraw.Draw(W)
    for i,(name,s) in enumerate(shots[k:k+30]): W.paste(s,(i%5*404,i//5*260)); d.text((i%5*404+4,i//5*260+243),name,fill=255)
    W.save(OUT+f'/gallery-{k//30}.png')
print(n,'screens; not reached:',bad or 'none')
