"""Tiny stand-in for the Playdate runtime. Unknown API names raise errors."""
import os, glob, re
from lupa.lua54 import LuaRuntime
from PIL import Image, ImageDraw, ImageChops
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','source','')
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out'); os.makedirs(OUT,exist_ok=True)
class PD:
    def __init__(s, store=None):
        s.L=LuaRuntime(unpack_returned_tuples=True); s.ms=1000; s.crank=0.0; s.docked=False; s.btn=set(); s.store=store; s.notes=[]
        s.scr=Image.new('1',(400,240),1); s.clip=None; s.fillv=('c',0); s.mode='copy'; s.lwid=1; s.seen=set()
        g=s.L.globals(); s.g=g
        g.py=s
        s.L.execute('''
        local function strict(name,t) return setmetatable(t,{__index=function(_,k) error("no API "..name.."."..tostring(k),2) end}) end
        local I={} I.__index=function(_,k) return I[k] or error("no image method "..k,2) end
        function I:draw(x,y,flip) py.img(self.p,x,y,flip) end
        function I:getSize() return py.size(self.p) end
        local T={} T.__index=function(_,k) return T[k] or error("no table method "..k,2) end
        function T:getImage(n) assert(math.type(n)=="integer" and n>=1 and n<=self.n,"bad frame "..tostring(n)); return setmetatable({p=py.frame(self.p,n)},I) end
        local F={} F.__index=function(_,k) return F[k] or error("no font method "..k,2) end
        function F:getTextWidth(s) return py.tw(self.p,s) end
        function F:getHeight() return py.fh(self.p) end
        function F:drawText(s,x,y) py.dt(self.p,s,x,y) end
        local gfx=strict("graphics",{kImageUnflipped=0,kImageFlippedX=1,kImageFlippedY=2,kImageFlippedXY=3,kColorBlack=0,kColorWhite=1,kDrawModeCopy="copy",kDrawModeFillWhite="white",kLineCapStyleRound=1,kLineCapStyleButt=0,
          image=strict("image",{new=function(p) return setmetatable({p=py.load(p)},I) end}),
          imagetable=strict("imagetable",{new=function(p) local q,n=py.loadt(p); return setmetatable({p=q,n=n},T) end}),
          font=strict("font",{new=function(p) return setmetatable({p=py.loadf(p)},F) end}),
          setColor=function(c) py.color(c) end,setPattern=function(p) assert(#p==8); py.pattern(p) end,
          setLineWidth=function(w) py.lw(w) end,setLineCapStyle=function() end,setImageDrawMode=function(m) py.dm(m) end,
          clear=function(c) py.clear(c) end,setClipRect=function(a,b,c,d) py.setclip(a,b,c,d) end,clearClipRect=function() py.setclip() end,setDrawOffset=function(x,y) py.offset(x,y) end})
        for _,n in ipairs{"fillRect","fillRoundRect","drawRoundRect","fillCircleAtPoint","drawLine","fillTriangle"} do gfx[n]=function(...) py.shape(n,...) end end
        local syn={setADSR=function() end,playNote=function(_,p,v,l,w) assert(p and v and l); if w then py.book(p,w) else py.note(p) end end}
        playdate=strict("playdate",{graphics=gfx,kButtonA="a",kButtonB="b",kButtonUp="u",kButtonDown="d",kButtonLeft="l",kButtonRight="r",startAccelerometer=function() ACC=true end,stopAccelerometer=function() ACC=false end,readAccelerometer=function() if ACC then return py.gx(),1,0 end end,buttonIsPressed=function(b) return py.isheld(b) end,
          display=strict("display",{setRefreshRate=function() end}),
          sound=strict("sound",{kWaveSquare=1,kWaveTriangle=2,kWaveNoise=3,getCurrentTime=function() return py.now()/1000 end,micinput=strict("micinput",{requestAccess=function() end,startListening=function() py.micon=py.hasmic; if py.hasmic then return true,"device" end return false end,stopListening=function() py.micon=false end,getLevel=function() assert(py.micon,"not listening"); return py.mic end}),synth=strict("synth",{new=function() return syn end}),
            sampleplayer=strict("sampleplayer",{new=function(p) if not py.haswav(p) then return nil,"No such file" end
              return {setVolume=function(_,v) assert(v) end,play=function() py.filenote(p) end,stop=function() end,playAt=function(_,w) py.book(p,w) end} end})}),
          datastore=strict("ds",{read=function() return nil end,write=function(t) assert(type(t)=="table") end}),
          isSimulator=true,getGMTTime=function() return {year=2026,month=1+py.day//28%12,day=1+py.day%28,hour=9,minute=30,second=0} end,
          scoreboards=strict("scoreboards",{addScore=function(b,v,f) assert(math.type(v)=="integer" and v>0); py.board("add",b,v,f) end,getScores=function(b,f) py.board("get",b,0,f) end}),
          getTime=function() return {year=2026,month=1+py.day//28%12,day=1+py.day%28} end,getCurrentTimeMilliseconds=function() return py.now() end,
          isCrankDocked=function() return py.isdocked() end,getCrankPosition=function() return py.crankpos()%360 end,getCrankChange=function() local c=py.takecrank() return c,c end,
          buttonJustPressed=function(b) return py.pressed(b) end,
          getSystemMenu=function() return {addMenuItem=function(_,t,f) assert(#t>0 and f); MENU=MENU or {}; MENU[t]=f end} end})
        ''')
        g['import']=s.imp
        s.imp('main')
    def imp(s,n):
        if n.startswith('CoreLibs') or n in s.seen: return
        s.seen.add(n); s.L.execute('local f=assert(loadfile("%s")) f()'%(SRC+n+'.lua'))
    def now(s): return int(s.ms)
    def isdocked(s): return s.docked
    def takecrank(s): c=s.crank; s.crank=0.0; return c
    def pressed(s,b): return b in s.btn
    def haswav(s,p): return os.path.exists(SRC+p+'.wav')
    def book(s,p,w): s.booked=getattr(s,"booked",[]); s.booked.append((s.ms/1000,w,p))
    def filenote(s,p): s.notes.append((s.ms,p))
    online=None; waiting=(); posts=()   # online: None for a game that isn't in Catalog, or the list of (player, score) on the board
    def board(s,what,name,value,f): s.waiting=(*s.waiting,(what,name,value,f))
    def answer(s):
        """The server replies to everything asked so far."""
        w,s.waiting=s.waiting,()
        assert len(w)<=1,'one call at a time'
        for what,name,value,f in w:
            if s.online is None: f(s.L.eval('{code="ERROR",message="Bad response from server."}'),None); continue
            if what=='add': s.posts=(*s.posts,value); s.online.append(('you',value))
            s.online.sort(key=lambda x:-x[1]); rows=''.join(f'{{rank={i+1},player="{n}",value={v}}},' for i,(n,v) in enumerate(s.online) if i<10 or n=='you')
            f(s.L.eval('{code="OK"}'),s.L.eval('{lastUpdated=1,scores={'+rows+'}}') if what=='get' else s.L.eval(f'{{rank={[n for n,_ in s.online].index("you")+1},player="you",value={value}}}'))
    day=0 # moves on after each shift, so Today's Shift changes
    mic=0.0; hasmic=True; micon=False
    held=(); tilt=0.0; crankat=0.0
    def crankpos(s): return s.crankat
    def gx(s): return s.tilt
    def isheld(s,b): return b in s.held
    def note(s,p): s.notes.append((s.ms,p))
    def load(s,p): return Image.open(SRC+p+'.png').convert('RGBA')
    def loadt(s,p):
        f=glob.glob(SRC+p+'-table-*.png')[0]; w,h=map(int,re.findall(r'-(\d+)-(\d+)\.png',f)[0]); im=Image.open(f).convert('RGBA')
        return (im,w,h),(im.width//w)*(im.height//h)
    def frame(s,t,n): im,w,h=t; c=im.width//w; n-=1; return im.crop((n%c*w,n//c*h,n%c*w+w,n//c*h+h))
    def loadf(s,p):
        t,n=s.loadt(p); W={}
        i=0
        for l in open(SRC+p+'.fnt').read().splitlines():
            if l.startswith('tracking='): continue
            k,w=l.rsplit(' ',1)
            i+=1
            if k=='space': W[' ']=(int(w),None)
            else: W[k]=(int(w),s.frame(t,i))
        return [W,t[2]]
    def tw(s,f,x): return sum(f[0][c][0] for c in x)
    def fh(s,f): return f[1]
    def dt(s,f,x,X,Y):
        for c in x:
            w,i=f[0][c]
            if i: s.img(i,X,Y)
            X+=w
    def size(s,i): return i.size
    def dm(s,m): s.mode=m
    def lw(s,w): s.lwid=int(w)
    def color(s,c): s.fillv=('c',c)
    def pattern(s,p): s.fillv=('p',[p[i] for i in range(1,9)])
    def clear(s,c): s.scr.paste(c,(0,0,400,240))
    def setclip(s,*a): s.clip=a or None
    def put(s,src,m):
        if s.clip:
            x,y,w,h=map(int,s.clip); k=Image.new('1',(400,240),0); k.paste(1,(x,y,x+w,y+h)); m=ImageChops.logical_and(m,k)
        s.scr.paste(src,(0,0),m)
    off=(0,0)
    def offset(s,x,y): s.off=(int(x),int(y))
    def img(s,i,x,y,flip=None):
        x,y=x+s.off[0],y+s.off[1]
        if (flip or 0)&1: i=i.transpose(Image.FLIP_LEFT_RIGHT)
        if (flip or 0)&2: i=i.transpose(Image.FLIP_TOP_BOTTOM)
        x,y=int(x),int(y); m=Image.new('1',(400,240),0); m.paste(i.getchannel('A').convert('1'),(x,y))
        if s.mode=='white': src=Image.new('1',(400,240),1)
        else: src=Image.new('1',(400,240),1); src.paste(i.convert('L').convert('1',dither=0),(x,y))
        s.put(src,m)
    def shape(s,n,*a):
        m=Image.new('1',(400,240),0); d=ImageDraw.Draw(m); a=[round(v) for v in a]
        for i in range({'drawLine':4,'fillTriangle':6}.get(n,2)): a[i]+=s.off[i%2]
        if n=='fillRect': d.rectangle((a[0],a[1],a[0]+a[2]-1,a[1]+a[3]-1),fill=1)
        elif n=='fillRoundRect': d.rounded_rectangle((a[0],a[1],a[0]+a[2]-1,a[1]+a[3]-1),a[4],fill=1)
        elif n=='drawRoundRect': d.rounded_rectangle((a[0]-1,a[1]-1,a[0]+a[2],a[1]+a[3]),a[4],outline=1,width=s.lwid)
        elif n=='fillCircleAtPoint': d.ellipse((a[0]-a[2],a[1]-a[2],a[0]+a[2],a[1]+a[2]),fill=1)
        elif n=='drawLine': d.line(a,fill=1,width=s.lwid)
        elif n=='fillTriangle': d.polygon(a,fill=1)
        k,v=s.fillv
        if k=='c': src=Image.new('1',(400,240),v)
        else:
            src=Image.new('1',(400,240)); t=Image.frombytes('1',(8,8),bytes(v))
            for y in range(0,240,8):
                for x in range(0,400,8): src.paste(t,(x,y))
        s.put(src,m)
    def step(s,crank=0.0,btn=()):
        s.crank=float(crank); s.btn=set(btn); s.ms+=20; s.g.playdate.update(); s.btn=set()
    def run(s,sec,**k):
        for _ in range(int(sec*50)): s.step(**k)
    def shot(s): return s.scr.convert('L')
