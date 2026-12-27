"""Plays three burritos, logs display on/off times. Writes out/mw.png."""
from playdate_stub import PD, OUT
from PIL import Image
p=PD();L=p.L; shots=[]
L.execute('Game.go(Microwave.new(Rng.new(7)))'); L.execute('local go=Game.go; function Game.go(s) CUR=s; go(s) end')
c=None
L.execute('local n=Microwave.startRound; function Microwave:startRound() M=self n(self) end Game.go(Microwave.new(Rng.new(7)))')
p.step(); m=p.g.M
for r in (1,2,3):
    p.run(.4); shots.append(p.shot().copy()); 
    while m.state!='cooking': p.step()
    log=[];last=None;snapped=False
    while m.left>.12:
        p.step(); on=m.displayOn(m)
        if on!=last: log.append(('on' if on else 'OFF')+f'@{m.left:.2f}'); last=on
        if r>1 and not on and m.left<1.2 and not snapped: shots.append(p.shot().copy()); snapped=True
    p.step(btn=('a',)); print(r,'start back',round(m.back,2),' '.join(log[-9:]),'->',m.gained)
    if r<3:
        while m.round==r: p.step()
W=Image.new('L',(1212,488),128)
for i,s in enumerate(shots): W.paste(s,(i%3*404,i//3*244))
W.save(OUT+'/mw.png')
