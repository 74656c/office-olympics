"""Checks that every event's name and how-to lines fit on the intro card."""
from playdate_stub import PD
L=PD().L; bad=0
width=lambda font,s:L.eval(f'function(s) return Fonts.{font}:getTextWidth(s) end')(s)
for q in L.eval('Schedule.built()').values():
    c=q['class']
    for font,most,lines in (('big',396,[c.name]),('body',236,list(c.help.values()))):
        for s in lines:
            if width(font,s)>most: bad+=1; print(f'{c.id}: "{s}" is {width(font,s)} px, the most is {most}')
q=L.eval('Strings.printer')
for name in ('crank','shake','blow','press','wrong','slow'):
    for s in q[name].values():
        if width('body',s)>372: bad+=1; print(f'printer {name}: "{s}" is {width("body",s)} px, the most is 372')
print('text too wide:',bad)
