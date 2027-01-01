"""Builds every prop. Usage: python3 tools/gen_models.py [name ...]. Replace any assets/models/<name>.glb with your own:
keep the node names listed here (parts) and use the material names from assets/materials.json, or bring your own materials."""
import re
import sys, math, random
sys.path.insert(0,__file__.rsplit('/',1)[0])
from modelkit import *
D={}
def model(f): D[f.__name__]=f; return f
def leg(m,mat,x,y,h,r=.022): m.lathe(mat,[(0,0),(r*.7,0),(r*.8,h*.08),(r*.55,h*.14),(r*.9,h*.45),(r*1.15,h*.7),(r*.6,h*.78),(r*1.2,h*.84),(r*1.2,h),(0,h)],x,y,0,seg=16)
@model
def piano(m):
    w='wood_dark'
    m.box(w,0,.12,.1,1.5,.42,1.15,.01).box(w,0,.08,1.25,1.56,.5,.035,.01).box(w,0,-.2,.62,1.5,.38,.09,.01)
    for x in(-.73,.73): m.box(w,x,-.2,0,.07,.36,.74,.012).slab(w,[(-.38,.7),(-.02,.7),(-.02,1.0),(-.12,.95),(-.3,.78),(-.38,.76)],.07,x,0,0,.01,'yz')
    m.box('ivory',0,-.27,.71,1.36,.15,.022,.002)
    for i in range(53): m.box('ink',-.68+i*1.36/52,-.27,.7335,.0018,.15,.0008,0)
    for i in range(52):
        if i%7 in(0,1,3,4,5): m.box('ebony',-.68+(i+1)*1.36/52,-.235,.731,.013,.09,.014,.003)
    m.box(w,0,-.085,.74,1.36,.03,.03,.004).box('wood_mid',0,-.1,.84,.9,.012,.3,.004,rx=-9)
    for x in(-.45,.45): m.box('wood_dark',x,-.092,.82,.03,.02,.36,.006,rx=-9)
    for x in(-.12,0,.12): m.tube('brass',[(x,-.08,.09),(x,-.16,.07),(x,-.22,.05)],.011)
    for x in(-.55,.55): m.tube('brass',[(x,-.12,1.02),(x,-.2,1.0),(x,-.22,1.06)],.008).lathe('brass',[(.0,0),(.02,.0),(.026,.02),(.018,.03),(.0,.03)],x,-.22,1.06).cyl('wax',x,-.22,1.085,.011,.07)
@model
def piano_stool(m):
    m.soft('velvet_ox',0,0,.47,.52,.34,.08).box('wood_dark',0,0,.42,.5,.32,.05)
    for x in(-.2,.2):
        for y in(-.12,.12): leg(m,'wood_dark',x,y,.42)
@model
def metronome(m):
    m.slab('wood_mid',[(-.058,0),(.058,0),(.024,.21),(-.024,.21)],.09,0,.01,0,.004).box('wood_mid',0,0,-.0,.13,.13,.018,.004).box('brass',0,-.0365,.03,.03,.002,.13,.0005)
    m.cyl('brass',.055,.02,.06,.008,.03,ax='x')
    m.part('arm',(0,-.045,.035)).box('steel',0,-.045,.035,.004,.002,.17,.0005).slab('brass',[(-.01,0),(.01,0),(.013,.022),(-.013,.022)],.008,0,-.046,.13,.001)
@model
def spectacles(m):
    for x in(-.034,.034): m.tube('brass',ring(.023,24,.023,x,-.02,'y'),.0016,6,True)
    m.lathe('glass_lens',[(0,-.001),(.022,-.001),(.022,.001),(0,.001)],.034,-.02,.023,'y').lathe('glass_lens',[(0,-.007),(.015,-.005),(.022,-.002),(.022,.002),(.015,.005),(0,.007)],-.034,-.02,.023,'y')
    m.tube('brass',[(-.012,-.02,.028),(0,-.022,.033),(.012,-.02,.028)],.0015,6)
    for s in(-1,1): m.tube('brass',[(s*.057,-.02,.026),(s*.06,.03,.026),(s*.058,.09,.024),(s*.056,.108,.01)],.0013,6)
@model
def photo_frame(m):
    for x,z,w,h in((0,0,.22,.02),(0,.15,.22,.02),(-.1,.0,.02,.17),(.1,0,.02,.17)): m.box('brass',x,0,z,w,.014,h,.004)
    m.box('wood_dark',0,.004,.01,.19,.006,.15,.001).box('paper',0,-.001,.018,.182,.002,.134,0).box('wood_dark',0,.045,0,.04,.004,.13,.001,rx=28)
@model
def picture_frame(m):
    for x,z,w,h in((0,0,.7,.05),(0,.5,.7,.05),(-.325,0,.05,.55),(.325,0,.05,.55)): m.box('wood_dark',x,0,z,w,.03,h,.008)
    m.box('canvas_paint',0,.004,.04,.62,.006,.48,0)
@model
def mantel_clock(m):
    m.slab('wood_dark',[(-.15,0),(.15,0),(.15,.05),(.1,.09)]+[(.1*math.cos(a*math.pi/12),.17+.1*math.sin(a*math.pi/12)) for a in range(13)]+[(-.1,.09),(-.15,.05)],.1,0,0,0,.006)
    m.tube('brass',ring(.075,32,.17,0,-.053,'y'),.006,8,True).cyl('ivory',0,-.054,.17,.073,.004,ax='y',b=.0005)
    for i in range(12):
        a=i*math.pi/6; m.box('ink',.06*math.sin(a),-.055,.17+.06*math.cos(a)-.006,.003,.001,.012 if i%3 else .016,0,ry=math.degrees(a))
    for n,l,w in(('hour',.036,.006),('minute',.056,.004)): m.part(n,(0,-.057,.17)).box('ink',0,-.057,.165,w,.0015,l,.0004)
@model
def wall_clock(m):
    m.tube('wood_dark',ring(.17,40,0,0,-.02,'y'),.022,10,True).cyl('ivory',0,-.02,0,.16,.02,ax='y',b=.001)
    for i in range(12):
        a=i*math.pi/6; m.box('ink',.135*math.sin(a),-.0215,.135*math.cos(a)-.012,.007,.001,.024,0,ry=math.degrees(a))
    for n,l,w in(('hour',.08,.012),('minute',.125,.008)): m.part(n,(0,-.025,0)).box('ink',0,-.025,-.01,w,.002,l,.0005)
@model
def fireplace(m):
    s='marble'
    for x in(-.62,.62): m.box(s,x,-.08,0,.2,.2,1.05,.012).box(s,x,-.09,0,.24,.24,.12,.01)
    m.box(s,0,-.08,.88,1.44,.2,.2,.012).box(s,0,-.11,1.08,1.62,.3,.05,.012).box('stone_wet',0,-.3,0,1.6,.45,.04,.008)
    m.box('soot',0,.08,.0,1.1,.03,.95,0).box('soot',-.5,-.03,0,.06,.2,.9,.0).box('soot',.5,-.03,0,.06,.2,.9,0)
    for i in range(9): m.tube('iron',[(-.3+i*.075,-.1,.1),(-.3+i*.075,-.17,.12),(-.3+i*.075,-.17,.26)],.008,6)
    m.box('iron',0,-.17,.25,.7,.02,.025,.004); random.seed(4)
    for i in range(16): m.ball('ember' if i%3 else 'soot',random.uniform(-.26,.26),random.uniform(-.13,-.04),random.uniform(.12,.19),.045,.04,.035,8)
@model
def armchair(m):
    c='velvet_green'
    m.soft(c,0,-.02,.28,.62,.66,.2,puff=.25).box(c,0,.02,.16,.78,.7,.16,.03,3).soft(c,0,.32,.3,.78,.2,.75,rx=-9,puff=.1)
    for x in(-.38,.38): m.soft(c,x,-.02,.2,.17,.72,.42).lathe('wood_mid',[(0,0),(.05,0),(.055,.02),(.0,.024)],x,-.385,.54,'y',20)
    for x in(-.33,.33):
        for y in(-.28,.3): m.lathe('wood_dark',[(0,0),(.018,0),(.03,.1),(.035,.16),(0,.16)],x,y,0,seg=16)
    m.soft('linen',0,.2,.86,.36,.1,.24,rx=-9,puff=.05)
@model
def chair_wood(m):
    w='wood_mid'
    for x in(-.18,.18): leg(m,w,x,-.17,.44,.02); m.tube(w,[(x,.19,0),(x,.18,.44),(x*.96,.24,.92)],.017,10)
    m.box(w,0,0,.43,.44,.43,.03,.012)
    for z in(.6,.74,.86): m.box(w,0,.205+(z-.44)*.115,z,.36,.016,.055,.005)
    for s in(-1,1): m.tube(w,[(s*.18,-.17,.16),(s*.18,.19,.16)],.009,8)
    m.tube(w,[(-.18,0,.16),(.18,0,.16)],.009,8)
@model
def bentwood_chair(m):
    w='wood_dark'
    m.lathe(w,[(0,.44),(.19,.44),(.205,.45),(.205,.465),(.19,.475),(0,.468)],0,-.01,0)
    for x in(-.15,.15): m.tube(w,[(x*1.15,-.17,0),(x,-.12,.44)],.014,10)
    P=[(-.2,.2,0),(-.16,.16,.45),(-.17,.2,.7),(-.13,.24,.86),(0,.255,.92),(.13,.24,.86),(.17,.2,.7),(.16,.16,.45),(.2,.2,0)]
    m.tube(w,P,.014,10).tube(w,[(-.09,.16,.46),(-.09,.195,.66),(0,.22,.78),(.09,.195,.66),(.09,.16,.46)],.01,8).tube(w,ring(.17,24,.2,0,0),.008,8,True)
def table(m,w,d,h,mat='wood_dark',t=.03):
    m.box(mat,0,0,h-t,w,d,t,.01).box(mat,0,0,h-t-.08,w-.08,d-.08,.08,.004)
    for x in(-1,1):
        for y in(-1,1): leg(m,mat,x*(w/2-.06),y*(d/2-.06),h-t-.06,.026)
@model
def tea_table(m): table(m,.85,.55,.5)
@model
def side_table(m): table(m,.45,.38,.68)
@model
def desk(m):
    m.box('wood_mid',0,0,.72,1.3,.65,.035,.01).box('leather_ox',0,-.02,.756,.8,.42,.002,.001)
    for x in(-.47,.47):
        m.box('wood_mid',x,0,.04,.32,.58,.68,.008)
        for i in range(3): m.box('wood_mid',x,-.295,.09+i*.21,.28,.015,.18,.006).ball('brass',x,-.312,.18+i*.21,.014,.014,.014,12)
@model
def workbench(m):
    m.box('wood_pale',0,0,.8,1.6,.7,.06,.01)
    for x in(-.7,.7):
        for y in(-.28,.28): m.box('wood_pale',x,y,0,.08,.08,.8,.008)
    m.box('wood_pale',0,0,.2,1.5,.6,.03,.006)
@model
def teacup(m):
    m.lathe('china',[(0,.003),(.03,.0),(.07,.008),(.074,.013),(.03,.007),(0,.007)]).lathe('china',[(0,.008),(.022,.008),(.022,.014),(.032,.03),(.041,.06),(.0395,.06),(.03,.032),(.018,.018),(0,.017)])
    m.tube('china',[(.034,0,.05),(.055,0,.052),(.058,0,.035),(.036,0,.026)],.0035,8).lathe('tea',[(0,.05),(.0365,.05)]).box('steel',-.052,0,.012,.012,.09,.003,.001,rz=20)
@model
def teapot(m):
    m.lathe('china',[(0,0),(.04,0),(.045,.008),(.075,.04),(.08,.07),(.06,.105),(.035,.118),(.036,.124),(.02,.135),(.006,.14),(.012,.152),(0,.158)])
    m.tube('china',[(.07,0,.05),(.11,0,.07),(.13,0,.115)],[.016,.012,.008]).tube('china',[(-.06,0,.1),(-.11,0,.1),(-.115,0,.06),(-.075,0,.04)],.006)
@model
def paper_sheet(m): m.box('paper',0,0,0,.21,.297,.0006,0)
@model
def envelope(m): m.box('paper',0,0,0,.22,.12,.004,.001).box('paper_dark',0,.012,.0036,.21,.09,.0008,0,rz=0)
@model
def book_stack(m):
    z=0
    for i,(w,d,h,c,a) in enumerate(((.2,.27,.035,'leather_ox',4),(.17,.24,.028,'wool_navy',-9),(.15,.21,.022,'leather_brown',13))):
        m.box(c,0,0,z,w,d,h,.003,rz=a).box('paper',.004,0,z+.004,w-.002,d-.012,h-.008,0,rz=a); z+=h
@model
def bookshelf(m):
    w='wood_dark'; m.box(w,0,.14,0,1.1,.02,2.1,.002)
    for x in(-.54,.54): m.box(w,x,0,0,.03,.3,2.1,.006)
    random.seed(9); cs=['leather_ox','leather_brown','wool_navy','leather_black','wool_brown','velvet_green','linen']
    for k in range(6):
        z=.06+k*.4; m.box(w,0,0,z,1.06,.29,.025,.004)
        if k==5: continue
        x=-.5
        while x<.42:
            t=random.uniform(.018,.05);h=random.uniform(.2,.31);g=random.random()
            if g<.06: x+=random.uniform(.05,.14); continue
            m.box(random.choice(cs),x+t/2,.03+random.uniform(0,.02),z+.025,t,.19,h,.004,ry=random.choice([0,0,0,0,3])); x+=t+.002
@model
def umbrella_stand(m):
    m.lathe('iron',[(0,0),(.13,0),(.14,.02),(.11,.05),(.11,.5),(.125,.52),(.115,.525),(.1,.5),(.1,.05),(0,.04)])
def umb(m,cl,grip):
    m.lathe(cl,[(0,.0),(.006,.0),(.007,.06),(.022,.12),(.034,.3),(.03,.52),(.014,.6),(0,.61)],seg=9).cyl('steel',0,0,-.0,.004,.72).tube(grip,[(0,0,.7),(0,0,.84),(.012,0,.875),(.04,0,.89),(.068,0,.875),(.075,0,.84)],.011,10).cyl('brass',0,0,-.02,.005,.07)
@model
def umbrella_small(m): umb(m,'wool_navy','wood_mid')
@model
def umbrella_big(m):
    umb(m,'leather_black','iron_rust'); m.box('paper',.03,-.012,.6,.035,.001,.05,0,ry=12).tube('weed',[(0,0,.0),(.012,.006,.03),(-.008,.01,.05),(.01,-.008,.07)],.004,6)
@model
def coat_stand(m):
    m.box('wood_dark',0,.02,1.62,.9,.03,.12,.008)
    for x in(-.36,-.12,.12,.36): m.tube('brass',[(x,0,1.7),(x,-.06,1.69),(x,-.08,1.74)],.007).ball('brass',x,-.08,1.745,.012)
@model
def overcoat(m):
    m.drape('wool_brown',0,-.07,1.62,.46,1.12,3,.07,3,-.12).soft('wool_brown',0,-.07,1.4,.42,.16,.24,noise=.02)
    for s in(-1,1): m.tube('wool_brown',[(s*.19,-.07,1.56),(s*.26,-.06,1.35),(s*.27,-.09,1.05),(s*.25,-.1,.92)],[.06,.062,.055,.05],12)
@model
def hat(m): m.lathe('wool_brown',[(0,.0),(.09,.0),(.15,.0),(.165,.012),(.16,.016),(.1,.012),(.098,.07),(.085,.115),(.05,.125),(0,.112)]).lathe('leather_black',[(.1005,.012),(.101,.036),(.0985,.036)])
@model
def walking_stick(m): m.tube('wood_mid',[(0,0,.02),(0,0,.82),(.01,0,.88),(.045,0,.9),(.085,0,.885)],.011).cyl('brass',0,0,0,.012,.03)
@model
def key_board(m):
    m.box('wood_mid',0,.01,0,.5,.02,.24,.006)
    for i in range(5):
        x=-.2+i*.1; m.tube('brass',[(x,0,.13),(x,-.02,.128),(x,-.024,.142)],.003,6).box('paper',x,-.001,.17,.075,.002,.025,0)
        if i!=3: m.tube('brass',ring(.012,14,.115,x,-.02,'y'),.0022,6,True).box('steel',x,-.02,.05,.005,.003,.055,.001).box('steel',x+.007,-.02,.052,.012,.003,.012,.001)
@model
def tide_table(m): m.box('paper',0,0,0,.3,.003,.42,0).box('wood_dark',0,0,.41,.32,.014,.018,.003).cyl('brass',0,-.004,.44,.005,.01,ax='y')
@model
def telephone(m):
    m.box('bakelite',0,0,0,.17,.2,.06,.02,3,taper=.8).box('bakelite',0,.02,.05,.1,.08,.05,.015,3)
    m.lathe('bakelite',[(0,0),(.045,0),(.045,.008),(0,.01)],0,-.05,.052).lathe('ivory',[(.0,.0),(.02,.0),(.02,.003),(0,.003)],0,-.05,.063)
    for i in range(10):
        a=i*.55+.6; m.cyl('ivory',.033*math.cos(a),-.05+.033*math.sin(a),.0605,.0055,.002)
    m.part('receiver',(0,.02,.12)).tube('bakelite',[(-.11,.02,.105),(-.09,.02,.13),(0,.02,.142),(.09,.02,.13),(.11,.02,.105)],[.022,.014,.012,.014,.022],12)
@model
def lamp_table(m):
    m.lathe('brass',[(0,0),(.07,0),(.075,.01),(.03,.03),(.018,.06),(.03,.12),(.036,.17),(.014,.23),(.01,.3),(0,.3)])
    m.part('shade').lathe('shade',[(.15,.27),(.085,.46),(.083,.46),(.148,.27)],seg=40).tube('brass',ring(.15,36,.27),.003,6,True)
@model
def lamp_floor(m):
    m.lathe('brass',[(0,0),(.14,0),(.15,.02),(.05,.04),(.014,.07),(.012,.8),(.02,.82),(.012,.85),(.011,1.45),(0,1.45)])
    m.part('shade').lathe('shade',[(.22,1.36),(.12,1.62),(.118,1.62),(.218,1.36)],seg=40).tube('brass',ring(.22,36,1.36),.004,6,True)
@model
def lamp_ceiling(m): m.cyl('ink',0,0,-.9,.004,.9).lathe('enamel_green',[(.02,-.88),(.05,-.9),(.2,-1.02),(.205,-1.03),(.195,-1.025),(.05,-.91),(0,-.9)],seg=40).ball('bulb',0,0,-.98,.035,.035,.045)
@model
def lamp_ceiling_off(m): m.cyl('ink',0,0,-.9,.004,.9).lathe('enamel_green',[(.02,-.88),(.05,-.9),(.2,-1.02),(.205,-1.03),(.195,-1.025),(.05,-.91),(0,-.9)],seg=40).ball('china',0,0,-.98,.035,.035,.045)
@model
def lantern(m):
    m.cyl('iron_rust',0,0,0,.07,.03).cyl('iron_rust',0,0,.2,.06,.03,.02).cyl('glass_clear',0,0,.03,.052,.17).cyl('bulb',0,0,.05,.012,.05,.002)
    for i in range(4):
        a=i*math.pi/2+.4; m.tube('iron_rust',[(.06*math.cos(a),.06*math.sin(a),.02),(.06*math.cos(a),.06*math.sin(a),.21)],.003,6)
    m.tube('iron_rust',[(-.06,0,.2),(-.06,0,.28),(0,0,.33),(.06,0,.28),(.06,0,.2)],.003,6)
@model
def rug_big(m): m.box('rug',0,0,0,2.6,1.9,.012,.004)
@model
def curtain(m): m.drape('velvet_ox',0,0,2.5,.62,2.45,6,.05,5)
@model
def curtain_rail(m): m.tube('brass',[(-1.25,0,0),(1.25,0,0)],.014).ball('brass',-1.27,0,0,.03).ball('brass',1.27,0,0,.03)
@model
def lace(m): m.drape('lace',0,0,1.6,1.1,1.55,9,.018,2)
@model
def plant(m):
    m.lathe('terracotta',[(0,0),(.09,0),(.12,.18),(.135,.18),(.135,.21),(.12,.21),(.11,.17),(0,.17)]); random.seed(2)
    for i in range(22):
        a=random.uniform(0,6.28);l=random.uniform(.25,.5);d=random.uniform(.5,1.1);P=[(0,0,.17)]
        for t in(.35,.7,1): P.append((math.cos(a)*l*t*d,math.sin(a)*l*t*d,.17+l*(1.3*t-1.0*t*t)))
        m.tube('leaf',P,[.004,.012,.016,.002],6)
@model
def satchel(m):
    m.box('leather_brown',0,0,0,.36,.11,.26,.02,3).box('leather_brown',0,-.055,.09,.365,.012,.18,.005).box('brass',0,-.066,.1,.04,.008,.03,.003).tube('leather_brown',[(-.17,0,.25),(-.12,.05,.4),(0,.09,.45),(.12,.05,.4),(.17,0,.25)],.008,6)
@model
def door(m):
    w='wood_dark'
    m.part('leaf',(-.44,0,0)).box(w,0,0,0,.88,.045,2.05,.004)
    for z,h in((.2,.7),(1.05,.8)):
        for x in(-.2,.2): m.box(w,x,-.022,z,.3,.012,h,.01).box(w,x,.022,z,.3,.012,h,.01)
    m.ball('brass',.38,-.06,1,.03,.026,.03).cyl('brass',.38,-.05,1,.012,.1,ax='y').ball('brass',.38,.06,1,.03,.026,.03).box('brass',.38,-.024,.9,.045,.004,.16,.002)
    m.part('frame')
    for x in(-.49,.49): m.box(w,x,0,0,.1,.18,2.1,.01)
    m.box(w,0,0,2.06,1.08,.18,.1,.01)
@model
def door_service(m):
    m.part('leaf',(-.44,0,0)).box('paint_green',0,0,0,.88,.05,2.05,.004)
    for z in(.25,1.6): m.box('iron',0,-.03,z,.84,.008,.07,.002)
    m.tube('iron',[(.36,-.03,.98),(.36,-.07,.98),(.36,-.07,1.14),(.36,-.03,1.14)],.008).box('steel',.3,.04,1.3,.22,.02,.035,.004)
    m.part('bolt').cyl('steel',.24,.055,1.317,.008,.2,ax='x').part('frame')
    for x in(-.49,.49): m.box('iron',x,0,0,.1,.18,2.1,.01)
    m.box('iron',0,0,2.06,1.08,.18,.1,.01)
@model
def window_tall(m):
    w='wood_dark'
    for x in(-.62,.62): m.box(w,x,0,0,.09,.16,1.9,.008)
    m.box(w,0,0,1.86,1.34,.18,.1,.01).box(w,0,-.05,-.04,1.42,.3,.05,.01).box(w,0,0,.9,1.2,.06,.06,.006)
    for x in(-.2,.2): m.box(w,x,0,0,.028,.045,1.88,.004)
    for z in(.45,1.38): m.box(w,0,0,z,1.2,.045,.028,.004)
    m.part('glass').box('glass_rain',0,.005,0,1.2,.006,1.88,0)
@model
def window_factory(m):
    w='iron'
    for x in(-.92,.92): m.box(w,x,0,0,.08,.14,1.3,.006)
    for z in(0,1.26): m.box(w,0,0,z,1.9,.14,.07,.006)
    for i in range(1,6): m.box(w,-.92+i*.307,0,0,.022,.04,1.3,.003)
    for z in(.44,.86): m.box(w,0,0,z,1.8,.04,.022,.003)
    m.part('glass').box('glass_rain',0,.005,.03,1.82,.006,1.26,0)
@model
def blinds(m):
    for i in range(24): m.box('wood_dark',0,0,i*.052,1.2,.045,.003,.001,rx=28)
    for x in(-.45,.45): m.cyl('linen',x,0,0,.0025,1.25,seg=6)
    m.box('wood_dark',0,0,1.24,1.24,.06,.05,.006)
# --- boathouse
@model
def hatch(m):
    for x in(-.62,.62): m.box('stone_wet',x,0,0,.24,1.44,.16,.02)
    for y in(-.62,.62): m.box('stone_wet',0,y,0,1.0,.22,.16,.02)
    m.part('lid',(0,.5,.13))
    for i in range(6): m.box('wood_pale',-.42+i*.168,0,.12,.16,1.0,.05,.006)
    for y in(-.32,.32): m.box('iron_rust',0,y,.165,1.0,.07,.012,.003)
    m.tube('iron_rust',[(-.09,-.4,.17),(-.09,-.4,.22),(.09,-.4,.22),(.09,-.4,.17)],.011)
    m.part('hasp').box('iron_rust',.3,-.48,.17,.06,.22,.01,.002).tube('iron_rust',[(.3,-.54,.17),(.3,-.54,.2),(.3,-.58,.2),(.3,-.58,.17)],.007)
@model
def padlock(m):
    m.box('brass',0,0,0,.055,.024,.05,.006,3).part('shackle',(-.018,0,.05)).tube('steel',[(-.018,0,.04),(-.018,0,.075),(0,0,.093),(.018,0,.075),(.018,0,.04)],.005).part('body').cyl('ink',0,-.0125,.022,.006,.002,ax='y').box('ink',0,-.0125,.01,.003,.002,.012,0)
@model
def rowboat(m):
    n=14; import mathutils
    for k,(ins,mt) in enumerate(((0,'paint_green'),(.02,'wood_pale'))):
        bm=bmesh.new();g=[]
        for i in range(n+1):
            t=i/n*2-1; w=(.62-ins)*(1-abs(t)**2.6)+.01; y=t*(1.7-ins); lift=.12*t*t
            g.append([bm.verts.new((math.cos(math.pi*j/12)*w,y,.05+ins+lift+(.42)*(1-math.sin(math.pi*j/12)**.7))) for j in range(13)])
        for i in range(n):
            for j in range(12):
                q=(g[i][j],g[i][j+1],g[i+1][j+1],g[i+1][j]); bm.faces.new(q if k==0 else q[::-1])
        m._add(bm,mt)
        for s in(0,12): m.tube('wood_mid',[tuple(r[s].co) if False else (math.cos(math.pi*s/12)*((.62)*(1-abs(i/n*2-1)**2.6)+.01),(i/n*2-1)*1.7,.47+.12*(i/n*2-1)**2) for i in range(n+1)] if k==0 else [(0,0,.1),(0,.01,.1)],.018 if k==0 else .001,6)
    for y in(-.6,.2,.9): m.box('wood_mid',0,y,.33,1.02 if y<.5 else .8,.2,.025,.005)
@model
def oar(m): m.tube('wood_pale',[(0,0,0),(0,0,1.5)],.018).box('wood_pale',0,0,1.45,.13,.015,.5,.006)
@model
def rope_coil(m):
    random.seed(1)
    for i in range(6): m.tube('rope',[(x+random.uniform(-.01,.01),y,z+random.uniform(-.004,.006)) for x,y,z in ring(.2-.006*(i%3),26,.02+.03*i)],.017,7,True)
@model
def crate(m):
    for i in range(4):
        for s in(-1,1): m.box('wood_pale',0,s*.24,.02+i*.12,.6,.02,.11,.004).box('wood_pale',s*.29,0,.02+i*.12,.02,.46,.11,.004)
    for x in(-.28,.28):
        for y in(-.255,.255): m.box('wood_pale',x,y,0,.06,.02,.5,.003)
    m.box('wood_pale',0,0,.02,.56,.46,.02,.003)
@model
def barrel(m):
    m.lathe('wood_mid',[(0,.03),(.24,.03),(.25,0),(.3,.25),(.315,.42),(.3,.6),(.25,.85),(.24,.82),(0,.82)],seg=24)
    for r,z in((.268,.1),(.303,.28),(.303,.56),(.268,.74)): m.lathe('iron_rust',[(r,z),(r+.006,z),(r+.006,z+.04),(r,z+.04)],seg=24)
@model
def crowbar(m): m.tube('iron',[(0,0,0),(0,0,.6),(.02,0,.66),(.06,0,.68),(.09,0,.65)],[.012,.012,.012,.011,.006],6)
@model
def stairs_stone(m):
    for i in range(6): m.box('stone_wet',0,-i*.28,-.0-(i+1)*.2,1.4,.3,.2,.02)
@model
def pipe_wall(m):
    m.cyl('iron_rust',0,0,0,.04,4.2,seg=16)
    for z in(.5,1.6,2.7,3.8): m.cyl('iron_rust',0,0,z,.055,.05,seg=16).box('iron_rust',0,.05,z,.16,.03,.05,.004)
@model
def cobweb(m):
    P=[(math.cos(a)*r,0,math.sin(a)*r) for a,r in((.2,.16),(1.2,.13),(2.2,.15),(3.3,.12),(4.4,.14),(5.4,.15))]
    for p in P: m.tube('web',[(0,0,0),p],.0006,4)
    for k in(.35,.6,.85): m.tube('web',[(p[0]*k,0,p[2]*k) for p in P],.0005,4,True)
# --- laundry
@model
def steam_press(m):
    e='enamel_white'
    m.box('iron',0,.05,0,1.2,1.15,.1,.02).box(e,0,.42,.1,1.12,.36,1.2,.07,4).box(e,0,-.05,.1,1.0,.8,.38,.06,4)
    for x in(-.54,.54): m.box(e,x,-.02,.1,.16,.86,.72,.06,4).box('steel',x,-.02,.815,.12,.7,.012,.005)
    m.soft('linen',0,-.06,.44,.86,.72,.1,puff=.2).soft('linen',0,.24,.52,.86,.1,.72,puff=.1,rx=-6)
    m.part('lid',(0,.5,1.32)).box(e,0,.2,1.36,1.16,.9,.14,.06,4,rx=22).soft('linen',0,.18,1.28,1.0,.76,.08,rx=22).tube('steel',[(-.4,-.24,1.2),(-.4,-.32,1.22),(.4,-.32,1.22),(.4,-.24,1.2)],.016)
    m.part('body')
    for x in(-.5,.5): m.tube('iron',[(x,.62,.3),(x,.68,1.0),(x*.9,.55,1.36)],.03)
    m.tube('brass',[(.62,.5,.2),(.72,.5,.25),(.72,.5,1.0),(.72,.5,2.6)],.022)
    m.lathe('brass',[(0,0),(.075,0),(.08,.02),(.07,.03),(0,.03)],.72,.44,1.42,'y').cyl('ivory',.72,.438,1.42,.066,.004,ax='y')
    m.part('needle',(.72,.434,1.42)).box('ink',.72,.434,1.42,.005,.001,.055,0,ry=60)
    m.part('wheel',(.72,.4,1.0)).tube('enamel_red',ring(.085,28,1.0,.72,.38,'y'),.011,8,True).cyl('brass',.72,.38,1.0,.016,.1,ax='y')
    for a in(0,60,120): m.box('enamel_red',.72,.38,.995,.16,.012,.012,.003,ry=a)
@model
def iron_heavy(m):
    m.slab('iron',[(-.1,-.045),(.05,-.05),(.09,-.03),(.115,0),(.09,.03),(.05,.05),(-.1,.045)],.045,0,0,.0225,.004,'xy').tube('iron',[(-.07,0,.045),(-.07,0,.1)],.007).tube('iron',[(.05,0,.045),(.05,0,.1)],.007).cyl('wood_dark',-.08,0,.1,.014,.14,ax='x')
@model
def iron_sleeve(m):
    m.slab('steel',[(-.07,-.024),(.06,-.024),(.085,0),(.06,.024),(-.07,.024)],.034,0,0,.017,.003,'xy').tube('iron',[(-.05,0,.034),(-.05,0,.08)],.005).tube('iron',[(.035,0,.034),(.035,0,.08)],.005).cyl('wood_dark',-.06,0,.08,.011,.105,ax='x')
@model
def iron_rack(m):
    for z in(.0,.3): m.box('iron',0,0,z,1.15,.26,.015,.004)
    for x in(-.56,.56): m.box('iron',x,.1,-.05,.025,.025,.5,.004)
@model
def boiler(m):
    m.lathe('iron_rust',[(0,.15),(.5,.15),(.55,.2),(.55,1.6),(.5,1.75),(.3,1.9),(.14,1.95),(.14,3.9),(0,3.9)],seg=36)
    for z in(.35,.95,1.5): m.lathe('iron',[(.55,z),(.565,z),(.565,z+.05),(.55,z+.05)],seg=36)
    for i in range(24):
        a=i*math.pi/12
        for z in(.375,1.525): m.ball('iron',.566*math.cos(a),.566*math.sin(a),z,.012,.012,.012,8)
    m.box('iron',0,-.55,.4,.36,.06,.3,.01).box('ember',0,-.585,.46,.2,.008,.05,.002)
    for a in range(3): m.box('iron',.35*math.cos(a*2.1),.35*math.sin(a*2.1),0,.1,.1,.2,.006)
@model
def sheet_line(m):
    m.tube('rope',[(-1.6,0,2.2),(0,0,2.14),(1.6,0,2.2)],.005,6)
    for i,(x,w,h) in enumerate(((-.95,1.1,1.5),(.35,1.2,1.75))): m.drape('linen',x,0,2.16,w,h,3,.05,i*3+1)
@model
def laundry_cart(m):
    for x in(-.35,.35):
        for y in(-.22,.22): m.cyl('rubber',x,y,0,.05,.03,ax='y').tube('iron',[(x,y,.05),(x,y,.8)],.012)
    m.box('linen',0,0,.18,.76,.5,.5,.04,3); m.soft('linen',-.08,0,.55,.6,.42,.26,noise=.06,seed=3).soft('linen',.14,.03,.62,.4,.34,.2,noise=.05,seed=8)
@model
def counter(m):
    m.box('wood_mid',0,0,0,2.6,.6,.95,.01).box('wood_dark',0,-.02,.95,2.72,.72,.045,.012)
    for i in range(5): m.box('wood_mid',-1.04+i*.52,-.302,.12,.44,.015,.7,.01)
@model
def shelf_parcels(m):
    for x in(-.95,.95): m.box('wood_pale',x,0,0,.04,.4,2,.005)
    random.seed(6)
    for k in range(5):
        m.box('wood_pale',0,0,.05+k*.42,1.86,.4,.03,.004); x=-.85
        while x<.7 and k<4:
            w=random.uniform(.2,.34);h=random.uniform(.08,.26); 
            if random.random()<.85: m.box('parcel',x+w/2,0,.08+k*.42,w-.02,.3,h,.012,3).box('linen',x+w/2,0,.0805+k*.42,.006,.304,h+.001,0).box('paper',x+w/2+.05,-.155,.1+k*.42,.05,.001,.035,0)
            x+=w
@model
def bell_counter(m): m.lathe('brass',[(0,.02),(.04,.02),(.042,.024),(.036,.045),(.015,.058),(0,.06)]).cyl('wood_dark',0,0,0,.045,.018).cyl('brass',0,0,.058,.005,.014)
@model
def radio(m):
    m.slab('wood_mid',[(-.17,0),(.17,0),(.17,.2),(.1,.29),(-.1,.29),(-.17,.2)],.16,0,0,0,.015,'xz',3).box('fabric_radio',0,-.081,.11,.24,.004,.13,.002).cyl('ivory',-.08,-.095,.05,.018,.02,ax='y').cyl('ivory',.08,-.095,.05,.018,.02,ax='y').box('dial',0,-.081,.035,.1,.003,.03,.001)
@model
def tumbler(m): m.lathe('glass_clear',[(0,.0),(.033,0),(.037,.09),(.034,.09),(.031,.012),(0,.012)])
@model
def gin_bottle(m): m.lathe('glass_green',[(0,0),(.04,0),(.042,.01),(.042,.15),(.03,.19),(.014,.21),(.014,.27),(.011,.27),(.011,.21),(.026,.185),(.038,.15),(.038,.012),(0,.012)]).box('paper',0,-.0425,.04,.05,.001,.08,0)
@model
def ledger(m): m.box('leather_black',0,0,0,.13,.2,.018,.003).box('paper',.003,0,.002,.128,.194,.014,0).box('leather_ox',-.06,0,.0,.016,.201,.0185,.003)
@model
def base_unit(m):
    m.box('bakelite',0,0,0,.28,.2,.12,.012,3).box('steel',0,-.101,.03,.2,.003,.06,.001).cyl('enamel_red',.09,-.106,.08,.006,.006,ax='y').box('paper',-.03,-.03,.115,.09,.14,.006,0,rx=8).tube('steel',[(.11,.07,.12),(.11,.07,.42)],.002,6)
@model
def ankle_strap(m):
    m.lathe('steel',[(.052,0),(.056,0),(.056,.032),(.052,.032),(.052,0)],seg=40).box('bakelite',0,-.066,-.006,.055,.026,.045,.006,3).box('steel',.058,0,.003,.012,.03,.026,.003).cyl('ink',.0645,0,.016,.004,.0015,ax='x')
@model
def foot(m):
    m.tube('skin_dead',[(0,.03,.2),(0,.03,.12),(0,.025,.07)],[.047,.041,.043],18).ball('skin_dead',0,.05,.035,.036,.046,.036).soft('skin_dead',0,-.05,.0,.088,.18,.058,puff=.35)
    for i,(x,y,r) in enumerate(((-.032,-.155,.016),(-.008,-.158,.012),(.011,-.15,.011),(.027,-.14,.0105),(.041,-.127,.01))): m.ball('skin_dead',x,y,.016,r,.026,r).ball('nail',x,y-.014,.0165+r*.55,r*.6,.007,.003,10)
    for s in(-1,1): m.ball('skin_dead',s*.036,.035,.085,.014)
    m.part('cut').lathe('flesh',[(0,.196),(.02,.2),(.046,.2)],0,.03,0,seg=18).cyl('bone',.004,.026,.19,.016,.016,seg=14).cyl('bone',-.024,.04,.19,.007,.013,seg=10).cyl('marrow',.004,.026,.2055,.009,.001,seg=12)
@model
def saw(m): m.box('steel',0,0,0,.34,.002,.07,.0005).box('steel',0,0,.066,.34,.008,.012,.002).tube('enamel_red',[(.17,0,.06),(.24,0,.085),(.27,0,.04),(.24,0,-.01),(.18,0,.01)],.013,8)
@model
def bed_iron(m):
    for y in(-.95,.95):
        h=.95 if y>0 else .65; m.tube('iron',[(-.42,y,0),(-.42,y,h),(.42,y,h),(.42,y,0)],.017)
        for i in range(1,6): m.tube('iron',[(-.42+i*.14,y,.35),(-.42+i*.14,y,h)],.008,6)
    m.box('linen',0,0,.35,.82,1.86,.2,.05,3).soft('linen',0,.68,.52,.6,.36,.14).soft('wool_grey',0,-.25,.5,.9,1.35,.12,noise=.025)
@model
def neon_sign(m):
    m.box('iron',0,.06,-.06,3.7,.06,.62,.01)
@model
def bin(m):
    m.lathe('steel',[(0,.02),(.21,.02),(.24,.62),(.25,.63),(.235,.62),(.2,.04),(0,.04)]).lathe('steel',[(.255,.6),(.255,.64),(.1,.7),(.0,.71)])
@model
def step(m): m.box('stone_wet',0,0,0,1.4,.5,.16,.02)
@model
def dog(m):
    f='fur'
    m.soft(f,0,0,0,.42,.72,.3,puff=.3,noise=.012).ball(f,0,-.4,.1,.12,.14,.1).ball(f,0,-.53,.07,.065,.1,.055).ball('ink',0,-.625,.085,.02,.015,.015,10)
    for s in(-1,1): m.soft(f,s*.11,-.37,.06,.05,.11,.14).tube(f,[(s*.12,-.2,.05),(s*.14,-.42,.04),(s*.12,-.6,.035)],[.05,.04,.035]).ball(f,s*.17,.2,.09,.09,.16,.09).ball('ink',s*.055,-.485,.115,.018,.006,.004,8)
    m.tube(f,[(.05,.33,.08),(.18,.42,.04),(.26,.3,.03)],[.035,.025,.012]).tube('leather_ox',[(x,-.27+.02*math.cos(x*9),.13+z) for x,_,z in ring(.125,20,0,0,0,'y')],.012,8,True)
@model
def stairs_wood(m):
    n=14
    for i in range(n): m.box('wood_pale',0,i*.21,(i+1)*.207-.035,.86,.25,.035,.005)
    for x in(-.44,.44): m.slab('wood_pale',[(-.12,0),(.1,0),(n*.21,n*.207-.1),(n*.21,n*.207+.02),(n*.21-.2,n*.207)],.035,x,0,0,.004,'yz').tube('iron',[(x,0,.9),(x,n*.21,n*.207+.85)],.016).tube('iron',[(x,0,.1),(x,0,.9)],.014)
@model
def railing(m):
    m.tube('iron',[(-1,0,.95),(1,0,.95)],.018).tube('iron',[(-1,0,.5),(1,0,.5)],.011)
    for x in(-1,0,1): m.tube('iron',[(x,0,0),(x,0,.95)],.014)
@model
def pennies(m):
    random.seed(3)
    for i in range(9): m.ball('crumb',random.uniform(-.09,.09),random.uniform(-.05,.05),.004,random.uniform(.004,.01),random.uniform(.004,.009),.004,8)
D['crumbs']=D.pop('pennies')
@model
def wristwatch(m):
    m.tube('leather_black',[(math.cos(a*math.pi/12)*.031,math.sin(a*math.pi/12)*.025,0) for a in range(24)],.0042,8,True).cyl('steel',0,.022,0,.0135,.008,ax='y').cyl('ivory',0,.0302,0,.0115,.0006,ax='y',b=0).box('ink',0,.0312,0,.0012,.0004,.009,0).box('ink',.0025,.0312,-.0004,.006,.0004,.0012,0)
@model
def chair_dust(m): m.cyl('dust',0,-.01,.4705,.188,.0012,b=0).box('clean_wood',.004,-.016,.4718,.21,.2,.0004,0,rz=3)
@model
def floor_dots(m):
    m.box('dust',0,0,0,1.5,1.2,.0012,0)
    for a in(90,210,330): m.cyl('clean_wood',.18*math.cos(R(a)),.18*math.sin(R(a)),.001,.012,.0006,b=0)
@model
def clip_paper(m): m.box('wood_mid',0,0,0,.23,.008,.32,.003).box('paper',0,-.005,.01,.21,.002,.285,0).box('steel',0,-.008,.28,.07,.01,.03,.002)
@model
def screwdriver(m): m.lathe('wood_mid',[(0,0),(.012,0),(.016,.03),(.014,.08),(.008,.095),(0,.095)]).cyl('steel',0,0,.095,.004,.13).box('steel',0,0,.215,.009,.002,.012,0)
@model
def pawn_ticket(m): m.box('paper_dark',0,0,0,.12,.07,.0006,0)
@model
def burnt_letter(m): m.slab('paper_dark',[(-.08,-.05),(.07,-.06),(.09,.0),(.05,.02),(.06,.05),(0,.035),(-.03,.06),(-.07,.03),(-.09,.0)],.0008,0,0,.001,0,'xy').slab('char',[(-.086,-.055),(.076,-.066),(.1,.0),(.055,.03),(.067,.06),(0,.045),(-.035,.07),(-.076,.036),(-.1,.0)],.0006,0,0,.0004,0,'xy')
@model
def clipboard(m): m.box('wood_mid',0,0,0,.23,.32,.006,.002).box('paper',0,.005,.006,.21,.28,.003,0).box('steel',0,.145,.006,.08,.02,.012,.002)
@model
def coat_button(m): m.lathe('bakelite',[(0,0),(.01,0),(.012,.002),(.011,.004),(.004,.003),(0,.003)],seg=20)
@model
def handbag(m): m.box('leather_ox',0,0,0,.42,.18,.28,.03,3).tube('leather_ox',[(-.1,0,.28),(-.08,0,.4),(.08,0,.4),(.1,0,.28)],.009).box('brass',0,-.092,.2,.05,.01,.03,.003)
@model
def bowls_dog(m): m.lathe('enamel_white',[(0,0),(.09,0),(.11,.05),(.105,.052),(.08,.01),(0,.01)])
@model
def puddle(m): m.lathe('puddle',[(0,.0),(.5,.0),(.52,.001),(0,.002)],seg=24)
@model
def neon_tube(m): m.tube('neon_red',[(-1.75,0,0),(1.75,0,0)],.012)
@model
def rubber_hose(m): m.tube('rubber',[(.12*math.cos(i*.5)*(1-.01*i),.12*math.sin(i*.5)*(1-.01*i),.012+.004*i) for i in range(40)],.011,8)
@model
def mirror(m):
    m.box('silver',0,0,0,.5,.01,.7,0)
    for x,z,w,h in((0,-.03,.58,.05),(0,.68,.58,.05),(-.265,0,.05,.7),(.265,0,.05,.7)): m.box('wood_dark',x,-.005,z,w,.03,h,.006)
@model
def corkboard(m):
    m.box('cork',0,0,0,1.8,.03,1.15,0)
    for x,z,w,h in((0,-.03,1.88,.05),(0,1.13,1.88,.05),(-.92,0,.05,1.13),(.92,0,.05,1.13)): m.box('wood_mid',x,-.006,z,w,.045,h,.006)
@model
def trunk_box(m): m.box('enamel_green',0,0,0,.9,.5,.36,.03).box('enamel_green',0,0,.365,.92,.52,.1,.04).box('brass',0,-.262,.3,.09,.012,.09,.003).box('leather_brown',-.3,-.256,.0,.04,.012,.46,.002).box('leather_brown',.3,-.256,.0,.04,.012,.46,.002)
@model
def tray_files(m):
    m.box('wood_dark',0,0,0,.36,.27,.012,.002)
    for y in(-.135,.135): m.box('wood_dark',0,y,0,.36,.012,.07,.002)
    for i in range(6): m.box('parcel' if i%2 else 'paper_dark',.004*(-1)**i,0,.012+i*.011,.3,.225,.01,0,rz=(-1)**i*2)
@model
def water_cabinet(m):
    m.box('iron',0,0,0,1.1,1.1,.22,.02).box('brass',0,0,.22,1.14,1.14,.04,.008)
    for x in(-.52,.52):
        for y in(-.52,.52): m.box('brass',x,y,.24,.06,.06,1.8,.008)
    for x,y,w,d in((0,-.52,.98,.012),(0,.52,.98,.012),(-.52,0,.012,.98),(.52,0,.012,.98)): m.box('glass_clear',x,y,.26,w,d,1.76,0)
    m.box('brass',0,0,2.04,1.14,1.14,.05,.008).box('iron',0,.62,2.02,1.0,.05,.03,.004).box('iron_rust',0,-.6,2.05,.16,.06,.05,.006)
    m.box('puddle',0,0,.27,.98,.98,.01,0)
@model
def rabbit_hutch(m):
    m.box('wood_pale',0,0,0,.5,.36,.03,.004).box('wood_pale',0,0,.33,.52,.38,.03,.004)
    for x in(-.24,.24):
        for y in(-.17,.17): m.box('wood_pale',x,y,.03,.025,.025,.3,.002)
    for i in range(15): m.box('iron',-.22+i*.0315,-.175,.03,.004,.004,.3,0)
    m.box('fur',.04,.02,.03,.2,.13,.12,.055).box('fur',-.09,.0,.1,.1,.09,.09,.04).box('fur',-.08,-.02,.18,.018,.03,.1,.008).box('fur',-.08,.025,.18,.018,.03,.1,.008)
@model
def candle_stub(m): m.box('wood_mid',0,0,0,.2,.14,.03,.004).box('wax',.02,0,.03,.022,.022,.07,.01).box('wax',-.05,.02,.03,.05,.03,.008,.003).box('ink',-.02,-.04,.03,.04,.02,.02,.004)
@model
def stepladder(m):
    for x in(-.24,.24): m.box('wood_pale',x,-.2,0,.05,.03,1.6,.004,rx=-7).box('wood_pale',x,.3,0,.04,.03,1.55,.004,rx=9)
    for i in range(5): m.box('wood_pale',0,-.17+i*.035,.28+i*.29,.46,.11,.025,.004)
@model
def music_stand_x(m):
    m.box('iron',0,0,0,3.4,.2,.08,.01)
    for i in range(9): m.box('bulb',-1.5+i*.375,-.01,.08,.07,.07,.08,.03).box('brass',-1.5+i*.375,.08,.05,.16,.012,.16,.004)
@model
def slipper_x(m):
    m.box('wool_brown',0,0,0,.095,.27,.016,.007,3).soft('hat_soot',0,-.055,.012,.092,.15,.06,puff=.1).box('linen',0,.05,.016,.075,.13,.006,.003)
    for i in range(3): m.box('enamel_red',0,-.1+i*.035,.0705-.004*i,.07,.005,.002,0)
@model
def wall_chart(m):
    m.box('wood_dark',0,0,0,1.9,.03,1.15,.008).box('paper',0,-.016,.04,1.82,.004,1.07,0)
    for i in range(13): m.box('ink',-.8+i*.133,-.0185,.12,.0015,.0005,.84,0)
    for i in range(8): m.box('ink',0,-.0185,.12+i*.12,1.6,.0005,.0015,0)
    R_=[.16,.22,.30,.35,.42,.47,.54,.62,.68,.75,.82,.88,.94]; B=[.13,.17,.21]+R_[3:10]
    pt=lambda A,d:[(-.8+i*.133,d,z) for i,z in enumerate(A)]
    m.tube('enamel_red',pt(R_,-.0195),.0035,6).tube('ink',pt(B,-.0225),.0045,6)
    for x,y,z in pt(B,-.0235): m.cyl('ink',x,y+.003,z,.011,.004,ax='y',seg=12)
    m.box('ink',0,-.0185,1.03,.7,.0005,.03,0)
@model
def adding_machine(m):
    m.box('bakelite',0,.02,0,.24,.3,.07,.015).box('bakelite',0,.09,.07,.24,.16,.09,.02)
    for i in range(6):
        for j in range(5): m.cyl('ivory' if j else 'enamel_red',-.085+i*.034,-.1+j*.03,.07+j*.005,.0115,.013,seg=12)
    m.cyl('steel',0,.1,.17,.02,.2,ax='x').box('paper',0,.1,.165,.07,.003,.13,0,rx=-8).tube('steel',[(.12,.05,.1),(.16,.05,.1),(.165,.0,.2)],.006).ball('ebony',.165,0,.21,.016)
@model
def card_cabinet(m):
    m.box('wood_mid',0,0,0,.76,.5,1.3,.01).box('wood_dark',0,0,1.3,.8,.54,.03,.008)
    for i in range(4):
        for j in range(7): x=-.27+i*.18;z=.08+j*.172; m.box('wood_mid',x,-.253,z,.165,.014,.155,.004).box('brass',x,-.262,z+.09,.07,.004,.035,.002).box('paper',x,-.2645,z+.095,.058,.001,.025,0).ball('brass',x,-.268,z+.045,.01)
@model
def drawer_box(m):
    m.box('wood_dark',0,0,0,.46,.5,.7,.01)
    for j in range(4): m.box('wood_mid',0,-.253,.03+j*.167,.41,.014,.152,.004).tube('brass',[(-.05,-.262,.11+j*.167),(-.04,-.285,.1+j*.167),(.04,-.285,.1+j*.167),(.05,-.262,.11+j*.167)],.0045,8)
    m.cyl('brass',0,-.262,.155,.009,.006,ax='y',seg=14)
@model
def folder_x(m): m.box('parcel',0,0,0,.25,.34,.004,.001).box('paper',.004,0,.004,.235,.325,.014,.001).box('parcel',0,0,.018,.25,.34,.003,.001,rx=.4).box('enamel_red',0,0,.0215,.012,.342,.0015,0).box('enamel_red',0,.03,.0215,.252,.012,.0015,0).box('paper',.05,-.1,.0214,.1,.04,.001,0)
@model
def floor_shine(m): m.lathe('floor_wax',[(0,.0005),(.44,.0005),(.5,0)],seg=28)
@model
def chess_board(m):
    m.box('wood_dark',0,0,0,.46,.46,.022,.004)
    for r in range(8):
        for f in range(8): m.box('chess_light' if (r+f)%2 else 'chess_dark',(f-3.5)*.05,(r-3.5)*.05,.0215,.0498,.0498,.0045,0)
def _man(k,mat):
    H=[(0,0),(.0175,0),(.0185,.003),(.0175,.007),(.013,.010)]
    T={1:[(.007,.017),(.0062,.026),(.0105,.029),(.006,.031)],2:[(.012,.013),(.0125,.017),(0,.0175)],3:[(.0085,.018),(.0065,.036),(.0115,.039),(.0062,.041),(.0095,.049),(.0075,.056),(.002,.061),(.0032,.064),(0,.0665)],
       4:[(.0115,.016),(.0098,.034),(.0135,.037),(.0135,.047),(.0095,.047),(.0095,.043),(0,.043)],5:[(.0095,.018),(.0068,.045),(.0125,.048),(.0068,.051),(.0088,.062),(.0128,.071),(.0095,.071),(.003,.073),(.0042,.0765),(0,.0795)],6:[(.0098,.018),(.0072,.05),(.0135,.053),(.0072,.056),(.0095,.068),(.0118,.076),(.004,.079),(0,.080)]}[k]
    def g(m):
        m.lathe(mat,H+T,seg=26)
        if k==1: m.ball(mat,0,0,.037,.0088)
        if k==2: m.slab(mat,[(.010,.016),(.0125,.030),(.0085,.047),(.004,.056),(.001,.0535),(-.004,.051),(-.0155,.041),(-.0145,.0355),(-.0075,.037),(-.003,.035),(-.0085,.026),(-.0095,.016)],.0135,0,0,0,.003,'yz',2)
        if k==4:
            for i in range(5): a=i*1.2566; m.box(mat,.0112*math.cos(a),.0112*math.sin(a),.0465,.0055,.0055,.005,.0008,rz=math.degrees(a))
        if k==6: m.box(mat,0,0,.079,.0036,.0036,.0165,.0008).box(mat,0,0,.0855,.0115,.0036,.0036,.0008)
    return g
for _k in range(1,7):
    for _c,_m in(('w','chess_white'),('b','chess_black')): D[f'chess_{_c}{_k}']=_man(_k,_m)
@model
def chess_clock(m):
    m.box('wood_mid',0,0,0,.2,.07,.11,.008)
    for s,a in((-1,.5),(1,2.4)):
        m.cyl('ivory',s*.048,-.037,.055,.04,.004,ax='y').lathe('brass',[(.04,-.003),(.044,-.003),(.044,.004),(.04,.004)],s*.048,-.037,.055,'y').cyl('brass',s*.05,0,.11,.008,.014)
        m.box('ink',s*.048+.012*math.sin(a),-.0405,.055+.012*math.cos(a),.0025,.001,.026,0,ry=math.degrees(a)).box('ink',s*.048,-.0405,.055,.002,.001,.034,0)
@model
def tea_urn(m):
    m.lathe('copper_tin',[(0,.06),(.15,.06),(.17,.1),(.175,.38),(.16,.44),(.1,.47),(.03,.485),(.03,.5),(0,.5)],seg=40).ball('ebony',0,0,.515,.018)
    for i in range(3): a=i*2.094+.5; m.cyl('brass',.13*math.cos(a),.13*math.sin(a),0,.012,.07)
    m.tube('brass',[(0,-.17,.14),(0,-.23,.14),(0,-.235,.11)],.011,10).box('ebony',0,-.215,.155,.05,.012,.012,.003)
    for s in(-1,1): m.tube('ebony',[(s*.17,0,.32),(s*.215,0,.33),(s*.215,0,.25),(s*.17,0,.24)],.008,8)
@model
def tray_rack(m):
    m.box('wood_mid',0,0,0,.42,.16,.02,.004)
    for i in range(7): m.box('wood_mid',-.19+i*.0633,0,.02,.012,.14,.1,.003)
    for i in(0,1,2,4,5): m.cyl('enamel_green',-.166+i*.0633,0,.185,.16,.006,ax='x',seg=36)
@model
def tray_mark(m): m.lathe('puddle',[(.148,0),(.15,.0012),(.156,.0012),(.158,0)],seg=48)
def _form(m):
    for a in range(3): t=a*2.094+.5; m.tube('wood_dark',[(0,0,.16),(.2*math.cos(t),.2*math.sin(t),.015)],.014,8)
    m.cyl('wood_dark',0,0,.14,.018,.75)
@model
def dress_form(m):
    _form(m); m.lathe('linen',[(0,.86),(.14,.86),(.17,.93),(.135,1.1),(.165,1.28),(.15,1.4),(.065,1.47),(.06,1.55),(0,1.56)],seg=36).ball('wood_dark',0,0,1.58,.035).box('ink',0,-.166,1.0,.003,.004,.42,0)
@model
def suit_form(m):
    _form(m); m.lathe('wool_navy',[(0,.72),(.2,.72),(.19,.95),(.165,1.08),(.205,1.3),(.18,1.42),(.07,1.49),(0,1.5)],seg=36)
    for s in(-1,1): m.box('wool_navy',s*.055,-.185,1.12,.1,.02,.32,.006,rz=s*10,ry=s*14).ball('wool_navy',s*.19,0,1.36,.07,.075,.08)
    m.box('linen',0,-.172,1.16,.06,.02,.28,.004).box('hat_soot',0,-.185,1.17,.03,.012,.24,.004)
    for i in range(3): m.cyl('bakelite',0,-.212,.86+i*.09,.011,.006,ax='y',seg=12)
@model
def dress_cover(m):
    _form(m); m.lathe('linen',[(.36,.06),(.33,.4),(.25,.8),(.15,1.05),(.18,1.28),(.16,1.42),(.08,1.52),(.05,1.6),(0,1.62)],seg=40)
    for i in range(9): a=i*.698; m.tube('linen',[(.35*math.cos(a),.35*math.sin(a),.06),(.27*math.cos(a),.27*math.sin(a),.75),(.155*math.cos(a),.155*math.sin(a),1.06)],.022,8)
    m.lathe('hat_lilac',[(.3,.02),(.31,.05),(.3,.09)],seg=36)
@model
def bolt_shelf(m):
    m.box('wood_dark',-.8,0,0,.03,.4,2.3,.004).box('wood_dark',.8,0,0,.03,.4,2.3,.004)
    C=['wool_grey','wool_navy','wool_brown','hat_soot','velvet_green','velvet_ox','linen','hat_brown']
    for j in range(6):
        m.box('wood_dark',0,0,.04+j*.42,1.6,.4,.025,.003)
        if j==5: continue
        for i in range(8): m.box(C[(i*3+j*5)%8],-.7+i*.2,-.01,.066+j*.42,.175,.33,.1+.04*((i+j)%3),.04,3)
        for i in range(7): m.box(C[(i*5+j)%8],-.6+i*.2,-.01,.17+j*.42+.04*((i+j)%2),.175,.33,.1,.04,3)
@model
def shears(m):
    for s in(-1,1): m.box('steel',s*.008,.07,.004,.022,.2,.004,.001,rz=s*4).tube('hat_soot',[(-s*.012,-.03,.007),(-s*.035,-.06,.007),(-s*.032,-.105,.007),(-s*.012,-.115,.007),(-s*.004,-.07,.007),(-s*.004,-.03,.007)],.006,8,True)
    m.cyl('brass',0,-.02,.0,.008,.014)
@model
def costume_rail(m):
    for s in(-1,1): m.tube('iron',[(s*.9,-.22,.02),(s*.9,.22,.02)],.014,8).tube('iron',[(s*.9,0,.02),(s*.9,0,1.72)],.014,8)
    m.tube('iron',[(-.9,0,1.72),(.9,0,1.72)],.014,8)
    C=['velvet_ox','linen','wool_navy','velvet_green','hat_lilac','wool_brown','hat_soot','enamel_red','wool_grey','silver','velvet_ox']
    for i in range(11):
        x=-.78+i*.156; h=.8+.32*((i*7)%5)/5; m.box(C[i],x,0,1.6-h,.09,.44,h,.035,3,rz=(i%3-1)*5).box(C[i],x,0,1.5,.07,.3,.12,.03,3,rz=(i%3-1)*5).tube('steel',[(x,0,1.6),(x,0,1.7),(x,.02,1.735)],.004,6)
@model
def fitting_block(m): m.slab('wood_mid',[(-.35,0),(.35,0),(.35,.281),(-.35,.32)],.9,0,0,0,.006,'yz').box('rubber',0,0,.3,.84,.62,.005,0,rx=-3.2)
@model
def sewing_machine(m):
    m.box('wood_mid',0,0,.72,.95,.45,.035,.006)
    for s in(-1,1): m.tube('iron',[(s*.4,-.18,.0),(s*.36,0,.36),(s*.4,.18,0)],.016,8).tube('iron',[(s*.4,-.18,.72),(s*.36,0,.36),(s*.4,.18,.72)],.016,8)
    m.lathe('iron',[(.17,-.01),(.185,-.01),(.185,.01),(.17,.01)],.25,0,.42,'x',36).box('iron',0,0,.1,.4,.26,.02,.004)
    m.box('ebony',0,0,.755,.42,.17,.03,.01).box('ebony',.13,0,.785,.07,.09,.2,.02,3).box('ebony',-.02,0,.93,.36,.075,.07,.02,3).box('ebony',-.17,0,.83,.05,.06,.12,.012).cyl('steel',-.17,0,.785,.004,.05).lathe('steel',[(0,0),(.065,0),(.07,.012),(.065,.025),(0,.025)],.185,0,.93,'x',28)
    m.cyl('hat_soot',.06,0,1.0,.016,.04).box('linen',-.2,-.06,.787,.16,.2,.004,.001,rz=12)
@model
def gift_box(m): m.box('enamel_white',0,0,0,.46,.32,.075,.004).box('hat_soot',0,0,.001,.03,.322,.0755,0).box('hat_soot',0,0,.001,.462,.03,.0755,0).tube('hat_soot',[(0,0,.078),(-.07,.03,.1),(-.08,-.01,.09),(0,0,.08),(.07,.03,.1),(.08,-.01,.09),(0,0,.078)],.008,8)
@model
def window_painted(m):
    m.box('linen',0,0,0,1.15,.01,1.35,0).box('sky_paint',0,-.008,.02,1.08,.004,1.3,0).box('enamel_green',0,-.012,.02,1.08,.004,.3,0)
    m.tube('bark',[(.28,-.02,.1),(.24,-.02,.55),(.1,-.02,.85),(-.15,-.02,1.0)],.03,8).tube('bark',[(.24,-.02,.55),(.36,-.02,.9)],.02,8)
    for i in range(46):
        a=i*2.4; r=.055*(i%9)+.03; m.ball('blossom' if i%4 else 'linen',.12+r*1.05*math.cos(a),-.022,.95+r*.75*math.sin(a),.05,.006,.045)
    m.ball('enamel_red',-.36,-.024,.4,.025,.006,.02).ball('hat_brown',-.36,-.022,.415,.03,.005,.024)
    for x in(-.56,0,.56): m.box('enamel_white',x,-.035,0,.06 if x else .035,.05,1.36,.006)
    for z in(0,.66,1.3): m.box('enamel_white',0,-.036,z,1.18,.05,.06 if z!=.66 else .035,.006)
    m.box('enamel_white',0,-.07,-.04,1.28,.14,.04,.008)
@model
def stencil(m):
    for i in range(4):
        for j in range(3):
            x=-.6+i*.4+.2*(j%2); z=-.35+j*.36
            m.slab('enamel_white',[(x-.07,z),(x+.07,z),(x+.045,z-.035),(x-.045,z-.035)],.002,0,-.004,0,0,'xz').slab('enamel_red',[(x-.004,z+.008),(x-.004,z+.1),(x+.055,z+.015)],.002,0,-.004,0,0,'xz')
@model
def flat_edge(m):
    m.box('wallpaper_blue',0,0,0,.75,.012,2.7,0,rz=9).box('linen',0,.012,0,.75,.004,2.7,0,rz=9)
    for x in(-.35,.35): m.box('wood_pale',x*.985,.035+x*.156,0,.05,.03,2.7,.002,rz=9)
    for z in(.02,1.3,2.64): m.box('wood_pale',0,.035,z,.7,.03,.05,.002,rz=9)
@model
def toy_rabbit(m):
    m.ball('wool_grey',0,0,.09,.07,.055,.09).ball('wool_grey',0,-.01,.215,.052,.05,.055).ball('wool_grey',-.022,0,.3,.017,.012,.06).box('linen',.024,0,.262,.02,.014,.012,.003)
    for s in(-1,1): m.ball('wool_grey',s*.045,-.055,.025,.026,.05,.025).ball('wool_grey',s*.072,-.02,.13,.02,.022,.05).cyl('jet',s*.02,-.056,.225,.006,.004,ax='y',seg=10)
    m.box('hat_lilac',0,-.03,.155,.08,.05,.015,.005)
@model
def night_light(m): m.cyl('enamel_white',0,0,0,.05,.012).cyl('shade_glow',0,0,.012,.034,.07).cyl('brass',0,0,.082,.036,.01)
@model
def curtain_ships(m):
    m.tube('brass',[(-1.05,0,2.0),(1.05,0,2.0)],.012,8)
    for i in range(14): m.box('hat_blue_cloth',-.95+i*.146,.02*math.sin(i*1.7),.1,.15,.02,1.9,.008,rz=14*math.sin(i*2.1))
    for i in range(19):
        x=-.86+.43*(i%5)+.1*(i//5%2); z=.35+.42*(i//5); y=-.034
        m.slab('linen',[(x-.06,z),(x+.06,z),(x+.04,z-.03),(x-.04,z-.03)],.003,0,y,0,0,'xz').slab('linen',[(x,z+.01),(x,z+.09),(x+.05,z+.015)],.003,0,y,0,0,'xz')
@model
def rocking_horse(m):
    for s in(-1,1): m.tube('enamel_red',[(s*.13,-.48,.14),(s*.13,-.25,.05),(s*.13,0,.025),(s*.13,.25,.05),(s*.13,.48,.14)],.02,8).tube('enamel_white',[(s*.09,-.22,.42),(s*.13,-.32,.08)],.032,10).tube('enamel_white',[(s*.09,.2,.42),(s*.13,.3,.08)],.032,10).ball('jet',s*.062,-.47,.78,.011)
    m.soft('enamel_white',0,0,.36,.24,.6,.24,puff=.5,noise=0).tube('enamel_white',[(0,-.2,.5),(0,-.3,.64),(0,-.4,.76)],.08,14).ball('enamel_white',0,-.5,.74,.062,.12,.065).box('leather_ox',0,.02,.575,.2,.24,.04,.018)
    for s in(-1,1): m.box('enamel_white',s*.035,-.4,.83,.02,.025,.06,.006)
    m.tube('hat_brown',[(0,-.38,.86),(0,-.26,.74),(0,-.2,.62)],.03,8).tube('hat_soot',[(0,.3,.56),(0,.4,.5),(0,.42,.32)],.035,8)
@model
def key_board_big(m):
    m.box('wood_dark',0,.012,-.05,1.15,.024,.62,.005)
    for j in range(3):
        for i in range(10):
            x=-.5+i*.111; z=.45-j*.19; b=(i,j) in((2,0),(7,1),(4,2)); m.tube('brass' if b else 'iron',[(x,0,z),(x,-.02,z),(x,-.024,z+.012)],.003,6)
            if not b and (i*3+j)%7: m.lathe('iron',[(.009,-.0015),(.013,-.0015),(.013,.0015),(.009,.0015)],x,-.018,z-.012,'y',14).box('iron',x,-.018,z-.075,.004,.003,.052,0).box('iron',x+.006,-.018,z-.075,.01,.003,.012,0)
            m.box('paper',x,-.002,z+.03,.05,.002,.02,0)
@model
def blanket_fold(m):
    for i in range(4): m.box('wool_grey',0,0,i*.022,.42-.01*i,.34-.008*i,.024,.011,3)
    m.box('linen',.13,-.12,.0895,.09,.045,.002,0).box('hat_soot',.13,-.12,.091,.05,.018,.001,0)
@model
def bed_table(m):
    m.box('wood_pale',0,0,.66,.46,.36,.025,.005).box('wood_pale',0,0,.52,.4,.3,.13,.004).ball('brass',0,-.158,.585,.012)
    for x in(-.18,.18):
        for y in(-.13,.13): m.box('wood_pale',x,y,0,.035,.035,.54,.004)
@model
def chair_plush(m):
    for x in(-.21,.21):
        for y in(-.2,.2): m.lathe('gilt',[(0,0),(.014,0),(.022,.1),(.016,.2),(.026,.36),(0,.36)],x,y,0,'z',14)
    m.box('gilt',0,0,.36,.5,.48,.06,.012).box('velvet_red',0,-.01,.41,.46,.44,.09,.04,3)
    m.box('gilt',0,.22,.42,.48,.045,.62,.014,rx=-7).box('velvet_red',0,.205,.5,.38,.06,.46,.028,3,rx=-7)
    m.tube('gilt',[(-.24,.29,1.02),(-.12,.31,1.1),(0,.315,1.13),(.12,.31,1.1),(.24,.29,1.02)],.02,8).ball('gilt',0,.31,1.15,.03)
    for s in(-1,1): m.tube('gilt',[(s*.24,.22,.68),(s*.25,.0,.68),(s*.25,-.17,.65),(s*.23,-.2,.42)],.017,8).box('velvet_red',s*.25,0,.685,.05,.2,.03,.014,3)
@model
def chairs_stack(m):
    for i in range(4):
        x=-.75+i*.5
        for j in range(3 if i<3 else 2):
            z=j*.5; f=j%2
            m.box('velvet_red',x,0,z+.4,.44,.42,.08,.035,3).box('gilt',x,0,z+.36,.46,.44,.05,.01)
            for a in(-.19,.19):
                for b in(-.18,.18): m.cyl('gilt',x+a,b,z+(0 if not f else .44),.014,.38)
            if j==0: m.box('gilt',x,.2,.42,.44,.04,.55,.012,rx=-6).box('velvet_red',x,.18,.5,.34,.05,.4,.024,3,rx=-6)
    m.box('paper',-.2,-.23,.38,.12,.004,.16,0,rz=4)
@model
def scrape_lines(m):
    for s in(-1,1): m.tube('scrape',[(s*.2+.012*math.sin(i*1.3),-1.2+i*.2,0) for i in range(13)],.006,6)
@model
def candle_ring(m):
    for i in range(7):
        a=math.pi*(i/6)*1.0+math.pi; x,y=.75*math.cos(a),.45*math.sin(a); h=.035+.03*((i*5)%3)/3
        m.lathe('linen',[(.05+.01*(i%3),0),(.045,.004),(.018,.007),(.014,h),(.009,h-.006),(0,h-.006)],x,y,0,'z',16).cyl('hat_soot',x,y,h-.008,.0015,.014)
@model
def towel_rack(m):
    for s in(-1,1): m.box('wood_dark',s*.5,0,0,.04,.4,.03,.004).box('wood_dark',s*.5,0,.02,.035,.035,1.5,.004)
    for j,z in enumerate((.62,1.02,1.44)):
        m.cyl('wood_dark',-.5,0,z,.012,1.0,ax='x')
        for i in range(3): x=-.32+i*.32; m.box('linen',x,-.016,z-.36,.27,.008,.37,.003).box('enamel_red',x,-.021,z-.33,.27,.002,.018,0).box('hat_soot',x,-.021,z-.24,.09,.002,.12,0).box('hat_soot',x-.04,-.021,z-.13,.012,.002,.12,0)
@model
def typewriter(m):
    m.slab('ebony',[(-.16,0),(.15,0),(.15,.12),(.02,.12),(-.05,.06),(-.16,.035)],.32,0,0,0,.01,'yz',3).cyl('rubber',-.17,.1,.145,.022,.34,ax='x').box('ebony',0,.02,.12,.24,.1,.035,.01)
    for s in(-1,1): m.cyl('bakelite',s*.185,.1,.145,.02,.02,ax='x')
    for j in range(4):
        for i in range(10): m.cyl('ivory',-.125+i*.027+j*.005,-.14+j*.027,.045+j*.012,.0095,.006,seg=12)
    m.box('paper',0,.118,.15,.21,.0015,.2,0,rx=-10)
    for i in range(7): m.box('ink',-.005,.1125+.004*i,.2+.0175*i,.16-.05*(i==6),.001,.004,0,rx=-10)
    m.tube('steel',[(.19,.1,.16),(.23,.06,.17)],.004,6)
@model
def signpost(m):
    m.lathe('iron',[(0,0),(.12,0),(.12,.06),(.045,.2),(.04,2.7),(.07,2.75),(0,2.86)],seg=12)
    m.box('paint_green',.42,0,2.36,.86,.05,.24,.01,rz=0).box('paper',.42,-.028,2.42,.74,.004,.12,0)
    m.box('paint_green',-.42,0,2.02,.86,.05,.24,.01).box('paper',-.42,-.028,2.08,.74,.004,.12,0)
@model
def tin_paste(m): m.box('enamel_red',0,0,0,.09,.09,.07,.02).box('steel',0,0,.068,.092,.092,.012,.006).box('paper',0,-.046,.015,.06,.003,.04,0)
@model
def gloves_x(m):
    for s in(-1,1):
        m.box('enamel_red',s*.07,0,0,.09,.16,.02,.01,rz=s*8)
        for i in range(4): m.box('enamel_red',s*.07-.033+i*.022,.115,.0,.018,.08,.017,.007,rz=s*4)
@model
def long_clock(m):
    m.box('wood_dark',0,0,0,.62,.36,.34,.02).box('wood_dark',0,0,.34,.44,.28,1.2,.012).box('wood_dark',0,0,1.54,.6,.36,.62,.02).box('wood_mid',0,0,2.16,.66,.4,.08,.02).box('ink',0,-.142,.44,.26,.006,1.0,0).box('brass',0,-.15,.62,.13,.012,.13,.06).box('brass',0,-.148,.74,.014,.008,.62,0)
    m.box('ivory',0,-.183,1.62,.44,.008,.44,.004)
    for i in range(12): a=i*math.pi/6; m.box('ink',math.sin(a)*.18,-.189,1.84+math.cos(a)*.18-.02,.016,.004,.04,0)
    m.box('ink',.05,-.192,1.8,.1,.005,.016,0,rz=0).box('ink',.07,-.194,1.77,.15,.005,.012,0)
    for i in range(5): m.box('glass_clear',-.12+i*.06,-.2,1.64+(i*7%5)*.07,.05,.003,.1,0)
@model
def safe_x(m): m.box('iron',0,0,0,.66,.58,.9,.03).box('enamel_green',0,-.292,.06,.56,.02,.78,.01).box('brass',-.12,-.32,.44,.12,.05,.12,.05).box('steel',.14,-.33,.46,.16,.03,.03,.008).box('steel',.2,-.33,.4,.03,.03,.15,.008)
@model
def ghost_car(m):
    m.box('enamel_red',0,0,.14,.95,1.5,.3,.08).box('enamel_red',0,.62,.4,.95,.16,.6,.06).box('leather_black',0,.3,.42,.8,.5,.08,.03).box('ink',0,-.76,.2,.8,.06,.4,.05).box('brass',0,-.82,.16,1.0,.06,.09,.03)
    for x in(-.18,.18): m.box('ivory',x,-.8,.44,.11,.04,.11,.05).box('ink',x,-.825,.47,.04,.01,.05,.01)
    for i in range(7): m.box('ivory',-.24+i*.08,-.8,.3,.04,.03,.07,.004)
    for x in(-.35,.35):
        for y in(-.5,.5): m.box('iron',x,y,0,.06,.24,.22,.05)
@model
def ghost_x(m):
    m.lathe('linen',[(0,1.75),(.1,1.72),(.14,1.6),(.13,1.45),(.27,1.3),(.31,.9),(.4,.4),(.5,.05),(.49,.04)],0,0,0,seg=20)
    for x in(-.055,.055): m.box('ink',x,-.128,1.57,.045,.03,.065,.012)
    m.box('ink',0,-.13,1.47,.05,.03,.05,.012)
@model
def lever_x(m): m.box('iron',0,0,0,.24,.2,1.0,.02).box('iron',0,-.1,.92,.05,.05,.5,.01,rx=20).box('enamel_red',0,-.3,1.38,.08,.08,.12,.03).box('paper',0,-.103,.6,.16,.004,.1,0)
@model
def tarp_x(m):
    m.box('canvas_paint',0,0,0,.62,1.8,.24,.11).box('canvas_paint',0,.72,.12,.34,.36,.22,.1).box('canvas_paint',0,-.2,.14,.52,.8,.2,.09).box('leather_black',.1,-.96,.03,.1,.24,.1,.04).box('leather_black',-.1,-.96,.03,.1,.24,.1,.04)
def house(m,w,floors,wall,trim,seed,shop=None,door=None):
    """A street front, w metres wide. Front face at y=0, one mesh, so a whole street stays cheap."""
    r=random.Random(seed); g=3.6; f=2.9; H=g+floors*f
    m.box(wall,0,.8,0,w,1.6,H,0).box(trim,0,-.06,g-.18,w,.14,.2,.02).box(trim,0,-.12,H-.3,w+.1,.3,.34,.03).box('soot',0,.7,H,w,1.7,.12,0).box('stone_wet',0,-.02,0,w,.06,.5,.01)
    n=max(2,int(w/2.1)); step=w/n
    for fl in range(floors):
        for i in range(n):
            x=-w/2+step*(i+.5); z=g+fl*f+.55; lit=r.random()<.36
            m.box('window_lit' if lit else 'window_dark',x,-.005,z,.95,.02,1.6,0).box(trim,x,-.06,z-.14,1.25,.16,.12,.01).box(trim,x,-.05,z+1.6,1.2,.12,.16,.01).box('wood_dark',x,-.03,z+.78,.95,.04,.05,0).box('wood_dark',x,-.03,z,.045,.04,1.6,0)
            for s in(-.5,.5): m.box('wood_dark',x+s,-.03,z,.06,.05,1.6,0)
            if lit and r.random()<.6: m.box('lace',x-.28,-.02,z,.3,.012,1.6,0)
    if shop:
        x0,sw=shop; m.box('wood_dark',x0,-.08,.0,sw+.3,.18,.6,.02).box('window_lit',x0,-.05,.6,sw,.03,1.9,0).box('wood_dark',x0,-.1,2.5,sw+.4,.24,.55,.03)
        for i in range(4): m.box('wood_dark',x0-sw/2+sw*i/3,-.09,.6,.07,.08,1.9,.005)
    if door is not None: m.box(trim,door,-.07,0,1.36,.16,2.5,.02).box('soot',door,-.13,0,1.04,.08,2.14,0).box(trim,door,-.16,2.5,1.7,.36,.14,.02)
@model
def house_a(m): house(m,8,3,'brick','stone_wet',3,(1.6,3.6),-2.6)
@model
def house_b(m): house(m,10,2,'plaster_green','plaster_cream',8,None,0)
@model
def house_c(m): house(m,7,4,'brick','plaster_cream',12,(-.9,3.4),2.4)
@model
def house_d(m): house(m,12,4,'concrete','stone_wet',21,None,0)
@model
def street_lamp(m): m.lathe('iron',[(0,0),(.17,0),(.17,.1),(.09,.35),(.05,.5),(.045,3.3),(.1,3.36),(0,3.4)],seg=14).lathe('bulb',[(0,3.42),(.12,3.44),(.17,3.8),(0,3.82)],seg=12).lathe('iron',[(.21,3.8),(.2,3.86),(.05,4.02),(0,4.1)],seg=12)
@model
def news_stand(m):
    m.box('paint_green',0,.25,0,1.7,.1,2.2,.02).box('paint_green',0,-.1,0,1.7,.8,.85,.02).box('paint_green',0,-.2,2.15,2.0,1.3,.09,.02)
    for x in(-.82,.82): m.box('paint_green',x,-.1,.8,.07,.8,1.4,.01)
    for i in range(5): m.box('paper',-.62+i*.31,-.15,.86,.26,.36,.05+.02*(i%3),0,rz=(-1)**i*3)
    for i in range(4): m.box('paper',-.56+i*.37,.19,1.2,.27,.012,.4,0)
@model
def phone_box(m):
    m.box('enamel_red',0,0,0,.95,.95,.18,.01).box('enamel_red',0,0,2.2,1.0,1.0,.3,.05).box('window_lit',0,0,2.26,.6,1.02,.14,0).box('iron',0,.3,1.0,.3,.2,.45,.03)
    for x in(-.43,.43):
        for y in(-.43,.43): m.box('enamel_red',x,y,.18,.09,.09,2.05,.01)
    for i in range(4): m.box('enamel_red',-.44,0,.5+i*.45,.03,.8,.03,0).box('enamel_red',.44,0,.5+i*.45,.03,.8,.03,0)
@model
def hallam_front(m):
    m.box('brick',0,.5,0,20,1.4,7,0).box('stone_wet',0,-.25,3.2,20.1,.12,.18,.02).box('stone_wet',0,-.3,6.8,20.3,.4,.3,.03).box('soot',0,.4,7.1,20.4,1.8,.5,.02)
    def win(x,z,lit,gap):
        m.box('window_lit' if lit else 'window_dark',x,-.21,z,1.1,.02,1.8,0).box('stone_wet',x,-.26,z-.16,1.5,.2,.14,.01).box('stone_wet',x,-.25,z+1.8,1.5,.16,.2,.01)
        for i in(-.55,0,.55): m.box('ivory',x+i,-.24,z,.06,.05,1.8,0)
        for i in(0,.88,1.76): m.box('ivory',x,-.24,z+i,1.1,.05,.05,0)
        for s_ in(-1,1): m.box('velvet_green',x+s_*(.55-(.55-gap)/2),-.222,z,.55-gap,.012,1.8,0)
    for i,x in enumerate((-7.4,-3.7,0,3.7,7.4)): win(x,3.9,i==4,.12 if i==4 else .3)
    for x in(-3.7,0,3.7,7.4): win(x,.9,x<1,.34)
    for k in range(60):
        r=random.Random(k); m.box('leaf',9.3-r.random()**2*2.4,-.24,r.random()*6.2,.34,.1,.34,.05,ry=r.random()*90)
@model
def gong_x(m):
    for x in(-.42,.42): m.box('wood_dark',x,0,0,.06,.3,.06,.01).box('wood_dark',x,0,.05,.06,.06,1.15,.01)
    m.box('wood_dark',0,0,1.18,1.0,.07,.07,.01).cyl('brass',0,0,.68,.3,.03,ax='y').cyl('brass',0,-.02,.68,.08,.05,ax='y').box('rope',-.18,0,.95,.012,.012,.24,0).box('rope',.18,0,.95,.012,.012,.24,0)
@model
def wedding_cake(m):
    m.lathe('linen',[(1.1,0),(1.08,.05),(1.03,.4),(1.0,.74),(.98,.76),(0,.765)],seg=40)
    z=.77
    for r,h,n in((.8,.78,26),(.52,.42,18),(.32,.36,12)):
        m.lathe('ivory',[(0,z),(r,z),(r,z+h-.03),(r-.03,z+h),(0,z+h)],seg=44)
        for i in range(n):
            a=i/n*6.283; m.ball('ivory',math.cos(a)*r,math.sin(a)*r,z+.03,.045,.045,.04,8); m.ball('biscuit_pink' if i%2 else 'ivory',math.cos(a)*(r-.03),math.sin(a)*(r-.03),z+h+.01,.04,.04,.035,8)
        z+=h
    m.box('ink',-.02,0,z,.07,.06,.17,.02).ball('skin_dead',-.02,0,z+.2,.028,.028,.032,8).box('linen',.07,0,z,.1,.09,.15,.03).ball('skin_dead',.07,0,z+.18,.026,.026,.03,8)
    m.box('ink',0,-.79,.98,.5,.05,.44,.02).box('ivory',.3,-.88,.8,.22,.16,.05,.01,rz=20).box('ivory',-.33,-.86,.79,.18,.14,.07,.01,rz=-30)
@model
def banquet_table(m):
    m.box('linen',0,0,.02,3.2,.86,.74,.02).box('linen',0,0,.755,3.26,.92,.02,.005)
    for i in range(8):
        x=-1.4+i*.4; m.lathe('brass',[(0,.775),(.055,.775),(.05,.79),(.014,.81),(.018,.95),(.03,.97),(0,.97)],x,.1*(-1)**i,0,seg=12).cyl('wax',x,.1*(-1)**i,.97,.011,.09+.02*(i%3))
        m.cyl('china',x,-.28,.777,.1,.012)
@model
def wine_glass(m): m.lathe('glass_clear',[(0,0),(.034,0),(.034,.004),(.005,.01),(.005,.08),(.03,.11),(.036,.15),(.03,.19),(.028,.19),(.034,.15),(0,.1)],seg=20).box('silver',.07,0,0,.016,.15,.005,.002)
@model
def marble_pin(m): m.cyl('marble',0,0,.035,.034,.3,ax='x').cyl('wood_pale',.2,0,.035,.014,.1,ax='x').cyl('wood_pale',-.2,0,.035,.014,.1,ax='x')
@model
def knife_roll(m):
    m.box('canvas_paint',0,0,0,.5,.34,.012,.004).box('canvas_paint',.2,0,.012,.09,.3,.012,.003)
    for i in range(6): m.box('wood_dark',-.2+i*.06,-.1,.012,.022,.11,.016,.004).box('steel',-.2+i*.06,.05,.013,.024,.19,.003,0)
@model
def sleeping_car(m):
    m.box('coach_green',0,0,1.0,15,2.9,2.3,.05).box('soot',0,0,3.3,15.1,3.0,.35,.15).box('brass',0,-1.47,1.75,15,.02,.05,0).box('brass',0,-1.47,3.05,15,.02,.04,0).box('iron',0,0,.65,14.6,2.4,.35,.02)
    for i in range(9):
        x=-6.6+i*1.65
        if abs(x-.8)>.7: m.box('window_lit' if i%3!=1 else 'window_dark',x,-1.462,1.95,1.0,.02,.85,0).box('wood_dark',x,-1.47,1.88,1.12,.03,.07,.005).box('wood_dark',x,-1.47,2.8,1.12,.03,.07,.005)
    for x in(-5.6,-4.2,4.2,5.6): m.cyl('iron',x,-1.0,.45,.45,.12,ax='y')
@model
def engine_tender(m):
    m.box('iron',0,0,.75,5.4,2.6,.3,.02).box('coach_green',0,-1.25,1.05,5.2,.1,1.3,.02).box('coach_green',0,1.25,1.05,5.2,.1,1.3,.02).box('coach_green',2.6,0,1.05,.1,2.6,1.3,.02).box('coach_green',-2.6,0,1.05,.1,2.6,1.0,.02).box('brass',0,-1.31,1.3,4.8,.02,.04,0).box('brass',0,-1.31,2.1,4.8,.02,.04,0)
    r=random.Random(7)
    for i in range(260):
        x=r.uniform(-2.4,2.4); y=r.uniform(-1.1,1.1); h=2.05+.85*math.exp(-((x-1.0)/1.0)**2)-.12*abs(y); m.box('soot' if i%3 else 'ink',x,y,h-.1,r.uniform(.16,.36),r.uniform(.16,.34),r.uniform(.14,.28),.03,rx=r.uniform(-40,40),ry=r.uniform(-40,40),rz=r.uniform(0,90))
    for x in(-1.8,0,1.8): m.cyl('iron',x,-1.15,.5,.5,.12,ax='y')
    m.cyl('iron',5.2,0,1.9,.85,3.6,ax='x').box('coach_green',3.0,0,1.0,1.1,2.6,2.3,.04).box('soot',3.0,0,3.3,1.4,2.8,.12,.04).box('window_lit',3.0,-1.31,2.2,.6,.02,.6,0).box('iron',4.8,0,.75,4.4,2.4,.3,.02).cyl('iron',6.4,0,2.9,.22,.7).cyl('brass',4.9,0,2.85,.24,.35)
    for x in(3.4,4.8,6.2): m.cyl('enamel_red',x,-1.15,.62,.62,.12,ax='y')
@model
def ash_pan(m):
    m.box('iron_rust',0,0,0,1.0,.7,.04,.01).box('iron_rust',0,-.35,0,1.0,.03,.12,0).box('iron_rust',0,.35,0,1.0,.03,.12,0); r=random.Random(3)
    for i in range(40): m.box('soot' if i%2 else 'stone_wet',r.uniform(-.42,.42),r.uniform(-.28,.28),.03,.09,.08,.05,.01,rz=r.uniform(0,90),rx=r.uniform(-30,30))
    for i in range(6): m.cyl('brass',-.1+.05*i,.03*(-1)**i-.05,.09,.012,.006)
    m.box('ember',.2,.1,.05,.08,.07,.04,.01)
@model
def hat_bird(m):
    m.lathe('hat_lilac',[(.098,0),(.22,-.012),(.235,.0),(.225,.012),(.112,.02),(.108,.07),(.09,.1),(0,.108)],seg=40).cyl('ink',0,0,.02,.113,.022).ball('feather',.075,-.09,.055,.032,.045,.03).ball('feather',.082,-.13,.085,.019,.02,.019).box('brass',.084,-.155,.082,.006,.018,.005,.001).box('feather',.06,-.035,.06,.03,.1,.008,.003,rx=35).box('ink',.1,-.137,.088,.005,.005,.005,0)
@model
def hat_felt(m): m.lathe('hat_brown',[(.098,0),(.16,-.008),(.165,.0),(.158,.008),(.108,.014),(.105,.07),(.085,.1),(.03,.092),(0,.088)],seg=36).cyl('ink',0,0,.014,.109,.024)
@model
def cap_fireman(m): m.lathe('hat_soot',[(.1,-.01),(.104,.03),(.115,.05),(.105,.08),(0,.095)],seg=32).box('hat_soot',0,-.115,-.006,.15,.09,.012,.005,rx=14)
@model
def jury_table(m):
    m.box('wood_mid',0,0,.72,3.9,1.15,.055,.012).box('leather_ox',0,0,.7755,3.5,.8,.002,0)
    for x in(-1.7,1.7): m.box('wood_dark',x,0,0,.1,.9,.08,.02).box('wood_dark',x,0,.08,.12,.3,.64,.02)
    m.box('wood_dark',0,0,.2,3.4,.08,.08,.01)
def _knife(m,nick,z=0.):
    m.slab('steel',[(0,0),(.0,.024),(.09,.022),(.125,.004),(.09,-.003)],.0022,0,0,0,b=.0005,plane='xy') if False else m.box('steel',.055,0,z+.006,.115,.024,.0022,.0008,taper=.96).box('steel',.118,.002,z+.006,.02,.014,.002,.0008)
    m.box('ivory' if nick else 'bone',-.05,0,z,.105,.022,.016,.006).box('brass',.004,0,z+.001,.007,.025,.015,.002)
    for x in(-.075,-.03): m.cyl('brass',x,0,z+.0155,.0025,.001,seg=10)
    if nick: m.box('ink',.022,-.0115,z+.0055,.007,.005,.004,.0005,rz=40).box('ink',-.05,.0,z+.016,.016,.007,.0004,0)
    else: m.box('ink',.06,0,z+.0083,.05,.005,.0003,0)
@model
def knife_bone(m): m.box('paper_dark',0,0,0,.34,.2,.002,.0005); _knife(m,True,.002)
@model
def knife_plate(m): _knife(m,False)
@model
def parcel_wrap(m):
    m.box('parcel',0,0,0,.36,.28,.003,.001).box('parcel',-.07,.02,.003,.18,.2,.004,.001,rz=8).box('paper',.09,-.06,.004,.09,.06,.0012,0)
    m.tube('biscuit_pink',[(-.12,-.02,.008),(-.04,.03,.012),(.03,-.02,.012),(.06,.04,.01),(.12,.02,.008),(.14,-.05,.006)],.0035,6).tube('biscuit_pink',[(.02,-.02,.012),(.0,.05,.012),(.05,.06,.01),(.04,0,.012)],.0035,6)
@model
def parcel_string(m):
    m.box('parcel',0,0,0,.36,.28,.003,.001).box('parcel',.06,.03,.003,.2,.18,.004,.001,rz=-6).box('paper',-.08,-.06,.004,.1,.06,.0012,0)
    for i in range(3): m.box('ink',-.08,-.045-.014*i,.0053,.07-.01*i,.002,.0004,0)
    m.tube('rope',[(-.13,.06,.008),(-.05,.02,.01),(.04,.05,.009),(.13,.0,.008),(.1,-.07,.006)],.0025,6)
@model
def brief_roll(m): m.cyl('paper',-.16,0,.032,.03,.32,ax='x').tube('biscuit_pink',[(.01,-.032,.032),(.01,0,.0645),(.01,.032,.032),(.01,0,.001)],.004,6,closed=True).ball('biscuit_pink',-.012,-.012,.066,.016,.008,.005,10).ball('biscuit_pink',.032,-.012,.066,.016,.008,.005,10).box('paper_dark',.158,0,.03,.006,.02,.02,0)
def _hand(m,sk,nail,real):
    m.tube(sk,[(0,.115,.03),(0,.07,.031),(0,.045,.03)],[.029,.028,.032],16).soft(sk,0,-.005,.008,.088,.105,.04,puff=.35)
    for i,(x,l,rz) in enumerate(((-.032,.066,.012),(-.011,.078,.0),(.011,.073,-.004),(.031,.056,-.012))):
        a=[(x,-.045,.03),(x*1.12,-.045-l*.5,.036),(x*1.22,-.045-l,.022)]; m.tube(sk,a,[.0115,.0105,.008],12).ball(sk,*a[2],.0082,.01,.0078,12).ball(nail,a[2][0],a[2][1]-.002,a[2][2]+.0055,.0052,.007,.003,10)
    m.tube(sk,[(-.036,.03,.028),(-.06,.0,.03),(-.071,-.035,.026)],[.015,.0125,.0095],12).ball(sk,-.071,-.037,.026,.0098,.012,.009,12).box(nail if not real else 'nail',-.0725,-.042,.0335,.01,.012,.002,.001).box('ink',-.063,-.012,.0415,.014,.0018,.0012,0,rz=30)
    if real: m.ball('ink_violet',-.071,-.0415,.0205,.0085,.011,.006,14).cyl('bone',0,.108,.03,.009,.009,ax='y',seg=12).cyl('flesh',0,.1125,.03,.0285,.003,ax='y',seg=18)
    else: m.cyl('ink',.0,.1135,.03,.0035,.003,ax='y',seg=10)
@model
def hand_real(m): _hand(m,'skin_dead','nail',True)
@model
def hand_wax(m): _hand(m,'wax','wax',False)
@model
def cupboard_x(m):
    m.box('wood_mid',0,0,0,1.0,.46,1.9,.015)
    for s in(-1,1): m.box('wood_dark',s*.245,-.235,.08,.47,.02,1.74,.006).box('wood_mid',s*.245,-.247,.18,.33,.012,.68,.004).box('wood_mid',s*.245,-.247,1.0,.33,.012,.68,.004)
    m.box('steel',0,-.262,.96,.05,.02,.055,.005).tube('steel',[(-.016,-.262,1.01),(-.016,-.262,1.04),(.016,-.262,1.04),(.016,-.262,1.01)],.005,8)
@model
def coffin(m):
    for x in(-.62,.62):
        m.box('wood_pale',x,0,.44,.09,.8,.07,.01,ry=(4 if x<0 else -4))
        for y in(-.32,.32): m.box('wood_pale',x-.05,y,0,.05,.05,.47,.006,ry=6).box('wood_pale',x+.05,y,0,.05,.05,.47,.006,ry=-6)
    o=[(-1.0,.17),(-.55,.31),(.98,.2),(.98,-.2),(-.55,-.31),(-1.0,-.17)]
    m.slab('wood_dark',o,.4,0,0,.71,b=.012,plane='xy').slab('wood_dark',[(x*1.02,y*1.06) for x,y in o],.05,0,0,.94,b=.012,plane='xy').slab('char_white',[(x*1.006,y*1.025) for x,y in o],.006,0,0,.914,b=0,plane='xy')
    m.box('brass',-.3,0,.965,.34,.16,.004,.001).box('ink',-.3,.03,.9692,.24,.014,.0005,0).box('ink',-.3,-.02,.9692,.18,.01,.0005,0)
    for x in(-.6,.05,.7):
        for s in(-1,1): m.tube('brass',[(x-.09,s*.29,.74),(x-.08,s*.325,.7),(x+.08,s*.325,.7),(x+.09,s*.29,.74)],.009,8)
    for x,y in((-.9,.13),(-.9,-.13),(-.5,.26),(-.5,-.26),(.4,.2),(.4,-.2),(.9,.16),(.9,-.16)): m.cyl('brass',x,y,.965,.011,.005,seg=14)
    r=random.Random(5)
    for i in range(22): m.ball('char_white',r.uniform(-.5,.9),-.255+r.uniform(-.06,.015),.968,r.uniform(.008,.03),r.uniform(.006,.014),.003,8)
@model
def wreath(m):
    r=random.Random(9)
    for i in range(4): m.tube('wood_dark',[((-.18,.18,0,0)[i]*1.0,.1 if i<2 else .28,0),(0,.12,1.05)],.012,6)
    for i in range(60):
        a=i/60*6.283; q=.26+r.uniform(-.045,.045); m.ball('leaf',q*math.cos(a),r.uniform(-.03,.05),.86+q*math.sin(a),.055,.022,.04,8)
    for i in range(16):
        a=i/16*6.283+.1; m.ball('linen' if i%3 else 'biscuit_pink',.26*math.cos(a),-.05,.86+.26*math.sin(a),.036,.026,.036,10)
@model
def lectern(m):
    m.lathe('brass',[(.24,0),(.24,.04),(.1,.09),(.045,.16),(.04,.8),(.075,.86),(.045,.92),(0,.94)],seg=28).ball('brass',0,0,1.0,.1,.09,.1).ball('brass',0,-.09,1.1,.045,.05,.045).box('brass',0,-.15,1.095,.012,.05,.014,.004)
    for s in(-1,1): m.box('brass',s*.17,.0,1.0,.24,.05,.17,.02,ry=s*-28)
    m.box('wood_dark',0,.06,1.17,.52,.38,.025,.006,rx=20).box('leather_black',0,.06,1.2,.44,.32,.03,.004,rx=20).box('paper',-.1,.06,1.232,.19,.28,.012,.004,rx=20).box('paper',.1,.06,1.232,.19,.28,.012,.004,rx=20)
@model
def guest_book(m): m.box('leather_ox',0,0,0,.44,.3,.012,.004).box('paper',-.105,0,.012,.2,.27,.016,.004).box('paper',.105,0,.012,.2,.27,.02,.004).box('ink',.1,-.08,.0325,.12,.0015,.0004,0).box('ink',.045,-.075,.0325,.012,.002,.0004,0,rz=45).box('ink',.045,-.075,.0325,.012,.002,.0004,0,rz=-45).cyl('wood_dark',.0,.12,.034,.004,.17,ax='x',seg=8)
@model
def coat_grey(m):
    m.cyl('wood_dark',0,.02,0,.2,.03).cyl('wood_dark',0,.02,.03,.02,1.6)
    m.lathe('wool_grey',[(.2,.42),(.27,.44),(.245,.8),(.21,1.12),(.225,1.36),(.17,1.5),(.075,1.56),(0,1.57)],seg=28)
    for s in(-1,1): m.tube('wool_grey',[(s*.17,.0,1.46),(s*.27,-.01,1.3),(s*.3,-.03,1.02),(s*.29,-.06,.78)],[.07,.075,.065,.06],14).box('wool_grey',s*.13,-.235,.78,.13,.02,.06,.006,rz=s*20).box('wool_grey',s*.075,-.165,1.36,.09,.03,.17,.01,rz=s*18,ry=s*-20)
    m.tube('wool_brown',[(-.075,.05,1.55),(-.085,-.04,1.54),(0,-.085,1.5),(.085,-.04,1.54),(.075,.05,1.55)],.02,8).box('linen',0,.045,1.572,.06,.02,.003,.0005)
    for i in range(1,4): m.cyl('bakelite',.015,-.236-.008*i,1.32-i*.17,.014,.006,ax='y',seg=14)
    m.box('ink',.015,-.222,1.3,.022,.012,.022,.004,rz=20)
@model
def label_fan(m):
    for i in range(5):
        x=-.2+i*.1; m.box('parcel',x,(-1)**i*.008,.0,.075,.13,.0016,.0005,rz=-6+3*i).cyl('enamel_red',x,.05,.0016,.006,.0006,seg=12)
        for k in range(4 if i<4 else 5): m.box('ink',x,.022-k*.018,.0018,.05-.01*(k%2),.0022,.0003,0,rz=-6+3*i)
@model
def speaking_tube(m): m.box('wood_dark',0,.03,-.1,.16,.02,.75,.006).tube('brass',[(0,-.02,.62),(0,-.02,.18),(0,-.05,.08),(0,-.12,.04)],.018,12).lathe('brass',[(.018,0),(.022,.02),(.05,.06),(.047,.062),(.012,.02),(0,.02)],0,-.1,.045,ax='y',seg=24)
@model
def boot_built(m):
    m.box('leather_black',0,-.02,0,.098,.285,.075,.018).box('rubber',0,-.02,0,.1,.288,.012,.004).soft('leather_black',0,-.07,.07,.095,.18,.075,puff=.4).tube('leather_black',[(0,.055,.09),(0,.06,.18),(0,.065,.29)],[.05,.046,.053],18).tube('leather_brown',[(0,.065,.288),(0,.065,.293)],[.053,.05],18)
    for i in range(5): m.box('ink',0,-.02+i*.012,.15+i*.028,.05,.004,.004,.001,rx=30)
@model
def grille_brass(m):
    m.box('brass',0,0,0,.34,.02,.2,.004)
    for i in range(6): m.box('ink',0,-.011,.025+i*.027,.28,.003,.012,0)
@model
def frame_big(m):
    m.box('wood_dark',0,0,0,1.0,.03,.6,.01).box('paper',0,-.016,.05,.9,.003,.5,0).box('dust',0,-.018,.12,.78,.002,.36,0)
    for i in range(9):
        x=-.32+i*.08; h=.2 if i<8 else .16; m.box('ink',x,-.02,.14+(.04 if i==8 else 0),.045,.003,h-.05,.004).ball('skin_dead',x,-.021,.14+.2,.015,.003,.018,8)
    m.box('wood_pale',.33,-.021,.14,.03,.003,.04,0).box('wood_dark',.365,-.021,.14,.004,.003,.15,0,ry=8)
def _berth(m,neat):
    m.box('wood_dark',0,0,0,1.96,.86,.42,.02).box('linen',0,0,.42,1.9,.8,.12,.04).box('wood_dark',0,.05,1.45,1.96,.7,.08,.02).box('linen',0,.05,1.53,1.9,.66,.1,.04)
    m.soft('linen',-.72,.0,.54,.36,.6,.12)
    if neat: m.box('wool_navy',.2,0,.535,1.36,.82,.035,.012).box('linen',-.44,0,.56,.16,.82,.02,.006)
    else: m.soft('wool_navy',.35,-.1,.52,1.0,.7,.26,puff=.5,noise=.05).soft('linen',-.1,-.3,.5,.6,.4,.18,puff=.5,noise=.05)
@model
def berth_bed(m): _berth(m,False)
@model
def berth_neat(m): _berth(m,True)
@model
def mail_sack(m): m.soft('canvas_paint',0,0,0,.52,.42,.66,puff=.4,noise=.02).soft('canvas_paint',0,0,.62,.2,.18,.2,puff=.3,noise=.02).cyl('steel',0,0,.64,.09,.03).box('enamel_red',.08,-.08,.6,.03,.02,.05,.004).box('ink',0,-.215,.25,.3,.006,.05,0)
# --- morgue / court
@model
def slab_table(m):
    m.box('steel',0,0,.82,.78,2.1,.04,.015,3)
    for x in(-.385,.385): m.box('steel',x,0,.85,.02,2.1,.035,.006)
    for y in(-1.04,1.04): m.box('steel',0,y,.85,.78,.02,.035,.006)
    m.lathe('steel',[(0,0),(.26,0),(.27,.03),(.12,.08),(.11,.8),(.16,.82),(0,.82)])
@model
def drawers_morgue(m):
    m.box('steel',0,.1,0,2.4,.6,2.1,.01)
    for i in range(3):
        for j in range(3): m.box('enamel_white',-.78+i*.78,-.21,.08+j*.68,.72,.04,.62,.02,3).tube('steel',[(-.68+i*.78,-.24,.4+j*.68),(-.68+i*.78,-.29,.4+j*.68),(-.52+i*.78,-.29,.4+j*.68),(-.52+i*.78,-.24,.4+j*.68)],.01).box('paper',-.95+i*.78+.4,-.232,.5+j*.68,.09,.002,.05,0)
@model
def sink(m):
    m.box('china',0,0,.72,.7,.48,.05,.02,3).box('china',0,.22,.75,.7,.05,.32,.02,3).box('china',0,-.215,.6,.7,.05,.17,.02,3).box('china',-.33,0,.6,.05,.48,.17,.02).box('china',.33,0,.6,.05,.48,.17,.02).box('china',0,0,.58,.66,.44,.03,.01)
    for x in(-.12,.12): m.tube('brass',[(x,.2,.95),(x,.1,.97),(x,.06,.93)],.012)
    m.tube('steel',[(0,0,.58),(0,0,.4),(0,.15,.3),(0,.24,.3)],.025)
@model
def kettle(m): m.lathe('steel',[(0,0),(.09,0),(.1,.02),(.085,.1),(.05,.14),(.012,.15),(.016,.17),(0,.175)]).tube('steel',[(.08,0,.05),(.13,0,.09),(.15,0,.13)],[.016,.012,.009]).tube('bakelite',[(-.06,0,.13),(-.05,0,.21),(.05,0,.21),(.06,0,.13)],.009)
@model
def biscuit_plate(m):
    m.lathe('china',[(0,.004),(.06,0),(.11,.014),(.112,.018),(.06,.007),(0,.008)])
    for i in range(7): m.lathe('biscuit_pink' if i%2 else 'biscuit',[(0,0),(.026,0),(.028,.005),(.026,.01),(0,.01)],.05*math.cos(i*.95)*(i>0),.05*math.sin(i*.95)*(i>0),.01+.004*i,seg=16)
@model
def basin(m): m.lathe('enamel_white',[(0,0),(.1,0),(.16,.07),(.175,.075),(.17,.08),(.1,.012),(0,.01)])
@model
def specimen_jar(m): m.cyl('glass_clear',0,0,0,.05,.14).cyl('formalin',0,0,.008,.045,.1).cyl('steel',0,0,.14,.052,.02).ball('flesh',0,0,.05,.028,.022,.03)
@model
def bench_judge(m):
    m.box('wood_dark',0,0,0,3,.8,1.25,.012).box('wood_dark',0,-.02,1.25,3.15,.9,.05,.012)
    for i in range(5): m.box('wood_mid',-1.16+i*.58,-.402,.2,.48,.02,.85,.012)
@model
def witness_box(m):
    for x in(-.5,.5): m.box('wood_dark',x,0,0,.05,1.0,1.0,.008)
    m.box('wood_dark',0,-.5,0,1.05,.05,1.0,.008).box('wood_mid',0,-.5,1.0,1.15,.14,.04,.01).box('wood_mid',0,0,0,1,1,.12,.006)
@model
def pew(m):
    m.box('wood_dark',0,0,.42,2.6,.42,.04,.008).box('wood_dark',0,.22,.42,2.6,.035,.5,.008,rx=-6)
    for x in(-1.25,0,1.25): m.box('wood_dark',x,.02,0,.05,.44,.62,.01)
@model
def stenotype(m):
    m.box('bakelite',0,0,.66,.24,.26,.07,.015,3,rx=6).box('bakelite',0,.09,.71,.16,.1,.05,.01).box('paper',0,.15,.73,.06,.002,.1,0)
    for i in range(11): m.box('ivory',-.09+i*.018,-.09,.722,.014,.035,.008,.002)
    for a in(90,210,330): m.tube('steel',[(0,0,.66),(math.cos(R(a))*.18,math.sin(R(a))*.18,0)],.007,8).ball('rubber',math.cos(R(a))*.18,math.sin(R(a))*.18,.006,.011,.011,.008,10)
@model
def cushion(m): m.soft('wool_grey',0,0,0,.36,.36,.07,puff=.3)
@model
def flag(m): m.cyl('wood_dark',0,0,0,.016,2.3,seg=12).lathe('brass',[(0,0),(.14,0),(.1,.04),(.02,.07),(0,.07)]).ball('brass',0,0,2.32,.03).drape('velvet_green',.17,0,2.2,.36,1.3,2,.07,4)
# --- car: every panel is its own node so it can dent and come off
@model
def car(m):
    P='paint_car'
    m.part('chassis').box('iron',0,0,.28,1.45,3.9,.12,.02).box('leather_brown',0,.28,.55,1.25,.5,.2,.05,3).box('leather_brown',0,.55,.68,1.25,.16,.52,.05,3,rx=-10).box('leather_brown',0,1.05,.55,1.25,.45,.2,.05,3).box('leather_brown',0,1.34,.66,1.25,.16,.5,.05,3,rx=-10)
    m.box('wood_mid',0,-.42,.86,1.32,.1,.2,.03).tube('bakelite',[(-.36+.17*math.cos(a/20*6.283),-.24-.04*math.sin(a/20*6.283),.98+.17*math.sin(a/20*6.283)) for a in range(20)],.012,8,True).cyl('ivory',-.36,-.485,.96,.05,.01,ax='y')
    m.box('iron',0,-1.25,.4,.6,.9,.36,.03).cyl('iron',0,-1.5,.78,.12,.08).tube('brass',[(.2,-1.2,.7),(.3,-1.3,.75),(.3,-1.7,.7)],.02)
    for x in(-.72,.72):
        for y in(-1.25,1.25):
            m.lathe('rubber',[(.2,-.085),(.33,-.085),(.36,-.05),(.36,.05),(.33,.085),(.2,.085)],x,y,.36,'x',36).lathe('steel',[(0,-.05),(.2,-.06),(.21,.06),(.08,.08),(0,.095)] if x>0 else [(0,.05),(.2,.06),(.21,-.06),(.08,-.08),(0,-.095)],x,y,.36,'x',28)
    for x in(-.66,.66): m.box(P,x,-.1,.3,.1,1.9,.12,.03).tube(P,[(x*.98,-.52,.98),(x*.86,-.2,1.46),(x*.86,1.0,1.5),(x*.94,1.66,1.02)],.032,8).tube(P,[(x*.98,.42,.95),(x*.86,.42,1.48)],.028,8)
    m.part('roof',(0,.4,1.48)).soft(P,0,.42,1.42,1.26,1.5,.13,puff=.3)
    m.part('hood',(0,-.58,.92)).slab(P,[(-.62,.0),(-.5,.13),(-.2,.2),(.2,.2),(.5,.13),(.62,0)],1.42,0,-1.28,.82,.012,'xz',3).box('steel',0,-1.3,1.02,.025,1.3,.02,.006)
    m.part('grille',(0,-1.98,.5)).slab('steel',[(-.26,-.24),(.26,-.24),(.32,.1),(.2,.32),(-.2,.32),(-.32,.1)],.07,0,-1.99,.66,.014)
    for i in range(9): m.box('ink',-.2+i*.05,-2.028,.48,.018,.006,.4,0)
    m.part('bumper',(0,-2.12,.38)).tube('steel',[(-.86,-1.98,.4),(-.6,-2.12,.4),(.6,-2.12,.4),(.86,-1.98,.4)],.045,12)
    m.part('bumper_rear',(0,2.1,.38)).tube('steel',[(-.86,1.98,.4),(-.6,2.1,.4),(.6,2.1,.4),(.86,1.98,.4)],.045,12)
    m.part('trunk',(0,1.6,1.0)).slab(P,[(1.42,.5),(1.58,1.02),(1.8,.94),(2.02,.7),(2.04,.5)],1.22,0,0,0,.03,'yz',3)
    for s,n in((-1,'l'),(1,'r')):
        m.part('fender_f'+n,(s*.78,-1.25,.7)).lathe(P,[(.4,-.13),(.47,-.13),(.49,0),(.46,.12),(.4,.13)],s*.76,-1.25,.36,'x',36).soft(P,s*.72,-1.25,.62,.3,1.15,.26,puff=.5)
        m.part('fender_r'+n,(s*.78,1.25,.7)).soft(P,s*.7,1.35,.45,.26,1.1,.52,puff=.3)
        for q,y,l in(('door_f'+n,-.02,.86),('door_r'+n,.82,.72)):
            m.part(q,(s*.74,y-l/2,.7)).box(P,s*.735,y,.42,.07,l,.56,.03,4).box('steel',s*.775,y,.9,.012,l-.04,.016,.004).tube('steel',[(s*.775,y+l*.3,.82),(s*.8,y+l*.3,.825),(s*.8,y+l*.12,.825),(s*.775,y+l*.12,.82)],.009,8).box('leather_brown',s*.695,y,.46,.012,l-.1,.44,.004)
            m.part('glass_'+q[5:],(s*.7,y,1.2)).box('glass_car',s*.69,y+.02,.98,.006,l-.14,.44,.001,ry=-s*12)
        m.part('lamp_'+n,(s*.5,-1.95,.76)).lathe('steel',[(0,.24),(.08,.2),(.115,.08),(.12,0),(.105,-.005)],s*.52,-1.98,.76,'y',28).lathe('headlight',[(0,-.03),(.07,-.02),(.105,0)],s*.52,-1.98,.76,'y',28)
    m.part('windscreen',(0,-.4,1.2)).box('glass_car',0,-.37,.99,1.14,.006,.5,.001,rx=-32)
    m.part('window_rear',(0,1.35,1.2)).box('glass_car',0,1.36,1.03,1.05,.006,.42,.001,rx=38)
# ------------------------------------------------------------------ set dressing: things nobody looks at until they're missing
@model
def d_radiator(m):
    for i in range(9): m.box('ivory',-.4+i*.1,-.09,.1,.075,.12,.56,.03)
    m.tube('ivory',[(-.46,-.09,.17),(.46,-.09,.17)],.022).tube('ivory',[(-.46,-.09,.59),(.46,-.09,.59)],.022)
    m.tube('iron',[(.46,-.09,.17),(.54,-.09,.17),(.54,-.09,0)],.012).lathe('brass',[(0,0),(.022,0),(.026,.03),(0,.04)],.54,-.09,.19,seg=10)
    for x in(-.36,.36): m.box('iron',x,-.09,0,.05,.1,.1,.01)
@model
def d_socket(m): m.box('bakelite',0,-.012,0,.085,.024,.085,.008); [m.cyl('ink',x,-.027,z,.006,.004,ax='y',seg=8) for x,z in((-.018,.034),(.018,.034),(0,.06))]
@model
def d_switch(m): m.lathe('wood_dark',[(0,0),(.05,0),(.05,.014),(0,.016)],0,0,0,'y',20); m.at(0,0,0,180); m.at().lathe('brass',[(0,0),(.034,0),(.028,.02),(0,.024)],0,-.038,0,'y',18).cyl('brass',0,-.055,.004,.005,.02,ax='y',seg=8).tube('wool_brown',[(0,-.006,.045),(0,-.006,1.35)],.005,6)
@model
def d_vent(m):
    m.box('iron',0,-.008,0,.26,.016,.17,.004)
    for i in range(6): m.box('ink',0,-.018,.02+i*.024,.21,.006,.01,0)
@model
def d_pipes(m):
    for x,r in((0,.022),(.07,.014)):
        m.tube('enamel_white',[(x,-.05,0),(x,-.05,2.62)],r,10)
        for z in(.5,1.5,2.4): m.lathe('iron',[(0,0),(r+.008,0),(r+.008,.025),(0,.025)],x,-.05,z,seg=12).box('iron',x,-.02,z,.014,.04,.02,.002)
@model
def d_meter(m): m.box('paint_green',0,-.1,0,.3,.2,.36,.02).box('dial',0,-.203,.2,.2,.004,.08,0).box('brass',0,-.2,.18,.22,.006,.12,.003).box('dial',0,-.206,.195,.19,.004,.09,0).tube('iron',[(-.09,-.1,.36),(-.09,-.1,.5),(-.09,-.02,.5)],.014).tube('iron',[(.09,-.1,.36),(.09,-.1,.6),(.09,-.02,.6)],.014)
@model
def d_calendar(m): m.box('paper',0,-.006,0,.22,.01,.3,0).box('enamel_red',0,-.013,.22,.18,.003,.05,0); [m.box('ink',-.075+i%7*.025,-.0125,.17-i//7*.033,.009,.002,.012,0) for i in range(31)]; m.cyl('brass',0,-.02,.29,.004,.02,ax='y',seg=8)
@model
def d_notices(m):
    r=random.Random(4)
    for i,(x,z,w,h) in enumerate(((-.2,.06,.2,.28),(.03,.0,.16,.22),(.05,.25,.22,.15),(.24,.08,.14,.2))):
        m.box('paper' if i%2 else 'paper_dark',x,-.004-i*.002,z,w,.002,h,0,ry=r.uniform(-4,4)).ball('brass',x,-.012,z+h-.02,.006,seg=8)
        for k in range(int(h/.035)-2): m.box('ink',x-w*.05,-.0062-i*.002,z+.03+k*.03,w*r.uniform(.5,.75),.0012,.005,0)
@model
def d_hooks(m):
    m.box('wood_dark',0,-.012,.2,.62,.024,.09,.006)
    for x in(-.22,0,.22): m.tube('brass',[(x,-.02,.26),(x,-.07,.26),(x,-.085,.29)],.006,8).ball('brass',x,-.087,.295,.01,seg=10).tube('brass',[(x,-.02,.225),(x,-.05,.2),(x,-.065,.22)],.005,8)
    m.drape('wool_grey',-.22,-.07,.27,.16,.72,3,.025,3); m.lathe('wool_brown',[(.12,0),(.13,.03),(.09,.1),(0,.115)],.22,-.13,.2,seg=20)
@model
def d_extinguisher(m): m.lathe('enamel_red',[(0,0),(.075,0),(.078,.02),(.075,.4),(.03,.5),(.03,.54),(0,.54)],0,-.1,0,seg=22).lathe('brass',[(0,0),(.034,0),(.034,.04),(0,.05)],0,-.1,.54,seg=14).tube('rubber',[(.02,-.1,.56),(.1,-.13,.5),(.1,-.15,.3)],.009,8).box('iron',0,-.012,.3,.12,.024,.05,.004).box('paper',0,-.177,.18,.09,.003,.13,0)
@model
def d_firebucket(m): m.box('iron',0,-.01,.3,.05,.02,.06,.004).tube('iron',[(0,-.02,.33),(0,-.13,.33),(0,-.13,.3)],.007,8).lathe('enamel_red',[(0,0),(.085,0),(.125,.24),(.118,.24),(.08,.01),(0,.01)],0,-.14,0,seg=22).tube('iron',[(-.122,-.14,.235),(-.08,-.14,.31),(0,-.14,.335),(.08,-.14,.31),(.122,-.14,.235)],.004,6).lathe('dust',[(0,.19),(.11,.19),(0,.215)],0,-.14,0,seg=18)
@model
def d_shelf(m):
    m.box('wood_mid',0,-.11,.0,.9,.22,.026,.005); [m.slab('wood_dark',[(0,0),(-.17,0),(0,-.17)],.022,x,-.0,.0,plane='yz') for x in(-.33,.33)]
    r=random.Random(9); x=-.4
    for i in range(8):
        w=r.uniform(.035,.05); h=r.uniform(.09,.17); k=r.choice(['tin','jar','pot','box'])
        if k=='tin': m.cyl(r.choice(['enamel_red','paint_green','copper_tin','enamel_green']),x+w,-.1,.026,w,h,seg=18).cyl('steel',x+w,-.1,.026+h,w*1.02,.012,seg=18)
        elif k=='jar': m.lathe('glass_clear',[(0,0),(w,0),(w,h*.8),(w*.75,h*.9),(w*.75,h)],x+w,-.1,.026,seg=18).cyl(r.choice(['crumb','tea','dust','bone']),x+w,-.1,.03,w*.92,h*.55,seg=16).cyl('cork',x+w,-.1,.026+h*.97,w*.74,.025,seg=14)
        elif k=='pot': m.lathe('china',[(0,0),(w*.8,0),(w*1.05,h*.6),(w*.9,h),(w*.8,h),(w*.8,.02),(0,.02)],x+w,-.1,.026,seg=20)
        else: m.box(r.choice(['paper_dark','parcel','wood_pale']),x+w,-.1,.026,w*1.9,.12,h,.003,rz=r.uniform(-6,6))
        x+=w*2+.014
@model
def d_sconce(m): m.lathe('brass',[(0,0),(.05,0),(.045,.02),(0,.03)],0,0,.0,'y',18); m.tube('brass',[(0,-.03,0),(0,-.1,-.05),(0,-.15,.0),(0,-.15,.05)],.008,8).lathe('brass',[(0,0),(.035,.01),(.02,.02),(0,.02)],0,-.15,.05,seg=16).lathe('shade',[(.05,.03),(.09,.15),(.088,.15),(.048,.03)],0,-.15,.05,seg=20).cyl('bulb',0,-.15,.07,.016,.07,seg=10)
def _print(m,seed,w,h,fr):
    r=random.Random(seed)
    for a,b,c,d in((0,0,w+.08,.04),(0,h+.04,w+.08,.04)): m.box(fr,a,-.014,b,c,.028,d,.006)
    for x in(-w/2-.02,w/2+.02): m.box(fr,x,-.014,.04,.04,.028,h,.006)
    m.box('paper',0,-.008,.04,w,.006,h,0).box('paper_dark',0,-.0125,.04+h*.14,w*.72,.002,h*.72,0)
    for i in range(7):
        a=r.uniform(-.25,.25)*w; z=.04+h*r.uniform(.25,.6)
        m.box(r.choice(['leaf','wool_navy','terracotta','wool_brown','ink']),a,-.0145,z,w*r.uniform(.05,.22),.0015,h*r.uniform(.03,.2),0,ry=r.uniform(-60,60))
    m.box('glass_clear',0,-.02,.04,w,.002,h,0)
@model
def d_print_a(m): _print(m,1,.3,.4,'wood_dark')
@model
def d_print_b(m): _print(m,5,.46,.32,'gilt')
@model
def d_print_c(m): _print(m,8,.2,.26,'ebony')
@model
def d_plates(m):
    for x,z,r_ in((-.2,.1,.1),(.0,.2,.125),(.21,.08,.1)): m.lathe('china',[(0,0),(r_*.6,0),(r_,.014),(r_,.02),(r_*.6,.008),(0,.008)],x,-.022,z,'y',26).lathe('wool_navy',[(r_*.8,0),(r_*.86,0),(r_*.86,.002),(r_*.8,.002)],x,-.026,z,'y',26)
@model
def d_barometer(m): m.slab('wood_dark',[(-.03,0),(-.09,.12),(-.09,.2),(-.04,.32),(-.035,.62),(0,.68),(.035,.62),(.04,.32),(.09,.2),(.09,.12),(.03,0)],.03,0,-.015,0).lathe('brass',[(0,0),(.075,0),(.075,.012),(0,.012)],0,-.045,.16,'y',26).lathe('dial',[(0,0),(.066,0),(.066,.003),(0,.003)],0,-.05,.16,'y',26).box('ink',0,-.054,.16,.004,.002,.055,0,ry=40).box('dial',0,-.032,.36,.022,.004,.2,0)
@model
def d_thermometer(m): m.box('enamel_white',0,-.004,0,.07,.008,.3,.004).box('enamel_red',0,-.0095,.05,.006,.003,.13,0).ball('enamel_red',0,-.01,.045,.008,seg=10); [m.box('ink',.014,-.009,.05+i*.022,.012 if i%2 else .02,.002,.002,0) for i in range(10)]
@model
def d_curtains(m):
    m.tube('brass',[(-.92,-.09,.0),(.92,-.09,.0)],.012,10); [m.ball('brass',x,-.09,0,.026,seg=12) for x in(-.93,.93)]
    m.drape('wool_brown',-.77,-.09,-.01,.3,2.02,4,.045,2).drape('wool_brown',.77,-.09,-.01,.3,2.02,4,.045,7)
@model
def d_curtains_red(m):
    m.box('wood_dark',0,-.1,-.05,1.95,.18,.12,.01).drape('velvet_ox',-.77,-.1,-.02,.32,2.02,4,.05,2).drape('velvet_ox',.77,-.1,-.02,.32,2.02,4,.05,7)
@model
def d_nets(m): m.tube('brass',[(-.62,-.03,.0),(.62,-.03,.0)],.006,8).drape('lace',0,-.03,0,1.2,.78,12,.012,3)
@model
def d_blind(m):
    m.cyl('wood_pale',-.6,-.05,0,.022,1.2,ax='x',seg=14).box('linen',0,-.032,-.52,1.16,.003,.53,0).box('wood_pale',0,-.034,-.535,1.18,.014,.022,.003).tube('linen',[(0,-.036,-.535),(0,-.036,-.68)],.002,5).ball('ivory',0,-.036,-.69,.012,seg=10)
@model
def d_pots(m):
    r=random.Random(3)
    for i,x in enumerate((-.34,.02,.33)):
        s=r.uniform(.8,1.1); m.lathe('terracotta',[(0,0),(.05*s,0),(.068*s,.11*s),(.075*s,.11*s),(.075*s,.13*s),(.062*s,.13*s),(.055*s,.1*s),(0,.1*s)],x,0,0,seg=18).lathe('terracotta',[(0,0),(.075*s,.004),(.08*s,.018),(0,.012)],x,0,-.004,seg=18)
        for k in range(9):
            a=k*2.4; l=r.uniform(.08,.18); m.tube('leaf',[(x,0,.1*s),(x+math.cos(a)*l*.4,math.sin(a)*l*.3,.1*s+l*.8),(x+math.cos(a)*l*.8,math.sin(a)*l*.5,.1*s+l*(.9 if i else .4))],[.006,.012,.002],5)
@model
def d_bottles(m):
    r=random.Random(6)
    for i,x in enumerate((-.24,-.15,-.03,.09,.17)): s=r.uniform(.7,1.1); m.lathe(r.choice(['glass_green','glass_clear','glass_green']),[(0,0),(.034*s,0),(.036*s,.13*s),(.013,.18*s),(.013,.235*s),(.016,.24*s),(0,.24*s)],x,r.uniform(-.02,.02),0,seg=16)
# on the floor
@model
def d_paperballs(m):
    r=random.Random(2)
    for i in range(3): m.soft('paper',r.uniform(-.14,.14),r.uniform(-.14,.14),0,.06,.055,.05,noise=.012,seed=i+3)
@model
def d_newspapers(m):
    r=random.Random(5)
    for i in range(9): m.box('paper' if i%3 else 'paper_dark',r.uniform(-.012,.012),r.uniform(-.012,.012),i*.022,.32,.24,.022,.006,rz=r.uniform(-4,4))
    m.tube('rope',[(-.17,0,0),(-.172,0,.2),(0,0,.205),(.172,0,.2),(.17,0,0)],.003,5)
@model
def d_boxes(m):
    m.box('parcel',0,0,0,.42,.34,.3,.008).box('paper_dark',0,-.0,.301,.43,.05,.002,0).box('parcel',.04,.02,.303,.32,.26,.2,.008,rz=14).box('paper',-.05,-.112,.37,.1,.002,.06,0,rz=14).box('parcel',.4,.05,0,.28,.26,.22,.008,rz=-9)
@model
def d_broom(m): m.at(0,-.07,0,-7).tube('wood_pale',[(0,0,.12),(0,0,1.36)],.012,10).box('wood_dark',0,0,.09,.28,.05,.045,.012).box('biscuit',0,0,0,.27,.045,.1,.012,taper=.92); m.at()
@model
def d_doormat(m): m.box('rope',0,0,0,.72,.44,.018,.008).box('wool_brown',0,0,.0175,.6,.32,.002,0)
@model
def d_cable(m): m.tube('wool_brown',[(-.9,0,.006),(-.6,-.06,.006),(-.3,.02,.006),(0,-.05,.006),(.35,.01,.006),(.62,-.03,.006),(.9,0,.006)],.005,6)
@model
def d_logbasket(m):
    m.lathe('biscuit',[(0,0),(.19,0),(.24,.26),(.225,.26),(.18,.012),(0,.012)],seg=22); [m.lathe('rope',[(.2+i*.012,.04+i*.055),(.208+i*.012,.052+i*.055),(.2+i*.012,.064+i*.055)],seg=22) for i in range(4)]
    r=random.Random(7)
    for i in range(7): m.cyl('bark',-.17,r.uniform(-.11,.11),.1+i*.034,r.uniform(.026,.042),.34,ax='x',seg=9)
@model
def d_footstool(m): m.soft('velvet_green',0,0,.18,.42,.32,.13,puff=.2); [m.lathe('wood_dark',[(0,0),(.012,0),(.022,.1),(.018,.2),(0,.2)],x,y,0,seg=10) for x in(-.15,.15) for y in(-.11,.11)]
@model
def d_magrack(m):
    for y in(-.1,.1): m.box('wood_dark',0,y,.06,.42,.014,.27,.004,rx=-8 if y<0 else 8)
    m.box('wood_dark',0,0,.05,.42,.16,.014,.004); [m.box('wood_dark',x,0,0,.02,.24,.07,.004) for x in(-.2,.2)]
    for i,c in enumerate(('paper','wool_navy','paper_dark','enamel_red','paper')): m.box(c,.01*i-.02,-.06+i*.028,.07,.3,.008,.3+.02*(i%2),0,rx=-6+i*3)
@model
def d_mopbucket(m): m.lathe('steel',[(0,0),(.12,0),(.155,.27),(.148,.27),(.115,.01),(0,.01)],seg=22).tube('steel',[(-.152,0,.26),(-.1,0,.36),(0,0,.395),(.1,0,.36),(.152,0,.26)],.004,6); m.at(.05,.0,.05,-9,6).tube('wood_pale',[(0,0,.1),(0,0,1.2)],.011,9).soft('linen',0,0,-.02,.16,.13,.16,noise=.03,seed=4); m.at()
@model
def d_coal(m):
    m.lathe('iron',[(0,0),(.12,0),(.15,.12),(.16,.3),(.152,.3),(.14,.12),(.11,.01),(0,.01)],seg=20).tube('iron',[(-.155,0,.28),(0,0,.42),(.155,0,.28)],.007,8); r=random.Random(1)
    for i in range(10): m.soft('char',r.uniform(-.09,.09),r.uniform(-.09,.09),.2+r.uniform(0,.06),.075,.065,.055,noise=.014,seed=i)
@model
def d_rug_small(m): m.box('rug',0,0,0,1.25,.72,.012,.005); [m.box('linen',s*.64,0,.002,.05,.7,.005,0) for s in(-1,1)]
@model
def d_mousetrap(m): m.box('wood_pale',0,0,0,.05,.1,.008,.002).tube('steel',[(-.018,.03,.012),(-.018,-.005,.012),(.018,-.005,.012),(.018,.03,.012)],.0015,5).box('biscuit',0,-.025,.008,.012,.012,.008,.002)
@model
def d_suitcase(m): m.box('leather_brown',0,0,0,.56,.18,.38,.02).tube('leather_brown',[(-.07,-.0,.38),(-.06,0,.42),(.06,0,.42),(.07,0,.38)],.009,8); [m.box('brass',x,-.092,.3,.035,.006,.03,.002) for x in(-.18,.18)]; [m.box('leather_black',x,0,-.001,.03,.186,.384,.004) for x in(-.2,.2)]; m.box('paper',.05,-.0925,.1,.1,.003,.07,0,ry=8).box('enamel_red',-.08,-.0925,.16,.07,.003,.05,0,ry=-12)
@model
def d_pail_sand(m): m.lathe('brass',[(0,0),(.1,0),(.13,.05),(.13,.36),(.12,.36),(.12,.05),(0,.03)],seg=22).lathe('dust',[(0,.32),(.12,.32),(0,.335)],seg=18); [m.tube('paper',[(x,y,.33),(x*1.2,y,.37)],.004,6) for x,y in((.03,.02),(-.04,.03),(.0,-.05))]
@model
def d_boxfiles(m):
    for i in range(6): m.box(['paint_green','wool_grey','paper_dark','wool_navy','paint_green','parcel'][i],-.25+i*.09,0,0,.082,.27,.35,.004,rz=[0,0,1,0,-1,4][i]).box('paper',-.25+i*.09,-.1365,.2,.05,.002,.09,0).cyl('brass',-.25+i*.09,-.138,.08,.012,.003,ax='y',seg=12)
@model
def d_spittoon(m): m.lathe('brass',[(0,0),(.1,0),(.12,.05),(.06,.11),(.05,.13),(.13,.17),(.125,.175),(.045,.135),(0,.12)],seg=26)
# on tables and desks
@model
def d_pencils(m):
    m.lathe('china',[(0,0),(.034,0),(.036,.1),(.031,.1),(.03,.006),(0,.006)],seg=20); r=random.Random(8)
    for i in range(6): a=i*1.1; m.tube(r.choice(['enamel_red','wood_pale','paint_green','ebony']),[(math.cos(a)*.012,math.sin(a)*.012,.01),(math.cos(a)*.034,math.sin(a)*.034,.17+r.uniform(-.02,.02))],.0036,6)
@model
def d_ashtray(m): m.lathe('glass_green',[(0,0),(.055,0),(.062,.028),(.052,.028),(.044,.01),(0,.01)],seg=26).lathe('dust',[(0,.011),(.035,.011),(0,.017)],seg=14); [m.tube('paper',[(math.cos(a)*.02,math.sin(a)*.02,.017),(math.cos(a)*.052,math.sin(a)*.052,.031)],.0038,7) for a in(.4,2.1,2.6)]
@model
def d_inkwell(m): m.box('wood_dark',0,0,0,.2,.11,.018,.006).box('glass_clear',-.05,.015,.018,.045,.045,.04,.008).lathe('brass',[(0,0),(.018,0),(.016,.012),(0,.018)],-.05,.015,.058,seg=14).tube('ebony',[(-.02,-.035,.022),(.09,-.028,.024)],.004,7)
@model
def d_papers(m):
    r=random.Random(12)
    for i in range(6): m.box('paper' if i%3 else 'paper_dark',r.uniform(-.02,.02),r.uniform(-.02,.02),i*.0016,.21,.29,.0014,0,rz=r.uniform(-14,14))
@model
def d_letters(m):
    m.box('wood_dark',0,0,0,.2,.1,.014,.004); [m.box('wood_dark',0,y,.012,.2,.008,h,.003) for y,h in((-.04,.07),(.0,.1),(.042,.14))]; [m.box(c,x,y,.016,.15,.003,h,0,rx=4) for c,x,y,h in(('paper',.01,-.02,.11),('paper_dark',-.01,.012,.13),('paper',.015,.024,.12),('parcel',0,.03,.15))]
@model
def d_matches(m): m.box('paper_dark',0,0,0,.055,.036,.016,.001).box('enamel_red',0,0,.0162,.045,.028,.0006,0).tube('wood_pale',[(.05,-.01,.002),(.09,.006,.002)],.0012,5)
@model
def d_stamps(m): m.box('wood_dark',0,0,.0,.11,.06,.012,.003).box('ink_violet',0,0,.012,.095,.045,.003,0); [m.lathe('wood_mid',[(0,0),(.016,0),(.018,.012),(.008,.03),(.015,.055),(0,.066)],x,.07,0,seg=14) for x in(-.03,.02)]
@model
def d_books(m):
    for i,(c,w,h) in enumerate((('leather_ox',.15,.03),('wool_navy',.17,.022),('paint_green',.14,.026))): z=[0,.031,.054][i]; m.box(c,0,0,z,w+.05,w,h,.003,rz=[0,9,-14][i]).box('paper',.004,0,z+.003,w+.046,w*.96,h-.006,0,rz=[0,9,-14][i])
@model
def d_tin(m): m.cyl('enamel_green',0,0,0,.04,.09,seg=24).cyl('steel',0,0,.09,.041,.014,seg=24).box('paper',0,-.0405,.025,.045,.002,.04,0)
@model
def d_jam(m): m.lathe('glass_clear',[(0,0),(.034,0),(.036,.07),(.03,.085),(.03,.1)],seg=20).cyl('velvet_ox',0,0,.003,.032,.05,seg=18).cyl('linen',0,0,.098,.036,.006,seg=18)
@model
def d_salt(m): [m.lathe('china',[(0,0),(.02,0),(.022,.04),(.012,.06),(.014,.07),(0,.076)],x,0,0,seg=16) for x in(-.03,.03)]
@model
def d_doily(m): m.lathe('lace',[(0,.001),(.13,.001),(.13,.002),(0,.002)],seg=30)
@model
def d_candle(m): m.lathe('brass',[(0,0),(.055,0),(.06,.012),(.014,.02),(.012,.05),(.018,.06),(0,.06)],seg=20).cyl('wax',0,0,.055,.011,.075,seg=14).tube('char',[(0,0,.13),(.003,0,.14)],.001,4).tube('brass',[(.055,0,.012),(.085,0,.03),(.06,0,.045)],.004,6)
@model
def d_string(m): m.ball('rope',0,0,.032,.036,.036,.032,seg=16); [m.tube('rope',[(math.cos(a+k)*.036*math.cos(k*.5),math.sin(a+k)*.036*math.cos(k*.5),.032+.031*math.sin(k*.5)) for k in[j*.5-3 for j in range(13)]],.0016,4) for a in(0,1.6,3.1)]; m.tube('rope',[(.034,0,.01),(.07,.02,.002),(.12,-.01,.002)],.0016,5)
@model
def d_spools(m): [m.lathe('wood_pale',[(0,0),(.016,0),(.016,.004),(.007,.008),(.007,.03),(.016,.034),(.016,.038),(0,.038)],x,y,0,seg=14).cyl(c,x,y,.007,.0125,.024,seg=14) for x,y,c in((-.03,0,'yarn_red'),(.015,.02,'wool_navy'),(.02,-.03,'linen'))]
@model
def d_cruet(m): m.lathe('glass_green',[(0,0),(.028,0),(.03,.11),(.012,.15),(.012,.18)],-.03,0,0,seg=16).cyl('cork',-.03,0,.176,.011,.02,seg=10).lathe('glass_clear',[(0,0),(.024,0),(.026,.08),(.01,.11),(.01,.13)],.04,.01,0,seg=16).cyl('tea',.04,.01,.003,.022,.05,seg=14)
@model
def d_tools(m): m.tube('steel',[(-.1,.02,.006),(.02,.03,.006)],.005,7).tube('enamel_red',[(.02,.03,.009),(.1,.036,.009)],.011,9).box('steel',-.03,-.05,.001,.17,.022,.006,.002,rz=12).cyl('steel',.09,-.05,0,.016,.012,seg=6).cyl('steel',.06,-.075,0,.012,.01,seg=6)
@model
def shadow_board(m):
    """Tools on a wall board, each over its own painted outline. One's gone: a spanner."""
    m.box('wood_pale',0,-.012,-.36,.8,.022,.72,.004)
    def spanner(mat,x,z,k,y,t): m.box(mat,x,y,z-.15*k,.034*k,t,.3*k,.004); [m.box(mat,x+s*.022*k,y,z+e*.17*k-.03*k,.026*k,t,.06*k,.004) for e in(-1,1) for s in(-1,1)]; [m.box(mat,x,y,z+e*.14*k-.016*k,.06*k,t,.03*k,.004) for e in(-1,1)]
    def hammer(mat,x,z,k,y,t): m.box(mat if mat!='steel' else 'wood_mid',x,y,z-.15*k,.026*k,t,.27*k,.005).box(mat,x,y,z+.11*k,.13*k,t,.045*k,.005)
    def driver(mat,x,z,k,y,t): m.box(mat if mat!='steel' else 'enamel_red',x,y,z+.01,.032*k,t,.11*k,.008).box(mat,x,y,z-.13*k,.011*k,t,.15*k,.002)
    for f,x,z,k in((hammer,-.28,.14,1),(spanner,-.1,.14,.8),(driver,.05,.16,1),(driver,.14,.16,.9),(hammer,-.27,-.18,.8),(driver,-.1,-.16,1.1)):
        f('enamel_white',x,z,k*1.09,-.0245,.003); f('steel',x,z,k,-.034,.014)
    spanner('enamel_white',.24,-.08,1.3,-.0245,.003)
    m.cyl('steel',.24,-.026,.13,.004,.03,ax='y',seg=8)
@model
def d_oilcan(m): m.lathe('copper_tin',[(0,0),(.05,0),(.052,.05),(.014,.1),(0,.1)],seg=20).tube('copper_tin',[(0,0,.095),(.02,0,.14),(.1,0,.2)],[.008,.006,.002],8)
@model
def d_brushes(m): m.lathe('steel',[(0,0),(.036,0),(.036,.1),(.032,.1),(.032,.006),(0,.006)],seg=18); [m.tube('wood_pale',[(0,0,.02),(math.cos(a)*.03,math.sin(a)*.03,.19)],.004,6).lathe('biscuit',[(0,0),(.007,0),(.009,.02),(0,.036)],math.cos(a)*.03,math.sin(a)*.03,.185,seg=8) for a in(.2,1.7,3,4.6)]
@model
def d_apples(m): m.lathe('china',[(0,0),(.06,0),(.115,.055),(.108,.055),(.055,.008),(0,.008)],seg=26); [m.ball(c,x,y,.05,.034,seg=14) for c,x,y in(('enamel_red',-.04,.02),('leaf',.035,.03),('enamel_red',.01,-.045))]
# overhead
@model
def d_rose(m): m.lathe('plaster_cream',[(0,0),(.34,0),(.32,-.02),(.24,-.025),(.22,-.045),(.12,-.05),(.09,-.07),(0,-.075)],seg=36); m.at(); [m.ball('plaster_cream',math.cos(i*math.pi/6)*.27,math.sin(i*math.pi/6)*.27,-.022,.028,.028,.014,seg=10) for i in range(12)]
@model
def d_beam(m): m.box('wood_dark',0,0,-.16,.16,1,.16,.012)
# out of doors
@model
def d_drain(m):
    m.box('iron',0,0,-.01,.5,.34,.02,.004); [m.box('ink',-.2+i*.05,0,.0102,.024,.27,.002,0) for i in range(9)]
@model
def d_manhole(m): m.lathe('iron',[(0,.0),(.34,0),(.34,.012),(.31,.014),(.3,.009),(0,.009)],seg=36); [m.box('iron_rust',-.2+i%5*.1,-.2+i//5*.1,.008,.05,.05,.005,.001) for i in range(25) if abs(i%5-2)+abs(i//5-2)<4]
@model
def d_bollard(m): m.lathe('iron',[(0,0),(.13,0),(.13,.06),(.085,.12),(.075,.72),(.1,.76),(.1,.8),(.07,.86),(0,.9)],seg=18)
@model
def d_postbox(m): m.lathe('iron',[(0,0),(.25,0),(.25,.1),(.22,.12),(0,.12)],seg=28).lathe('enamel_red',[(.215,.12),(.215,1.36),(.25,1.38),(.25,1.43),(.2,1.5),(0,1.56)],seg=28).box('ink',0,-.212,1.2,.2,.02,.035,.004).box('enamel_white',0,-.214,.88,.13,.01,.17,.004).box('enamel_red',0,-.21,.3,.27,.03,.52,.01)
@model
def d_hydrant(m): m.box('iron',0,0,0,.24,.18,.03,.006).box('dial',0,-.02,.4,.17,.02,.17,.004).box('iron',0,0,0,.05,.03,.42,.004)
@model
def d_drainpipe(m):
    m.tube('iron',[(0,-.07,9),(0,-.07,.25),(0,-.12,.1),(0,-.2,.06)],.045,10); [m.lathe('iron',[(0,0),(.058,0),(.058,.06),(0,.06)],0,-.07,z,seg=12) for z in(.6,2.4,4.2,6,7.8)]
@model
def d_posters(m):
    r=random.Random(21); C=['paper','paper_dark','enamel_red','wool_navy','paint_green']
    for i in range(6):
        x=-.75+i%3*.72+r.uniform(-.05,.05); z=.0+i//3*.98; w=r.uniform(.5,.64); h=r.uniform(.72,.92); c=C[i%5]; m.box(c,x,-.004-.002*(i%2),z,w,.003,h,0,ry=r.uniform(-2,2))
        k='ink' if c in('paper','paper_dark') else 'paper'; m.box(k,x,-.0085,z+h*.74,w*.8,.0015,h*.13,0).box(k,x,-.0085,z+h*.62,w*.55,.0015,h*.05,0).lathe(k,[(0,0),(w*.23,0),(w*.23,.0015),(0,.0015)],x,-.0085,z+h*.36,'y',20); [m.box(k,x,-.0085,z+h*(.07+.035*j),w*r.uniform(.4,.75),.0015,h*.014,0) for j in range(3)]
@model
def d_milk(m): [m.lathe('glass_clear',[(0,0),(.04,0),(.042,.14),(.022,.19),(.026,.23)],x,y,0,seg=16).cyl(c,x,y,.004,.037,h,seg=14) for x,y,c,h in((-.06,0,'enamel_white',.15),(.05,.03,'enamel_white',.15),(.02,-.08,'enamel_white',.004))]
@model
def d_sacks(m): [m.soft('parcel',x,y,z,w,.4,h,noise=.03,seed=i+1,rz=a).soft('parcel',x,y,z+h*.95,.12,.1,.12,noise=.02,seed=i) for i,(x,y,z,w,h,a) in enumerate(((0,0,0,.5,.55,10),(.48,.06,0,.44,.46,-20),(.2,.34,0,.46,.5,40)))]
@model
def d_leaves(m):
    r=random.Random(31)
    for i in range(26): m.box(r.choice(['leaf','bark','biscuit','wool_brown']),r.gauss(0,.4),r.gauss(0,.22),.001+i*.0004,.05,.035,.0008,0,rz=r.uniform(0,180))
@model
def d_wetpaper(m): m.box('paper',0,0,.001,.38,.28,.002,0,rz=20).box('paper_dark',.12,.1,.002,.3,.2,.002,0,rz=-35); [m.box('ink',-.02+k*.0,-.08+k*.03,.0036,.24,.006,.0006,0,rz=20) for k in range(6)]
@model
def d_pigeon(m): m.ball('wool_grey',0,0,.11,.05,.095,.055,seg=16).ball('wool_navy',0,-.075,.18,.028,.03,.03,seg=12).lathe('ink',[(0,0),(.007,0),(0,.022)],0,-.1,.178,'y',seg=6).box('wool_grey',0,.12,.095,.045,.1,.012,.004,rx=-14); [m.tube('terracotta',[(x,0,.07),(x,-.005,.003)],.004,5).box('terracotta',x,-.015,0,.018,.03,.004,0) for x in(-.02,.02)]; [m.ball('ink',x,-.09,.187,.004,seg=6) for x in(-.024,.024)]
@model
def d_gull(m): m.ball('enamel_white',0,0,.17,.065,.14,.07,seg=16).ball('enamel_white',0,-.12,.28,.038,.045,.04,seg=12).lathe('crumb',[(0,0),(.011,0),(.004,.035),(0,.04)],0,-.2,.272,'y',seg=8).box('wool_grey',0,.05,.18,.13,.22,.05,.02,rx=-8).box('ink',0,.19,.17,.05,.09,.012,.003,rx=-10); [m.tube('biscuit_pink',[(x,0,.12),(x,-.005,.003)],.006,5) for x in(-.028,.028)]; [m.ball('ink',x,-.145,.29,.005,seg=6) for x in(-.032,.032)]
@model
def d_planter(m):
    m.box('stone_wet',0,0,0,.9,.36,.36,.02).box('dust',0,0,.34,.8,.28,.03,0); r=random.Random(17)
    for i in range(16): m.soft('leaf',r.uniform(-.36,.36),r.uniform(-.11,.11),.34,.15,.14,r.uniform(.12,.24),noise=.05,seed=i)
@model
def d_windowbox(m):
    m.box('paint_green',0,-.12,0,1.1,.18,.16,.01); r=random.Random(19)
    for i in range(12): m.soft(r.choice(['leaf','leaf','blossom']),r.uniform(-.48,.48),-.12+r.uniform(-.05,.05),.13,.11,.1,r.uniform(.07,.15),noise=.04,seed=i)
@model
def d_awning(m):
    for i in range(9): m.slab(['velvet_ox','linen'][i%2],[(0,0),(-1.1,-.5),(-1.1,-.68),(-1.09,-.68),(-1.09,-.49),(0,.02)],.3,-1.2+i*.3,0,0,plane='yz',b=0)
@model
def d_wires(m):
    for y,z,s in((0,0,.55),(.1,.12,.7),(-.1,.05,.45)): m.tube('rubber',[(-7+i*1.4,y,z-s*(1-((i-5)/5.)**2)) for i in range(11)],.011,5)
@model
def d_bicycle(m):
    for x in(-.52,.52): m.lathe('rubber',[(.31,-.014),(.335,-.014),(.335,.014),(.31,.014),(.31,-.014)],x,0,.335,'y',30).lathe('steel',[(0,-.03),(.02,-.03),(.02,.03),(0,.03)],x,0,.335,'y',10); [m.tube('steel',[(x,0,.335),(x+.31*math.cos(a),0,.335+.31*math.sin(a))],.0016,4) for x in(-.52,.52) for a in[i*math.pi/6 for i in range(12)]]
    F=[((-.52,0,.335),(-.14,0,.8)),((-.52,0,.335),(-.02,0,.31)),((-.02,0,.31),(-.16,0,.86)),((-.02,0,.31),(.36,0,.74)),((-.14,0,.8),(.34,0,.8)),((.34,0,.88),(.4,0,.62)),((.4,0,.62),(.52,0,.335))]
    [m.tube('paint_green',[a,b],.014,8) for a,b in F]; m.soft('leather_brown',-.17,0,.86,.24,.14,.06,puff=.3).tube('steel',[(.3,-.24,.95),(.36,-.2,.97),(.34,0,.9),(.36,.2,.97),(.3,.24,.95)],.011,8).lathe('steel',[(.075,-.004),(.09,-.004),(.09,.004),(.075,.004)],-.02,-.05,.31,'y',18)
@model
def d_ladder(m): m.at(0,-.4,0,-11); [m.box('wood_pale',x,0,0,.05,.03,2.9,.004) for x in(-.2,.2)]; [m.cyl('wood_pale',-.2,0,.25+i*.28,.014,.4,ax='x',seg=9) for i in range(10)]; m.at()
@model
def d_boards(m): [m.box(['wood_pale','wood_mid','wood_dark'][i%3],-.3+i*.13,-.12+i*.012,0,.12,.022,1.5+.23*(i*7%4),.003,rx=-6-i,ry=i-2) for i in range(5)]
@model
def d_cart(m):
    m.box('wood_mid',0,0,.55,1.5,.8,.05,.008); [m.box('wood_mid',0,y,.6,1.5,.03,.24,.006) for y in(-.39,.39)]; m.box('wood_mid',-.74,0,.6,.03,.8,.24,.006)
    for y in(-.46,.46): m.lathe('iron',[(.32,-.02),(.36,-.02),(.36,.02),(.32,.02),(.32,-.02)],.1,y,.36,'y',28).cyl('wood_dark',.1,y-.03,.36,.05,.06,ax='y',seg=12); [m.tube('wood_dark',[(.1,y,.36),(.1+.33*math.cos(a),y,.36+.33*math.sin(a))],.014,6) for a in[i*math.pi/4 for i in range(8)]]
    [m.tube('wood_dark',[(.7,y,.58),(1.5,y,.72)],.02,8) for y in(-.3,.3)]; [m.box('wood_dark',.62,y,0,.05,.05,.56,.005) for y in(-.3,.3)]
@model
def d_bench(m): [m.box('wood_mid',0,-.1-i*.13,.42,1.6,.1,.03,.006) for i in range(3)]; [m.box('wood_mid',0,0,.58+i*.15,1.6,.03,.1,.006,rx=8) for i in range(2)]; [m.tube('iron',[(x,-.38,0),(x,-.36,.42),(x,-.04,.42),(x,.03,.86)],.02,8).tube('iron',[(x,0,0),(x,-.05,.42)],.02,8) for x in(-.68,.68)]
@model
def d_pots_sea(m):
    for x,z,rz in((0,0,0),(.62,0,14),(.28,.36,-8)): m.at(x,0,z,rz=rz).box('wood_pale',0,0,0,.52,.4,.03,.004); [m.tube('biscuit',[(-.24+i*.16,-.19,.02),(-.24+i*.16,-.15,.26),(-.24+i*.16,0,.34),(-.24+i*.16,.15,.26),(-.24+i*.16,.19,.02)],.009,6) for i in range(4)]; [m.tube('rope',[(-.25,y,q),(.25,y,q)],.004,5) for y,q in((-.18,.1),(-.17,.2),(-.08,.31),(.08,.31),(.17,.2),(.18,.1))]
    m.at()
@model
def d_nets_sea(m): m.soft('rope',0,0,0,1.3,.8,.3,noise=.13,seed=3); [m.ball('cork',-.5+i*.2,-.3+.12*math.sin(i*2),.2+.05*math.cos(i),.045,seg=10) for i in range(6)]
@model
def d_lifebelt(m): m.lathe('enamel_white',[(.22+.075*math.cos(a),.075*math.sin(a)) for a in[i*math.pi/6 for i in range(13)]],0,-.09,.0,'y',32); [m.lathe('enamel_red',[(.079*math.cos(b),-.045+.0*b) for b in(0,1)]+[(0,.045)],0,0,-50,'y',4) for _ in()]; [m.box('enamel_red',math.cos(a)*.22,-.09,math.sin(a)*.22-.085,.1,.17,.17,.05,ry=-math.degrees(a)) for a in(.785,2.356,3.927,5.498)]
@model
def d_buoy(m): m.ball('enamel_red',0,0,.22,.22,seg=20).lathe('iron',[(0,0),(.04,0),(.04,.08),(0,.08)],0,0,.43,seg=12).tube('rope',[(0,0,.5),(.2,.1,.1),(.5,.2,.01),(.7,0,.01)],.014,7)
@model
def d_deckchairs(m): [m.box('wood_pale',x,-.1-.05*i,0,.03,.03,1.1,.004,rx=-10) for i in range(3) for x in(-.27,.27)]; [m.box(['velvet_ox','wool_navy','paint_green'][i],0,-.1-.05*i,.12,.5,.02,.82,.004,rx=-10) for i in range(3)]
@model
def d_hedgebits(m): r=random.Random(23); [m.soft('leaf',-1.4+i*.2,r.uniform(-.08,.08),0,.34,.42,r.uniform(.42,.56),noise=.07,seed=i) for i in range(15)]
@model
def d_birdbath(m): m.lathe('stone_wet',[(0,0),(.17,0),(.16,.05),(.07,.12),(.06,.62),(.12,.68),(.28,.74),(.29,.79),(.26,.79),(.2,.74),(0,.73)],seg=26).lathe('puddle',[(0,.765),(.24,.765),(0,.766)],seg=24)
@model
def d_gaslamp(m): m.box('iron',0,-.02,.1,.05,.04,.3,.004).tube('iron',[(0,-.03,.34),(0,-.35,.42),(0,-.42,.38)],.014,8).lathe('shade_glow',[(0,0),(.055,.02),(.085,.2),(0,.2)],0,-.42,.12,seg=14).lathe('iron',[(.1,.2),(.08,.24),(.02,.34),(0,.36)],0,-.42,.12,seg=14)
@model
def d_steps(m): m.box('stone_wet',0,-.16,0,1.3,.32,.12,.012).box('iron',.52,-.2,.12,.16,.03,.1,.004)

@model
def d_shopfront(m):
    """What's in a shop window at night: bars, shelves, and the shapes of things for sale."""
    r=random.Random(41); W=3.5
    for x in(-W/2,-W/6,W/6,W/2): m.box('wood_dark',x,-.09,0,.07,.05,1.9,.006)
    m.box('wood_dark',0,-.09,1.42,W,.045,.05,.004)
    for z in(.0,.52,.98):
        m.box('wood_dark',0,-.075,z,W-.05,.03,.03,.003); x=-W/2+.12
        while x<W/2-.16:
            w=r.uniform(.05,.13); h=r.uniform(.12,.4); q=r.random()
            if q<.45: m.lathe('ink',[(0,0),(w*.5,0),(w*.55,h*.55),(w*.2,h*.75),(w*.2,h),(0,h)],x,-.078,z+.03,seg=10)
            elif q<.8: m.box(r.choice(['ink','wood_dark','leather_black']),x,-.078,z+.03,w,.03,h*.7,.004)
            x+=w+r.uniform(.03,.16)
    m.box('paper',.9,-.1,.72,.3,.004,.22,0,ry=4).box('ink',.9,-.103,.82,.22,.002,.045,0,ry=4)

# ------------------------------------------------------------------ set dressing: bigger pieces
@model
def d_filing(m):
    for x,n in((-.24,4),(.24,4)):
        m.box('paint_green',x,-.3,0,.46,.6,1.3,.012)
        for i in range(n): m.box('paint_green',x,-.606,.04+i*.31,.41,.014,.29,.006).box('brass',x,-.62,.2+i*.31,.09,.012,.045,.003).box('paper',x,-.628,.21+i*.31,.07,.002,.028,0).tube('brass',[(x-.05,-.612,.12+i*.31),(x-.05,-.64,.11+i*.31),(x+.05,-.64,.11+i*.31),(x+.05,-.612,.12+i*.31)],.005,6)
    m.box('parcel',-.22,-.3,1.3,.36,.3,.22,.006,rz=8).box('paper',.2,-.28,1.3,.24,.32,.04,.002,rz=-9)
@model
def d_dresser(m):
    m.box('wood_mid',0,-.22,.0,1.2,.44,.86,.012).box('wood_dark',0,-.23,.86,1.26,.48,.035,.008).box('wood_mid',0,-.03,.89,1.2,.03,1.05,.004)
    for x in(-.59,.59): m.box('wood_mid',x,-.12,.89,.025,.22,1.05,.004)
    m.box('wood_dark',0,-.14,1.94,1.3,.3,.06,.015)
    for i in range(3): m.box('wood_dark',-.39+i*.39,-.445,.62,.36,.014,.19,.005).ball('brass',-.39+i*.39,-.462,.715,.014,seg=10).box('wood_dark',-.39+i*.39,-.445,.07,.36,.014,.5,.005).ball('brass',-.26+i*.39,-.462,.36,.012,seg=10)
    for z in(1.22,1.58):
        m.box('wood_dark',0,-.12,z,1.16,.2,.02,.003)
        for i in range(5): m.lathe('china',[(0,0),(.06,0),(.1,.012),(.1,.018),(0,.008)],-.44+i*.22,-.06,z+.12,'y',20)
        for i in range(4): m.lathe('china',[(0,0),(.022,0),(.036,.05),(.032,.05),(0,.01)],-.33+i*.22,-.17,z+.02,seg=14)
    m.lathe('china',[(0,0),(.07,0),(.1,.09),(.06,.17),(.07,.2),(0,.2)],.35,-.26,.895,seg=20).lathe('copper_tin',[(0,0),(.09,0),(.09,.1),(0,.1)],-.36,-.25,.895,seg=20)
@model
def d_sideboard(m):
    m.box('wood_dark',0,-.23,.12,1.4,.44,.72,.014).box('wood_dark',0,-.24,.84,1.48,.5,.035,.01); [m.lathe('wood_dark',[(0,0),(.018,0),(.03,.06),(.022,.12),(0,.12)],x,y,0,seg=12) for x in(-.62,.62) for y in(-.06,-.4)]
    for x in(-.46,0,.46): m.box('wood_mid',x,-.455,.18,.41,.012,.6,.006).ball('brass',x+.15,-.47,.5,.014,seg=10)
    m.box('linen',0,-.24,.876,.5,.52,.003,0).lathe('brass',[(0,0),(.05,0),(.02,.03),(.015,.2),(.03,.22),(0,.22)],-.5,-.22,.876,seg=16).cyl('wax',-.5,-.22,1.09,.012,.16,seg=12).lathe('brass',[(0,0),(.05,0),(.02,.03),(.015,.2),(.03,.22),(0,.22)],.5,-.22,.876,seg=16).cyl('wax',.5,-.22,1.09,.012,.1,seg=12)
    m.lathe('china',[(0,0),(.05,0),(.09,.1),(.035,.22),(.05,.26),(.04,.26),(0,.2)],0,-.22,.88,seg=22); r=random.Random(3)
    for i in range(8): a=i*.8; m.tube('leaf',[(0,-.22,1.1),(math.cos(a)*.07,-.22+math.sin(a)*.05,1.28),(math.cos(a)*.15,-.22+math.sin(a)*.09,1.34+r.uniform(-.03,.07))],.003,5).ball(r.choice(['blossom','biscuit_pink','linen']),math.cos(a)*.15,-.22+math.sin(a)*.09,1.36+r.uniform(-.02,.05),.028,seg=8)
@model
def d_sidechair(m):
    m.soft('leather_brown',0,-.24,.42,.44,.42,.07,puff=.25); [m.lathe('wood_dark',[(0,0),(.014,0),(.02,.42),(0,.42)],x,y,0,seg=10) for x in(-.19,.19) for y in(-.06,-.42)]; [m.box('wood_dark',x,-.03,.42,.035,.03,.52,.008) for x in(-.19,.19)]; m.box('wood_dark',0,-.03,.8,.42,.028,.14,.01); [m.box('wood_dark',x,-.03,.48,.02,.016,.33,.003) for x in(-.09,0,.09)]
@model
def d_cabinet(m):
    m.box('wood_dark',0,-.2,0,.95,.4,1.9,.012).box('wood_dark',0,-.21,1.9,1.03,.46,.06,.014); [m.box('ink',x,-.402,.75,.38,.004,1.05,0) for x in(-.225,.225)]; r=random.Random(12)
    for z in(.78,1.12,1.46):
        x=-.4
        while x<.38:
            w=r.uniform(.022,.05); h=r.uniform(.19,.27)
            if abs(x)>.045: m.box(r.choice(['leather_ox','leather_brown','wool_navy','paint_green','paper_dark']),x,-.404,z,w,.006,h,.001)
            x+=w+.004
    for x in(-.225,.225): [m.box('wood_dark',x+k,-.41,.72,.035,.03,1.12,.004) for k in(-.2,.2)]; m.box('wood_mid',x,-.405,.08,.4,.02,.56,.006).ball('brass',x*.25,-.425,.4,.013,seg=10)
@model
def d_trolley(m): [m.box('steel',0,-.22,z,.8,.42,.02,.006) for z in(.28,.82)]; [m.tube('steel',[(x,y,.06),(x,y,.86)],.012,8).ball('rubber',x,y,.035,.035,seg=10) for x in(-.38,.38) for y in(-.04,-.4)]; m.lathe('enamel_white',[(0,0),(.1,0),(.15,.05),(.14,.05),(.09,.01),(0,.01)],-.2,-.22,.84,seg=22).box('linen',.18,-.22,.84,.3,.24,.05,.02).lathe('glass_green',[(0,0),(.04,0),(.04,.14),(.015,.17),(.015,.2)],.05,-.3,.84,seg=14).box('linen',0,-.22,.3,.6,.32,.12,.04)
@model
def d_shelving(m):
    [m.box('iron',x,y,0,.03,.03,1.95,.003) for x in(-.55,.55) for y in(-.03,-.4)]; r=random.Random(16)
    for z in(.12,.6,1.08,1.56):
        m.box('wood_pale',0,-.215,z,1.14,.42,.025,.004); x=-.48
        while x<.42:
            w=r.uniform(.12,.26); h=r.uniform(.12,.34); q=r.random()
            if q<.5: m.box(r.choice(['parcel','paper_dark','wood_pale','paint_green']),x+w/2,-.21,z+.025,w,r.uniform(.22,.36),h,.006,rz=r.uniform(-5,5))
            elif q<.75: m.cyl(r.choice(['enamel_green','iron_rust','copper_tin','steel']),x+w/2,-.2,z+.025,w*.45,h,seg=18)
            else: m.soft('linen',x+w/2,-.21,z+.02,w,.3,h*.6,noise=.02,seed=int(x*50)+60)
            x+=w+r.uniform(.02,.07)
@model
def d_palm(m):
    m.lathe('brass',[(0,0),(.14,0),(.2,.14),(.19,.3),(.2,.32),(.17,.32),(0,.26)],0,-.24,0,seg=24); r=random.Random(20)
    for i in range(15): a=i*2.4; l=r.uniform(.3,.42); m.tube('leaf',[(0,-.24,.28),(math.cos(a)*l*.25,-.24+math.sin(a)*l*.25,.75+r.uniform(0,.4)),(math.cos(a)*l*.75,-.24+math.sin(a)*l*.5,1.05+r.uniform(0,.4)),(math.cos(a)*l*1.1,-.24+math.sin(a)*l*.6,.85+r.uniform(0,.45))],[.006,.01,.024,.003],5)
def _tree(m,seed,leafy):
    r=random.Random(seed)
    def limb(p,d,l,w,n):
        q=[p]
        for i in range(3): d=(d+Vector((r.uniform(-.25,.25),r.uniform(-.25,.25),r.uniform(-.02,.18)))).normalized(); q.append(q[-1]+d*l/3)
        m.tube('bark',[tuple(v) for v in q],[w,w*.85,w*.7,w*.5],7)
        if n: [limb(q[r.choice([2,3,3])],(d+Vector((r.uniform(-1,1),r.uniform(-1,1),r.uniform(0,.5)))).normalized(),l*r.uniform(.55,.75),w*.5,n-1) for _ in range(3)]
        elif leafy: m.soft('leaf',q[-1].x,q[-1].y,q[-1].z-.25,r.uniform(.7,1.1),r.uniform(.7,1.1),r.uniform(.5,.8),noise=.16,seed=r.randrange(99))
    limb(Vector((0,0,-.05)),Vector((0,0,1)),2.4,.15,3 if not leafy else 2)
    m.lathe('iron',[(.36,.0),(.42,0),(.42,.03),(.36,.03),(.36,0)],seg=24)
@model
def d_tree(m): _tree(m,4,False)
@model
def d_tree_b(m): _tree(m,11,True)
@model
def d_kiosk(m):
    m.lathe('paint_green',[(0,0),(.95,0),(.95,.95),(.9,1.),(0,1.)],seg=8).lathe('window_lit',[(.84,1.),(.84,2.05)],seg=8).lathe('paint_green',[(.0,2.05),(1.15,2.05),(1.15,2.15),(.6,2.6),(.12,2.75),(.1,2.95),(0,3.)],seg=8)
    for i in range(8): a=(i)*math.pi/4; m.tube('paint_green',[(math.cos(a)*.88,math.sin(a)*.88,1),(math.cos(a)*.88,math.sin(a)*.88,2.08)],.035,6)
    m.box('wood_mid',0,-1.0,.98,.9,.32,.03,.006); r=random.Random(2)
    for i in range(4): m.box(['paper','paper_dark'][i%2],-.32+i*.21,-1.02,1.01,.17,.24,r.uniform(.02,.07),.002)
    for i in range(3): m.box('paper',-.3+i*.3,-.905,.3,.24,.01,.5,0).box('ink',-.3+i*.3,-.912,.62,.2,.002,.1,0)
@model
def d_shelter(m):
    m.box('stone_wet',0,-.7,0,3.4,1.5,.05,.01); [m.tube('iron',[(x,y,0),(x,y,2.35)],.035,8) for x in(-1.6,1.6) for y in(-.05,-1.3)]; m.box('soot',0,-.7,2.35,3.6,1.7,.07,.02).box('wood_mid',0,-.05,.1,3.2,.04,1.0,.006).box('glass_clear',0,-.05,1.15,3.2,.012,1.05,0).box('wood_mid',0,-.35,.44,2.8,.4,.045,.008); [m.box('iron',x,-.35,0,.05,.32,.44,.004) for x in(-1.2,0,1.2)]
    m.box('enamel_white',1.6,-1.36,1.75,.42,.03,.34,.004).box('enamel_red',1.6,-1.38,1.86,.36,.006,.1,0).box('paper',-.9,-.075,1.3,.5,.004,.7,0); [m.box('ink',-.9,-.078,1.4+i*.07,.4,.002,.012,0) for i in range(7)]
@model
def d_column(m): m.cyl('stone_wet',0,0,0,.62,.3,seg=28).cyl('paper_dark',0,0,.3,.55,2.1,seg=28).lathe('paint_green',[(0,0),(.7,0),(.7,.1),(.4,.45),(.08,.6),(0,.8)],0,0,2.4,seg=28); [m.at(rz=a).box(c,0,-.556,z,.52,.01,h,0).box('ink' if c!='wool_navy' else 'paper',0,-.563,z+h*.7,.42,.003,h*.12,0).box('ink' if c!='wool_navy' else 'paper',0,-.563,z+h*.3,.26,.003,h*.26,0) for a,c,z,h in((0,'paper',.5,.9),(62,'enamel_red',.6,.8),(125,'wool_navy',.45,1.),(190,'paper',.7,.8),(250,'enamel_red',.5,.95),(305,'paper',.55,.8),(30,'paper',1.5,.7),(95,'wool_navy',1.55,.7),(160,'enamel_red',1.6,.7),(220,'paper',1.55,.75),(280,'wool_navy',1.55,.7),(335,'enamel_red',1.5,.75))]; m.at()
@model
def d_telescope(m): m.lathe('iron',[(0,0),(.2,0),(.16,.06),(.06,.12),(.05,1.1),(.09,1.14),(0,1.18)],seg=18); m.at(0,0,1.32,8).cyl('paint_green',0,-.4,0,.1,.8,ax='y',seg=20).cyl('brass',0,-.44,0,.11,.06,ax='y',seg=20).cyl('brass',0,.4,0,.05,.1,ax='y',seg=16); m.at(); m.box('brass',0,.1,1.16,.1,.1,.12,.01)
@model
def d_boat(m):
    for i in range(6):
        t=i/5.; m.slab('paint_green' if i%2 else 'enamel_white',[(-.35-.4*t,.05+t*.5),(-.3-.36*t,.13+t*.5),(.3+.36*t,.13+t*.5),(.35+.4*t,.05+t*.5)],2.6+t*.8,0,0,0,b=.01)
    [m.box('wood_mid',0,y,.5,1.3,.24,.04,.006) for y in(-.8,.1,.9)]; [m.tube('wood_pale',[(x,-1.7,.66),(x*.5,1.5,.62)],.025,7) for x in(-.4,.45)]
@model
def d_gate(m): [m.box('brick',x,0,0,.42,.42,1.7,.01).box('stone_wet',x,0,1.7,.5,.5,.1,.02).ball('stone_wet',x,0,1.93,.16,seg=16) for x in(-1.,1.)]; [m.tube('iron',[(-.75+i*.15,0,.1),(-.75+i*.15,0,1.35+.12*math.sin(i*.31))],.011,6) for i in range(11)]; [m.box('iron',0,0,z,1.6,.03,.04,.003) for z in(.15,1.2)]
@model
def d_washing(m):
    m.tube('rope',[(-3.4,0,0),(-1.6,0,-.22),(0,0,-.3),(1.6,0,-.22),(3.4,0,0)],.008,5); r=random.Random(9)
    for i in range(7): x=-2.6+i*.86; z=-.27+.03*(x*x)*.25; m.drape(['linen','wool_grey','wool_navy','linen','velvet_ox','linen','wool_brown'][i],x,0,z,r.uniform(.4,.7),r.uniform(.5,1.),3,.025,i)

@model
def easel_x(m):
    [m.tube('wood_pale',[(x,-.06,0),(x*.35,.1,1.95)],.022,8) for x in(-.42,.42)]; m.tube('wood_pale',[(0,.62,0),(0,.1,1.8)],.02,8).box('wood_pale',0,-.05,.8,1.0,.11,.035,.006).box('wood_mid',0,.02,.5,.62,.03,.05,.004).box('wood_mid',0,.03,1.5,.2,.05,.09,.006)
@model
def canvas_back(m):
    [m.box('wood_pale',x,0,z,w,.035,h,.004) for x,z,w,h in((0,0,1.0,.06),(0,.7,1.0,.06),(-.47,0,.06,.76),(.47,0,.06,.76),(0,.0,.05,.76))]; m.box('canvas_paint',0,.016,.01,.98,.004,.74,0).box('paper',.25,-.004,.5,.16,.003,.09,0); [m.cyl('iron',-.47+i*.188,-.018,.73,.005,.004,ax='y',seg=8) for i in range(6)]
@model
def stairs_spiral(m):
    m.cyl('iron',0,0,0,.055,4.0,seg=18); n=14
    for i in range(n):
        a=-20+i*24; z=.2+i*.24; m.at(0,0,z,rz=a).slab('wood_mid',[(.04,-.05),(.86,-.17),(.9,0),(.86,.17),(.04,.05)],.04,0,0,0,.004,'xy').tube('wood_pale' if i==3 else 'iron',[(.84,0,.03),(.84,0,.95)],.017 if i==3 else .013,8)
    m.at(); m.tube('iron',[(.84*math.cos(R(-20+i*8)),.84*math.sin(R(-20+i*8)),1.15+i*.08) for i in range(40)],.022,8).cyl('iron',0,0,0,.2,.03,seg=20).ball('brass',0,0,4.02,.07)
@model
def glass_bits(m):
    r=random.Random(3); m.lathe('brass',[(0,0),(.07,0),(.075,.03),(.03,.06),(.025,.1),(0,.1)],.16,.05,0,seg=20)
    for i in range(22): a=r.uniform(0,6.28); d=r.uniform(.05,.42); m.at(d*math.cos(a),d*math.sin(a),.002,rz=r.uniform(0,360),rx=r.uniform(-6,6)).slab('glass_clear',[(0,0),(r.uniform(.03,.08),r.uniform(-.02,.02)),(r.uniform(.0,.04),r.uniform(.03,.07))],.0025,0,0,0,.0005,'xy')
@model
def gavel_x(m): m.cyl('wood_dark',0,0,0,.055,.022,seg=28).cyl('wood_mid',-.05,.0,.05,.028,.1,ax='x',seg=22).cyl('brass',-.004,0,.05,.029,.012,ax='x',seg=22).tube('wood_mid',[(0,0,.05),(.06,-.2,.02)],.009,10)
@model
def microphone_x(m):
    m.lathe('bakelite',[(0,0),(.08,0),(.08,.012),(.02,.03),(.012,.16),(0,.16)],seg=26).box('steel',0,0,.17,.085,.05,.15,.02,3); [m.box('ink',0,-.0255,.195+i*.018,.066,.003,.007,0) for i in range(6)]; m.tube('steel',[(-.055,0,.17),(-.06,0,.25),(-.055,0,.33)],.005,8).tube('steel',[(.055,0,.17),(.06,0,.25),(.055,0,.33)],.005,8).box('enamel_red',0,-.027,.177,.05,.002,.014,0).tube('rubber',[(0,.03,.02),(.05,.12,.006),(.2,.18,.006)],.004,6)
@model
def cable_coil(m):
    [m.tube('rubber',ring(.12+.006*(i%3),30,.008+i*.009),.0055,6,True) for i in range(7)]; m.tube('rubber',[(.12,0,.03),(.2,.04,.006),(.3,-.03,.006)],.0055,6).cyl('steel',.3,-.03,.0,.011,.06,ax='x',seg=14).box('linen',-.11,.02,.06,.05,.03,.008,.002)
@model
def control_desk(m):
    m.box('wood_dark',0,0,0,1.5,.6,.74,.012).slab('steel',[(-.3,0),(.3,0),(.3,.2),(-.3,.05)],1.44,0,0,.74,.006,'yz')
    for i in range(7): x=-.58+i*.14; m.at(x,-.12,.835,rx=14).cyl('bakelite',0,0,0,.03,.03,seg=20).box('ivory',0,-.018,.031,.004,.02,.002,0).box('ink',0,.09,-.002,.05,.012,.004,0)
    m.at(.5,-.05,.86,rx=14).box('dial',0,.02,0,.2,.13,.02,.004).box('ink',.02,.02,.021,.003,.09,.002,0,rz=-24); m.at(); [m.box('enamel_red' if i==1 else 'ivory',-.5+i*.09,.2,.93,.03,.03,.05,.004) for i in range(4)]
    m.box('wood_dark',0,.31,.74,1.5,.03,.3,.006).box('glass_clear',0,.31,1.04,1.46,.012,.95,0); [m.box('wood_dark',x,.31,1.04,.04,.05,.98,.004) for x in(-.73,.73)]; m.box('wood_dark',0,.31,2.0,1.5,.05,.05,.004)
@model
def effects_table(m):
    m.box('wood_mid',0,0,.7,1.3,.6,.04,.006); [m.box('wood_mid',x,y,0,.05,.05,.7,.004) for x in(-.6,.6) for y in(-.25,.25)]
    for x in(-.42,-.26): m.lathe('bark',[(.0,.06),(.03,.055),(.055,.035),(.065,0),(.055,0),(.045,.03),(0,.048)],x,-.12,.74,seg=22)
    m.box('steel',.1,.1,.74,.42,.03,.32,.004,rx=-10).box('wood_pale',.45,.08,.74,.24,.06,.42,.006).box('paint_green',.45,.045,.77,.17,.012,.35,.003).ball('brass',.51,.03,.94,.011).box('wood_dark',-.35,.14,.74,.34,.22,.07,.004); m.box('dust',-.35,.14,.79,.3,.18,.022,.004).cyl('brass',.12,-.16,.74,.035,.05,seg=18).ball('brass',.12,-.16,.8,.02)
@model
def sign_onair(m): m.box('soot',0,0,0,.62,.1,.24,.01).box('velvet_red',0,-.052,.03,.55,.006,.18,.002); [m.box('ivory',x,-.056,.07,w,.003,.1,0) for x,w in((-.2,.02),(-.13,.02),(0,.02),(.07,.02),(.14,.02),(.21,.02))]
@model
def turntables_x(m):
    m.box('wood_dark',0,0,0,1.5,.62,.82,.012); [m.box('wood_mid',x,-.312,.08,.68,.012,.66,.004) for x in(-.37,.37)]
    for s in(-1,1):
        m.cyl('steel',s*.37,.0,.82,.24,.03,seg=48).cyl('bakelite',s*.37,0,.85,.235,.006,seg=48).cyl('label_red' if False else 'enamel_red',s*.37,0,.856,.07,.002,seg=30).cyl('steel',s*.37,0,.85,.005,.03,seg=10).tube('steel',[(s*.37+.27,.24,.82),(s*.37+.27,.24,.92),(s*.37+.1,-.06,.875)],.009,8).box('bakelite',s*.37+.1,-.07,.858,.03,.05,.022,.004)
    m.box('steel',0,-.2,.82,.1,.12,.03,.004).cyl('ivory',0,-.2,.85,.02,.02,seg=16)
@model
def sleeves_x(m):
    for i in range(4): m.at(-.06+i*.035,.05-i*.035,0,rx=-12,rz=-4+i*3).box('parcel' if i%2 else 'paper_dark',0,0,0,.42,.006,.42,.002).cyl('soot',0,-.0035,.21,.06,.002,ax='y',seg=24).box('wool_navy',.14,-.004,.34,.02+.008*i,.002,.04,0)

@model
def bell_x(m): m.lathe('brass',[(.0,.075),(.02,.074),(.03,.05),(.045,.012),(.05,0),(.046,0),(.026,.05),(0,.068)],seg=26).lathe('wood_dark',[(0,.13),(.012,.128),(.014,.1),(.008,.075),(0,.074)],seg=16)
@model
def knitting_x(m):
    m.soft('wool_navy',0,0,0,.2,.13,.05).soft('wool_navy',.12,.07,0,.14,.07,.04); [m.tube('steel',[(.02+i*.03,-.12,.045+i*.012),(.1-i*.05,.16,.055)],.0042,8).ball('steel',.02+i*.03,-.12,.045+i*.012,.008) for i in range(2)]; m.ball('wool_navy',-.15,.04,.045,.048); [m.tube('wool_brown',[(-.15+.05*math.cos(a)*math.cos(t),.04+.05*math.sin(a)*math.cos(t),.045+.05*math.sin(t)) for t in [k*math.pi/6 for k in range(13)]],.002,5) for a in(0,.7,1.4,2.1,2.8)]
@model
def calendar_x(m):
    m.box('wood_dark',0,0,0,.62,.018,.8,.004).box('paper',0,-.011,.03,.57,.004,.74,0)
    r=random.Random(5)
    for mo in range(12):
        ox=-.19+(mo%3)*.19; oz=.6-(mo//3)*.18; m.box('ink',ox,-.0135,oz+.125,.1,.002,.008,0)
        for d in range(28):
            k=(d//2+mo)%7; c=['enamel_red','paint_green','wool_navy'][(d%7)//2%3] if d%14!=13 else None
            if c: m.box(c,ox-.066+(d%7)*.022,-.0135,oz+.09-(d//7)*.026,.017,.002,.019,0)
@model
def sign_street(m):
    m.box('enamel_red',0,0,0,1.0,.03,.24,.006).box('ivory',0,-.016,.012,.965,.003,.216,0).box('enamel_red',0,-.0178,.022,.945,.002,.196,0); r=random.Random(2)
    for i in range(14):
        if i==7: continue
        x=-.4+i*.0615; m.box('ivory',x-.013,-.0192,.07,.008,.002,.1,0); m.box('ivory',x+.013,-.0192,.07,.008,.002,.1,0) if i%3 else None; m.box('ivory',x,-.0192,.07+.05*(i%2)+.02*(i%3),.03,.002,.008,0); m.box('ivory',x-.013,-.0194,.068,.018,.002,.005,0)
@model
def post_door(m):
    m.box('stone_wet',0,-.18,0,1.3,.5,.12,.01).box('wood_pale',-.52,0,.12,.09,.07,2.1,.006).box('wood_pale',.52,0,.12,.09,.07,2.1,.006).box('wood_pale',0,0,2.2,1.2,.1,.13,.008).box('enamel_red',0,.01,.12,.95,.05,2.08,.006)
    for x in(-.22,.22): [m.box('enamel_red',x,-.02,z,.32,.02,h,.008) for z,h in((.28,.62),(1.32,.7))]
    m.box('brass',0,-.02,1.1,.3,.012,.08,.004).box('ink',0,-.028,1.125,.22,.003,.02,0).box('brass',0,-.03,1.72,.022,.008,.15,.002).box('brass',-.018,-.03,1.84,.03,.008,.02,.002,ry=-30).ball('brass',.38,-.05,1.05,.032).lathe('iron',[(0,.0),(.03,.0),(.035,.03),(0,.03)],0,-.03,1.5,'y',18)
@model
def cart_track(m):
    for x in(-.42,.42):
        m.tube('soot',[(x+(.05*math.sin(i*.5) if x<0 else 0),-1.1+i*.11,0) for i in range(21)],.03,5)
        for i in range(10): m.box('soot',x+.07+(.05*math.sin(i)),-1.0+i*.22,.0,.05,.16,.1,.01,rz=8*math.sin(i*2))

@model
def bee_column(m):
    r=random.Random(11)
    for i in range(420):
        t=r.uniform(0,1); a=r.uniform(0,6.283); rad=(.16+.55*t)*math.sqrt(r.uniform(0,1)); z=.3+t*1.7
        m.at(rad*math.cos(a),rad*math.sin(a),z,rz=r.uniform(0,360),rx=r.uniform(-40,40)).box('soot',0,0,0,.022,.009,.009,0).box('bark',.012,0,0,.012,.008,.008,0)
    m.at()
@model
def hive_stand(m):
    for x,y in((-.3,-.3),(.3,-.3),(-.3,.3),(.3,.3)): m.box('stone_wet',x,y,0,.34,.34,.05,.012)
    m.box('weed',0,0,.002,.9,.9,.006,0)
@model
def hive_box(m):
    for x in(-1.0,0,1.0):
        for k,(h,c) in enumerate(((.26,'wood_pale'),(.24,'wood_mid'))):
            m.box(c,x,0,.26+k*.26,.46,.42,h,.01)
        m.box('wood_pale',x,0,.0,.5,.46,.26,.012).box('iron',x,0,.78,.52,.48,.03,.006).slab('wood_dark',[(-.26,0),(.26,0),(0,.1)],.5,x,0,.81,.006,'xz').box('ink',x,-.232,.5,.07,.004,.05,0)
        m.box('wood_dark',x,-.21,.1,.3,.02,.02,.004)
@model
def smoker_x(m):
    m.lathe('steel',[(0,0),(.07,0),(.07,.2),(.055,.23),(.04,.27),(.028,.3),(0,.3)],seg=20).lathe('steel',[(0,.3),(.03,.3),(.012,.38),(0,.38)],seg=14)
    m.soft('leather_brown',-.09,0,.14,.05,.07,.09).tube('steel',[(-.07,0,.05),(-.12,0,.16),(-.07,0,.26)],.006,8).box('soot',.12,0,.01,.1,.09,.05,.01).box('soot',.2,.03,.008,.07,.06,.03,.008,rz=20)
@model
def veil_hat(m):
    m.lathe('linen',[(0,0),(.26,.02),(.17,.05),(.16,.2),(.0,.22)],seg=24).tube('web',ring(.165,26,.02),.004,5,True).tube('web',ring(.175,26,-.3),.004,5,True)
    for i in range(26): a=i*6.283/26; m.tube('web',[(.165*math.cos(a),.165*math.sin(a),.02),(.175*math.cos(a),.175*math.sin(a),-.3)],.0025,4)
    m.soft('leather_brown',.2,-.06,-.34,.1,.04,.12).soft('leather_brown',.2,.06,-.34,.1,.04,.12)
@model
def spade_x(m):
    m.tube('wood_mid',[(0,0,.1),(0,0,1.0)],.019,8).slab('steel',[(-.11,0),(.11,0),(.115,.2),(.08,.26),(-.08,.26),(-.115,.2)],.004,0,0,.0,.002,'xz')
    m.tube('steel',[(0,0,.08),(0,0,.3)],.014,8).slab('wood_mid',[(-.055,1.0),(.055,1.0),(.055,1.1),(-.055,1.1)],.016,0,0,0,.004,'xz').tube('wood_mid',[(-.05,0,1.04),(.05,0,1.04)],.012,6)
@model
def candle_x(m): m.cyl('wax',0,0,0,.019,.11,seg=14).tube('ink',[(0,0,.11),(0,0,.125)],.0025,4).lathe('brass',[(0,0),(.07,0),(.075,.012),(.03,.016),(.028,.03),(0,.03)],0,0,-.005,seg=18)

@model
def wardrobe_x(m):
    m.box('wood_dark',0,0,0,1.24,.58,1.94,.016).box('wood_dark',0,0,1.94,1.3,.62,.08,.012).slab('wood_dark',[(-.65,0),(.65,0),(.5,.14),(-.5,.14)],.62,0,0,2.02,.01,'xz')
    for x in(-.3,.3): m.box('wood_mid',x,-.29,.1,.56,.03,1.74,.01).box('glass_lens',x,-.305,.14,.48,.006,1.62,0)
    m.cyl('brass',.02,-.31,1.0,.016,.03,ax='y',seg=12).cyl('brass',-.02,-.31,1.0,.016,.03,ax='y',seg=12).box('brass',.03,-.308,.95,.04,.004,.07,.002)
    m.box('paper',-.42,-.312,1.5,.1,.002,.07,0).box('ink',-.42,-.314,1.52,.05,.002,.03,0)
    for x in(-.56,.56): m.box('wood_dark',x,0,-.04,.1,.56,.06,.01)
@model
def wardrobe_back(m):
    m.box('wood_pale',0,0,0,1.2,.03,1.9,.008); [m.box('wood_mid',x,.022,0,.07,.025,1.9,.006) for x in(-.55,0,.55)]
    for i in range(3): m.cyl('soot',-.2+i*.2,-.02,.12,.016,.06,ax='y',seg=10)
    m.box('char_white',.3,-.018,.9,.3,.002,.2,0)
@model
def rostrum(m):
    m.box('wood_dark',0,0,0,1.5,.9,1.1,.014).slab('wood_dark',[(-.4,0),(.4,0),(.4,.18),(-.4,.06)],1.5,0,0,1.1,.008,'yz').box('wood_mid',0,-.46,.3,1.4,.03,.6,.008)
    m.box('wood_dark',0,.3,1.26,1.56,.56,.04,.008); m.box('brass',0,-.46,.62,1.3,.01,.03,.004)
@model
def bench_row(m):
    for i in range(3):
        x=-1.6+i*1.6
        m.box('wood_mid',x,0,.42,1.5,.36,.04,.008); [m.box('wood_dark',x+s*.62,y,0,.06,.06,.42,.006) for s in(-1,1) for y in(-.14,.14)]
        m.box('wood_mid',x,.2,.46,1.5,.04,.36,.008,rx=-10)

@model
def cistern_x(m):
    m.lathe('iron_rust',[(0,0),(.92,0),(.92,1.3),(.86,1.3),(.86,.06),(0,.06)],seg=28).tube('iron',ring(.93,30,1.3),.035,8,True).tube('iron',ring(.93,30,.5),.025,6,True)
    m.at(0,-1.1,1.34,rx=-62).lathe('iron_rust',[(0,0),(.9,0),(.9,.04),(0,.04)],0,0,0,seg=26); m.at()
    m.lathe('dust',[(0,0),(.84,0),(.84,.05),(0,.05)],0,0,.07,seg=24).tube('iron',[(0,-.9,1.3),(0,-1.2,1.1),(0,-1.2,.3)],.03,8).cyl('steel',.5,.4,.1,.06,.3,seg=12)

@model
def stretcher_row(m):
    r=random.Random(7)
    for i in range(9):
        y=-3.2+i*.8
        for s in(-1,1): m.tube('wood_mid',[(-.9,y+s*.26,.22),(.9,y+s*.26,.22)],.022,6)
        m.box('canvas_paint',0,y,.22,1.7,.52,.02,.004)
        if i<7: m.soft('wool_grey',0,y,.24,.84,.26,.1).soft('wool_grey',.6,y,.24,.3,.22,.14)
        else: m.box('wool_grey',.5,y,.25,.34,.3,.07,.02)
        for s in(-1,1):
            for x in(-.78,.78): m.tube('wood_dark',[(x,y+s*.26,0),(x,y+s*.26,.22)],.018,5)
@model
def chart_table(m):
    m.box('wood_pale',0,0,.78,1.2,.8,.03,.006); [m.tube('wood_mid',[(x,y,0),(x*.2,y*.2,.78)],.022,6) for x in(-.5,.5) for y in(-.32,.32)]
    m.box('paper',0,0,.81,1.0,.66,.004,0).box('ink',-.1,.05,.814,.5,.004,.002,0,rz=22).box('ink',.12,-.1,.814,.3,.003,.002,0,rz=-40)
    for i in range(7): m.box('ink',-.4+i*.13,-.26,.814,.004,.2,.002,0)
    m.cyl('brass',.42,.3,.815,.012,.09,ax='y',seg=10)
@model
def tug_x(m):
    m.slab('iron_rust',[(-4.4,-1.2),(3.6,-1.2),(4.4,-.2),(4.4,.6),(3.4,1.1),(-4.2,1.1),(-4.6,.2)],2.2,0,0,0,.02,'xy')
    m.box('wood_dark',0,0,1.1,8.4,2.0,.1,.01).box('enamel_white',-.6,0,1.2,2.6,1.7,1.5,.02).box('enamel_white',-.6,0,2.7,2.2,1.5,.5,.02)
    for x in(-1.5,.3): m.box('glass_rain',x,-.86,2.0,.5,.02,.5,0)
    m.cyl('enamel_red',1.4,0,2.7,.42,1.5,seg=20).cyl('soot',1.4,0,4.2,.44,.14,seg=20)
    m.tube('iron',[(-4.0,0,1.2),(-4.0,0,3.4)],.05,8).tube('iron',[(3.2,0,1.2),(3.2,0,2.6)],.04,8)
    for i in range(7): m.tube('rope',[(-4.0,0,3.2),(-3.0+i*1.0,0,1.3)],.012,4)
    m.lathe('rubber',[(0,0),(.3,0),(.36,.18),(.3,.36),(0,.36)],-3.6,-1.15,1.0,'y',14)
@model
def bell_rope(m):
    m.tube('rope',[(0,0,5.6),(.02,0,3.4),(0,0,2.3)],.022,6).tube('yarn_red',[(0,0,2.3),(0,0,1.5)],.038,8).tube('rope',[(0,0,1.5),(-.04,.02,.9),(.1,.04,.7)],.022,6)
    for i in range(7): m.tube('yarn_red',[(0,0,2.26-i*.11),(.041,0,2.2-i*.11)],.006,4)
@model
def big_bell(m):
    m.lathe('brass',[(0,.0),(.62,0),(.6,.1),(.42,.5),(.34,.86),(.3,1.0),(.0,1.02),(0,.96),(.26,.95),(.3,.84),(.38,.5),(.54,.12),(.54,.04),(0,.04)],seg=30)
    m.tube('iron',[(0,0,1.02),(0,0,1.22)],.05,8).box('wood_dark',0,0,1.3,1.8,.22,.16,.012); [m.box('wood_dark',x,0,0,.14,.22,1.3,.01) for x in(-.84,.84)]
    m.tube('iron',[(0,0,.98),(0,.02,.36)],.022,6).ball('iron',0,.03,.3,.085).soft('leather_brown',0,.02,.62,.05,.05,.12)
@model
def sack_folded(m): m.soft('parcel',0,0,.05,.26,.2,.06).soft('parcel',0,.02,.12,.22,.17,.05).soft('parcel',-.02,0,.17,.18,.14,.04)
@model
def d_barrel_x(m): m.lathe('wood_mid',[(0,0),(.26,0),(.3,.2),(.3,.5),(.26,.7),(0,.7)],seg=22); [m.tube('iron',ring(.295,22,z),.015,5,True) for z in(.08,.34,.62)]
@model
def d_cobweb(m):
    for i in range(9): a=i*.35; m.tube('web',[(0,0,0),(.5*math.cos(a),.5*math.sin(a),-.5)],.003,4)
    for k in range(4): m.tube('web',[((.12+k*.12)*math.cos(i*.35),(.12+k*.12)*math.sin(i*.35),-(.12+k*.12)) for i in range(10)],.002,4)

@model
def wax_figure(m):
    # A seated waxwork: the chair, and a man in it with his head back.
    m.box('wood_dark',0,0,.42,.46,.46,.04,.008); [m.tube('wood_dark',[(x,y,0),(x,y,.42)],.022,6) for x in(-.2,.2) for y in(-.2,.2)]
    m.box('wood_dark',0,.22,.76,.46,.04,.52,.01); [m.tube('wood_dark',x,0,0,0) if False else None for x in()]
    m.soft('wool_brown',0,-.02,.62,.17,.2,.2).soft('wool_brown',0,.04,.96,.19,.17,.26)
    for s in(-1,1):
        m.soft('wool_brown',s*.21,.02,.9,.07,.08,.2).tube('wool_brown',[(s*.22,.02,.78),(s*.26,-.2,.62)],.055,8).ball('flesh',s*.27,-.26,.6,.05,.07,.035,seg=12)
        m.tube('wool_brown',[(s*.1,-.16,.46),(s*.12,-.34,.44)],.075,8).tube('wool_brown',[(s*.12,-.34,.44),(s*.13,-.36,.08)],.06,8).box('leather_brown',s*.13,-.4,.03,.1,.24,.06,.012)
    m.ball('flesh',0,.03,1.2,.085,.095,.105,seg=18).box('flesh',0,-.04,1.13,.1,.08,.08,.02)
    m.ball('wool_grey',0,.05,1.26,.088,.095,.06,seg=14)
    m.cyl('brass',.25,-.2,.645,.016,.012,ax='x',seg=10)
@model
def wax_blank(m):
    m.lathe('wax',[(0,0),(.17,0),(.19,.3),(.14,.7),(.1,.86),(.13,.95),(.1,1.04),(0,1.06)],seg=18)
@model
def shelf_blanks(m):
    for z in(.5,1.1,1.7):
        m.box('wood_mid',0,0,z,1.8,.38,.035,.006)
        for i in range(4): m.lathe('wax',[(0,0),(.08,0),(.09,.1),(.06,.2),(.07,.26),(0,.27)],-.66+i*.44,0,z+.035,seg=12)
    for x in(-.88,.88): m.box('wood_mid',x,0,1.0,.04,.38,2.0,.004)
@model
def dust_sheet(m):
    m.soft('linen',0,0,.26,.62,1.0,.26).soft('linen',.2,-.3,.16,.4,.5,.16).box('linen',-.3,.5,.04,.5,.4,.06,.02,rz=14)
@model
def padlock_x(m):
    m.box('iron',0,0,0,.09,.03,.12,.01).tube('steel',[(-.03,0,.06),(-.03,0,.12),(0,0,.145),(.03,0,.12),(.03,0,.06)],.012,6).cyl('brass',0,-.016,-.01,.016,.008,ax='y',seg=10)
@model
def dev_trays(m):
    m.box('wood_mid',0,0,.84,1.9,.6,.04,.006); [m.tube('steel',[(x,y,0),(x,y,.84)],.02,6) for x in(-.85,.85) for y in(-.24,.24)]
    for i,c in enumerate(('enamel_white','enamel_white','enamel_white','enamel_white')):
        x=-.72+i*.48
        m.box(c,x,0,.9,.4,.3,.07,.01).box(('tea','formalin','tea','formalin')[i],x,0,.915,.36,.26,.03,.004)
@model
def enlarger_x(m):
    m.box('wood_dark',0,0,.86,.6,.5,.04,.006); [m.tube('steel',[(x,y,0),(x,y,.86)],.022,6) for x in(-.25,.25) for y in(-.2,.2)]
    m.box('iron',0,.14,.9,.44,.3,.03,.004).tube('steel',[(0,.2,.9),(0,.2,1.7)],.025,8)
    m.box('jet',0,.04,1.36,.2,.24,.3,.02).lathe('jet',[(0,0),(.08,0),(.06,.09),(.05,.14),(0,.14)],0,.04,1.2,seg=14)
    m.cyl('glass_clear',0,.04,1.19,.035,.02,seg=12).cyl('enamel_red',.12,-.09,1.3,.02,.05,ax='y',seg=8)
@model
def drying_line(m):
    m.tube('steel',[(-1.4,0,0),(1.4,0,.02)],.004,4)
    r=random.Random(3)
    for i in range(22):
        x=-1.34+i*.128; m.box('wood_pale',x,0,-.015,.012,.01,.045,0)
        if r.random()<.2: m.box('paper',x,0,-.1,.11,.002,.14,0,rz=r.uniform(-6,6))
@model
def paper_box(m):
    m.box('parcel',0,0,0,.3,.24,.05,.006).box('parcel',0,0,.052,.305,.245,.012,.004).box('ink',0,-.123,.03,.2,.002,.02,0)
@model
def photo_print(m):
    m.box('paper',0,0,0,.2,.15,.003,0).box('paper_dark',0,0,.0032,.17,.12,.001,0)
@model
def calipers(m):
    m.box('steel',0,0,0,.26,.02,.006,.002).box('steel',-.02,0,.008,.18,.016,.005,.002,rz=6).cyl('brass',.11,0,.004,.012,.012,seg=10)
@model
def typewriter_x(m):
    m.box('jet',0,0,0,.32,.3,.1,.012).box('jet',0,.06,.1,.3,.14,.08,.01)
    m.cyl('jet',0,.1,.2,.028,.28,ax='x',seg=14); [m.cyl('steel',x,.1,.2,.018,.02,ax='x',seg=8) for x in(-.15,.15)]
    r=random.Random(5)
    for row in range(4):
        for i in range(10): m.cyl('ivory',-.135+i*.03,-.1+row*.035,.1-row*.012,.012,.01,seg=8)
    m.box('paper',0,.12,.24,.21,.002,.14,0,rx=-8)
@model
def rope_stanchion(m):
    m.lathe('brass',[(0,0),(.11,0),(.1,.03),(.03,.05),(.03,.9),(.05,.95),(0,.97)],seg=14)
    m.tube('yarn_red',[(0,0,.9),(1.6,0,.72),(3.2,0,.9)],.016,6)
@model
def placard(m):
    m.box('wood_dark',0,0,0,.5,.03,.3,.006).box('paper',0,-.018,0,.45,.004,.25,.002)
    for i in range(3): m.box('ink',0,-.022,.07-i*.07,.3-i*.06,.002,.012,0)
@model
def pedestal(m): m.box('wood_dark',0,0,.1,.7,.7,.2,.012).box('wood_dark',0,0,.24,.58,.58,.1,.008)
@model
def d_gas_bracket(m):
    m.tube('brass',[(0,0,0),(0,-.22,0),(0,-.24,.1)],.012,6).lathe('glass_clear',[(0,0),(.055,.03),(.065,.1),(.05,.16),(.055,.2),(0,.2)],0,-.24,.1,seg=14).ball('lamp_glow',0,-.24,.16,.025,seg=10)
@model
def d_mould_shelf(m):
    m.box('wood_mid',0,0,0,1.6,.34,.035,.006)
    r=random.Random(9)
    for i in range(5): m.lathe('plaster_cream',-.6+i*.3,0,.035,seg=0) if False else m.box('plaster_cream',-.6+i*.3,0,.14,.2,.24,.2,.02,rz=r.uniform(-8,8))
@model
def d_shelf_bottles(m):
    m.box('wood_mid',0,0,0,1.2,.28,.03,.005)
    r=random.Random(11)
    for i in range(7):
        h=r.uniform(.14,.26); m.lathe(('glass_green','glass_green','glass_clear')[i%3],[(0,0),(.035,0),(.04,h*.7),(.016,h*.85),(.018,h),(0,h)],-.5+i*.17,r.uniform(-.04,.04),.03,seg=12)
@model
def bench(m):
    m.box('wood_pale',0,0,.84,1.6,.6,.045,.008); [m.tube('wood_mid',[(x,y,0),(x,y,.84)],.03,6) for x in(-.7,.7) for y in(-.22,.22)]
    m.box('wood_mid',0,0,.3,1.4,.5,.025,.004)

@model
def coin_bags(m):
    r=random.Random(21)
    for i in range(9):
        x=r.uniform(-.5,.5); y=r.uniform(-.34,.34); h=r.uniform(.1,.16)
        m.soft('parcel',x,y,h*.6,.1,.1,h*.7).tube('rope',[(x,y,h*1.1),(x+.02,y,h*1.3)],.006,4)
    # Counted columns, in fifteens, on the boards beside them.
    for c in range(6):
        n=15 if c!=3 else 14
        for k in range(n): m.cyl(('copper_tin','silver')[c%2],.72+c*.075,-.3+0,.006+k*.0135,.0145,.013,seg=12)
@model
def poor_box(m):
    m.box('wood_dark',0,0,0,.2,.16,.26,.008).box('iron',0,0,.13,.21,.17,.012,.004).box('iron',0,-.081,.0,.06,.004,.26,0)
    m.box('jet',0,0,.136,.07,.012,.008,0).cyl('brass',0,-.085,-.05,.016,.01,ax='y',seg=10)
    m.box('paper',0,-.082,.06,.1,.002,.06,0)
@model
def cashbook(m):
    m.box('leather_black',0,0,0,.26,.34,.035,.004).box('paper',0,.004,.036,.24,.31,.006,.002)
    for i in range(9): m.box('ink',-.06,.1-i*.03,.04,.1,.002,.002,0)
@model
def d_jars(m):
    r=random.Random(31)
    m.box('wood_mid',0,0,0,1.0,.26,.028,.005)
    for i in range(6):
        h=r.uniform(.12,.2); m.lathe('glass_clear',[(0,0),(.045,0),(.05,h*.8),(.03,h*.92),(.034,h),(0,h)],-.4+i*.16,r.uniform(-.03,.03),.028,seg=14)
        m.cyl('tea',-.4+i*.16,r.uniform(-.03,.03),.03,.042,h*.6,seg=14)
@model
def d_laundry(m):
    m.lathe('wood_pale',[(0,0),(.26,0),(.3,.36),(.28,.4),(0,.4)],seg=20)
    r=random.Random(33)
    for i in range(5): m.soft(('linen','canvas_paint')[i%2],r.uniform(-.12,.12),r.uniform(-.12,.12),.4+r.uniform(0,.06),.16,.14,.05)
@model
def d_bread_board(m):
    m.box('wood_pale',0,0,0,.34,.22,.018,.004).lathe('crumb',[(0,0),(.09,.01),(.1,.05),(.06,.075),(0,.08)],.02,0,.018,seg=16)
    m.box('steel',-.13,.08,.02,.18,.02,.004,.001,rz=12).box('wood_dark',-.24,.08,.02,.08,.022,.014,.003,rz=12)

@model
def stove(m):
    m.lathe('jet',[(0,0),(.28,0),(.26,.1),(.24,.56),(.28,.6),(.26,.64),(.2,.66),(0,.66)],seg=18)
    m.cyl('jet',0,0,.66,.07,.9,seg=12).box('iron',0,-.25,.3,.2,.02,.18,.006)
    m.cyl('ember',0,-.252,.3,.05,.012,ax='y',seg=10).box('brass',0,-.27,.2,.06,.012,.012,.002)
@model
def range_x(m):
    m.box('jet',0,0,.44,1.1,.62,.88,.01).box('iron',0,0,.9,1.16,.66,.04,.006)
    for x in(-.3,.0,.3): m.cyl('iron',x,.1,.925,.11,.012,seg=16)
    m.box('iron',-.3,-.32,.5,.42,.03,.34,.006).cyl('brass',-.3,-.35,.5,.02,.03,ax='y',seg=10)
    m.box('iron',.3,-.32,.5,.4,.03,.3,.006).cyl('ember',.3,-.345,.5,.1,.008,ax='y',seg=12)
    m.cyl('jet',.46,0,1.3,.07,.8,seg=12)
    m.box('steel',0,0,1.04,.9,.5,.012,.003); [m.tube('steel',[(x,y,.94),(x,y,1.04)],.012,5) for x in(-.4,.4) for y in(-.2,.2)]

@model
def club_tin(m):
    m.box('enamel_red',0,0,0,.24,.17,.17,.014).box('enamel_red',0,0,.172,.25,.18,.02,.006).box('jet',0,0,.193,.07,.012,.002,0).box('paper',0,-.087,.04,.15,.003,.09,0)
    m.ball('leather_brown',-.02,-.09,.085,.026,.006,.024,seg=12).ball('enamel_red',-.014,-.094,.078,.015,.005,.014,seg=10).tube('ink',[(-.02,-.092,.062),(-.022,-.092,.048)],.0015,4)
@model
def pub_clock(m):
    m.lathe('wood_dark',[(0,.03),(.22,.03),(.22,0),(.27,.005),(.29,.045),(.27,.075),(0,.075)],0,-.075,0,'y',36).cyl('dial',0,-.052,0,.215,.004,ax='y',seg=36)
    for i in range(12): a=i*math.tau/12; m.box('ink',math.sin(a)*.18,-.0565,math.cos(a)*.18-.016,.008,.002,.032,0,ry=0)
    m.tube('ink',[(0,-.06,0),(-.04,-.06,.12)],.005,4).tube('ink',[(0,-.062,0),(.15,-.062,-.085)],.0035,4).cyl('brass',0,-.066,0,.012,.008,ax='y',seg=12)
    m.box('wood_dark',0,.0,-.44,.2,.09,.2,.01).box('glass_lens',0,-.046,-.4,.12,.004,.12,0).cyl('brass',0,-.03,-.36,.035,.012,ax='y',seg=18)
@model
def club_card(m):
    m.box('wood_dark',0,0,0,.42,.022,.54,.006).box('paper',0,-.013,.03,.36,.003,.48,0).box('ink',0,-.016,.44,.26,.002,.018,0).box('ink',0,-.016,.4,.2,.002,.012,0)
    for i in range(14): m.box('ink',-.05,-.016,.36-i*.022,.17,.002,.005,0).box('enamel_red',.11,-.016,.357-i*.022,.05,.002,.002,0)
@model
def pub_glass(m): m.lathe('glass_clear',[(0,.0),(.042,0),(.034,.13),(.031,.13),(.038,.012),(0,.012)],seg=20)
@model
def glasses_dirty(m):
    for x,y,h in((-.42,.02,.05),(-.1,-.03,.02),(-.02,.04,.035),(.08,-.01,.015),(.44,.03,.06)): m.lathe('glass_clear',[(0,0),(.034,0),(.043,.13),(.04,.13),(.031,.01),(0,.01)],x,y,0,seg=18).cyl('tea',x,y,.011,.032,h,seg=16)
@model
def settle_x(m):
    m.box('wood_dark',0,0,.4,1.5,.46,.05,.01).box('wood_dark',0,-.22,.0,1.5,.04,1.5,.01).box('velvet_ox',0,.02,.45,1.4,.38,.06,.02)
    for s in(-1,1): m.box('wood_dark',s*.74,0,0,.04,.48,1.3,.02).ball('wood_dark',s*.74,-.2,1.52,.035,.035,.045,seg=12)
    for i in range(5): m.box('wood_mid',-.58+i*.29,-.243,.5,.24,.008,.86,.006)
@model
def hatch_ladder(m):
    for s in(-1,1): m.box('wood_mid',s*.24,0,0,.06,.07,2.5,.008)
    for i in range(8): m.box('wood_pale',0,0,.24+i*.3,.46,.05,.035,.006).box('soot',-.15,-.001,.276+i*.3,.13,.05,.003,0).box('soot',.15,-.001,.276+i*.3,.13,.05,.003,0)
    m.box('wood_dark',0,.05,2.5,1.1,.9,.05,.008).box('jet',0,.05,2.497,.012,.9,.004,0).tube('iron',[(-.16,-.2,2.48),(.02,-.2,2.48)],.012,8)
    for s in(-1,1): m.box('iron',s*.3,.05,2.488,.3,.05,.012,.003)
@model
def bung_mallet(m): m.cyl('wood_pale',0,-.03,-.34,.017,.34,seg=12).cyl('wood_pale',-.09,-.03,-.06,.06,.18,ax='x',seg=20).tube('iron',[(0,.01,.05),(0,-.03,.05),(0,-.035,.07)],.005,6); [m.tube('iron',ring(.061,20,-.06,x,-.03,'x'),.004,5,True) for x in(-.075,.075)]

@model
def front_row7(m): house(m,7.2,2,'plaster_cream','stone_wet',31,None,-1.8)
@model
def front_shop7(m): house(m,7.2,3,'plaster_green','stone_wet',44,(-1.1,3.8),2.4)
@model
def front_brick7(m): house(m,7.2,3,'brick','stone_wet',57,None,1.9)
@model
def front_terrace12(m):
    house(m,12.2,2,'brick','plaster_cream',63,None,-3.6); m.box('plaster_cream',3.4,-.07,0,1.36,.16,2.5,.02).box('soot',3.4,-.13,0,1.04,.08,2.14,0)
@model
def front_shops12(m):
    house(m,12.2,3,'plaster_cream','stone_wet',71,(-3.2,4.2),0); m.box('wood_dark',3.4,-.08,0,4.4,.18,.6,.02).box('window_dark',3.4,-.05,.6,4.1,.03,1.9,0).box('wood_dark',3.4,-.1,2.5,4.5,.24,.55,.03)
def warehouse(m,w,seed):
    r=random.Random(seed); m.box('brick',0,.8,0,w,1.6,8.4,0).box('stone_wet',0,-.05,4.1,w,.14,.2,.02).box('soot',0,.7,8.4,w,1.8,.3,.02).box('iron',0,-.5,7.3,.14,1.3,.16,.01).tube('rope',[(0,-1.05,7.3),(0,-1.05,3.2)],.018,6)
    n=max(2,int(w/2.8)); st=w/n
    for i in range(n):
        x=-w/2+st*(i+.5)
        if i==n//2: m.box('wood_dark',x,-.05,0,2.2,.1,3.0,.01).box('iron',x,-.11,.7,2.2,.02,.1,0).box('iron',x,-.11,2.2,2.2,.02,.1,0)
        else: m.box('window_dark',x,-.01,1.5,1.3,.03,1.2,0); [m.box('iron',x-.5+k*.25,-.04,1.5,.03,.03,1.2,0) for k in range(5)]
        for z in(4.8,): m.box('window_lit' if r.random()<.12 else 'window_dark',x,-.01,z,1.2,.03,1.5,0).box('stone_wet',x,-.05,z-.14,1.5,.14,.12,.01)
@model
def front_store7(m): warehouse(m,7.2,5)
@model
def front_store12(m): warehouse(m,12.2,9)
def railing(m,w):
    m.box('stone_wet',0,.1,0,w,.4,.5,.02).box('iron',0,.1,1.8,w,.04,.05,0).box('iron',0,.1,.7,w,.04,.05,0)
    for i in range(int(w/.2)): m.box('iron',-w/2+.1+i*.2,.1,.5,.024,.024,1.45,0)
def greenery(m,w,seed):
    r=random.Random(seed); railing(m,w); m.box('leaf',0,1.6,0,w,1.6,1.5,.3)
    for i in range(int(w/3.4)):
        x=-w/2+1.7+i*3.4+r.uniform(-.4,.4); y=3+r.random(); m.cyl('wood_dark',x,y,0,.16,4,r2=.1,seg=8)
        for k in range(5): m.ball('leaf',x+r.uniform(-1,1),y+r.uniform(-.8,.8),4+r.random()*2.4,1.2,1.1,1.0,seg=10)
    m.box('brick',0,5.4,0,w,.3,6.2,0)
    for e in(-1,1): m.box('brick',e*(w/2-.06),2.9,0,.12,5,6.2,0)
@model
def front_park7(m): greenery(m,7.2,2)
@model
def front_park12(m): greenery(m,12.2,4)
def harbour(m,w,seed):
    r=random.Random(seed); railing(m,w); m.box('water_dark' if False else 'jet',0,8,-.3,w,15,.1,0)
    for i in range(int(w/3.5)):
        x=-w/2+1.8+i*3.5; m.cyl('wood_dark',x,4+r.random()*3,-.3,.09,5+r.random()*3,seg=8).box('wood_dark',x,5,.0,1.2,3.6,.8,.3)
    m.box('soot',0,15.5,0,w,.4,5.5,0)
    for i in range(int(w/1.6)):
        if r.random()<.5: m.box('window_lit',-w/2+.8+i*1.6,15.28,1.5+r.randrange(3)*1.2,.3,.03,.4,0)
@model
def front_quay7(m): harbour(m,7.2,3)
@model
def front_quay12(m): harbour(m,12.2,6)
@model
def front_chapel12(m):
    m.box('stone_wet',0,.8,0,12.2,1.6,5.2,.02).box('stone_wet',0,.7,0,5,2.0,8.5,.03).box('soot',0,.7,8.5,5.3,2.2,.25,.03).box('stone_wet',0,.7,8.7,2.2,1.6,3.6,.03).box('soot',0,-.32,0,1.9,.1,3.0,.02).cyl('window_lit',0,-.34,5.7,1.0,.06,ax='y',seg=24)
    for x in(-4.6,-3.1,3.1,4.6): m.box('window_lit' if x<0 else 'window_dark',x,-.01,1.7,.7,.04,2.4,0).box('stone_wet',x,-.06,1.5,1.0,.16,.16,.01)

_n=re.findall(r'(?m)^def ([a-z_0-9]+)\(m\)',open(__file__).read())
assert len(_n)==len(set(_n)),'two models share a name: %s'%sorted({x for x in _n if _n.count(x)>1})
if __name__=='__main__':
    for n in(sys.argv[1:] or D): m=M(n); D[n](m); m.save(); print('MODEL',n,flush=True)
