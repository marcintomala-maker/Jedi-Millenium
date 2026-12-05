import zipfile,io,struct,sys
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
idx={}
for i in range(4):
    z=zipfile.ZipFile(f'/home/claude/ja/base/assets{i}.pk3')
    for n in z.namelist(): idx[n.lower()]=(z,n)
def raw(p):
    z,n=idx[p.lower()]; return z.read(n)
def load(p):
    for ext in ('','.tga','.jpg','.png'):
        if (p+ext).lower() in idx: return Image.open(io.BytesIO(raw(p+ext))).convert('RGBA')
    raise KeyError(p)
def tint(im,rgb):
    im=im.copy(); px=im.load()
    for y in range(im.height):
        for x in range(im.width):
            r,g,b,a=px[x,y]; l=(r*.3+g*.59+b*.11)/255; px[x,y]=(int(rgb[0]*l),int(rgb[1]*l),int(rgb[2]*l),a)
    return im
def mul(im,c):
    if c==(1,1,1): return im
    r,g,b,a=im.split()
    return Image.merge('RGBA',(r.point(lambda v:v*c[0]),g.point(lambda v:v*c[1]),b.point(lambda v:v*c[2]),a))
class Font:
    def __init__(s,name):
        d=raw(f'fonts/{name}.fontdat'); s.img=load(f'fonts/{name}')
        s.g=[struct.unpack_from('<hhhhiffff',d,i*28) for i in range(256)]
        s.pt,s.h,s.asc,s.desc=struct.unpack_from('<hhhh',d,256*28)
    def width(s,t,sc): return sum(s.g[ord(c)][2] for c in t)*sc
    def draw(s,canvas,x,y,t,sc,color,shadow=True):
        if shadow: s.draw(canvas,x+max(1,round(s.pt*sc*.075)),y+max(1,round(s.pt*sc*.075)),t,sc,(38,38,38),False)
        W,H=s.img.size; fy0=y+s.pt*sc
        for c in t:
            w,h,adv,off,base,s1,t1,s2,t2=s.g[ord(c)]
            if w>0 and h>0:
                gl=s.img.crop((round(s1*W),round(t1*H),round(s2*W),round(t2*H))).resize((max(1,round(w*sc)),max(1,round(h*sc))),Image.LANCZOS)
                gl=mul(gl,tuple(v/255 for v in color))
                canvas.alpha_composite(gl,(round(x+off*sc),round(fy0-base*sc)))
            x+=adv*sc
W,H=1920,1080; S=H/480
def LX(x): return x*S                 # left anchored
def RX(x): return W-(640-x)*S         # right anchored
def CX(x): return W/2+(x-320)*S       # centered
def Y(y): return y*S
def pic(c,p,x,y,w,h,col=(1,1,1),alpha=1.0,flip=False):
    im=p if isinstance(p,Image.Image) else load(p)
    if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    im=mul(im,col).resize((max(1,round(abs(w))),max(1,round(h))),Image.LANCZOS)
    if alpha<1: im.putalpha(im.getchannel('A').point(lambda v:int(v*alpha)))
    c.alpha_composite(im,(round(x),round(y)))
NUM=['zero','one','two','three','four','five','six','seven','eight','nine']
def numfield(c,X,y,val,cw,ch,col,digits=3):
    s=str(val); x=X+2+cw*(digits-len(s))
    for d in s: pic(c,f'gfx/2d/numbers/{NUM[int(d)]}',x,y,cw,ch,col); x+=cw+1*S
ergo=Font('ergoec'); hope=Font('anewhope')
def bg(level):
    im=load(level).convert('RGB'); w=im.width; h=int(w*9/16); top=(im.height-h)//2
    return im.crop((0,top,w,top+h)).resize((W,H),Image.BICUBIC).convert('RGBA')
# ---------- original HUD (from ui/hud.menu, positions in 640x480) ----------
def og_left(c,X,sx):
    ox,oy=0,368
    pic(c,'gfx/hud/hudleft',X(ox),Y(oy),112*sx,112*S)
    for i,(x,y) in enumerate([(20,24),(38,33),(52,47),(60,65)]): pic(c,f'gfx/hud/health_tic_{i+1}',X(ox+x),Y(oy+y),28*sx,28*S,(.835,.015,.015))
    for i,(x,y) in enumerate([(9,-6),(34,3),(54,24),(63,48)]): pic(c,f'gfx/hud/armor_tic_{i+1}',X(ox+x),Y(oy+y),56*sx,56*S,(0,.613,.097))
    numfield(c,X(ox+59),Y(oy+98),100,6*sx,12*S,(.835,.015,.015))
    numfield(c,X(ox+85),Y(oy+98),100,6*sx,12*S,(0,.613,.097))
def og_right(c,X,sx,saber=True):
    ox,oy=640,368
    pic(c,'gfx/hud/hudleft',X(ox-112),Y(oy),112*sx,112*S,flip=True)
    for i,(x,y) in enumerate([(-65,-5),(-89,4),(-109,24),(-119,48)]): pic(c,f'gfx/hud/force_tic_{i+1}',X(ox+x),Y(oy+y),56*sx,56*S,(.359,.524,.722))
    numfield(c,X(ox-109),Y(oy+98),100,6*sx,12*S,(.359,.524,.722))
    if saber: pic(c,'gfx/hud/saber_med',X(ox-70),Y(oy+43),26*sx,26*S)
    else:
        for i,(x,y) in enumerate([(-48,25),(-66,33),(-80,47),(-88,65)]): pic(c,f'gfx/hud/ammo_tic_{i+1}',X(ox+x),Y(oy+y),28*sx,28*S,(1,.658,.062))
        numfield(c,X(ox-83),Y(oy+98),150,6*sx,12*S,(1,.658,.062))
def crosshair(c,X,sx): pic(c,'gfx/2d/crosshaira',X(320-12),Y(240-12),24*sx,24*S)
def weaponbar(c,X,sx):
    icons=['w_icon_blaster_pistol','w_icon_blaster','w_icon_lightsaber','w_icon_bowcaster','w_icon_repeater']
    y=340; pic(c,f'gfx/hud/{icons[2]}',X(320-40),Y(y-20+10),80*sx,80*S)
    pic(c,f'gfx/hud/{icons[1]}',X(320-40-64-40),Y(y),40*sx,40*S); pic(c,f'gfx/hud/{icons[0]}',X(320-40-64-40-72),Y(y),40*sx,40*S)
    pic(c,f'gfx/hud/{icons[3]}',X(320+40+64),Y(y),40*sx,40*S); pic(c,f'gfx/hud/{icons[4]}',X(320+40+64+72),Y(y),40*sx,40*S)
# ---------- our HUD (proposal) ----------
GOLD=(245,197,66); RED=(255,40,40); GREEN=(60,220,90); TXT=(255,174,0)
def lumalpha(im):
    im=im.copy(); l=im.convert('L'); im.putalpha(l.point(lambda v:min(255,v*2))); return im
ICON={'lives':tint(load('gfx/menus/dp_arrow_ron'),RED),'frags':tint(lumalpha(load('gfx/menus/scrollbar_thumb')),GREEN),'money':tint(load('gfx/menus/mission_loc_but_off'),GOLD)}
TS=0.55  # text scale in 640x480 units relative to font points
def row(c,y,icon,text,color,n_icons=0,lost=0):
    sc=TS*S*12/ergo.pt*1.9
    tw=ergo.width(text,sc); x=RX(640-14)-tw
    ergo.draw(c,x,Y(y)-2*S,text,sc,color)
    isz=16*S
    if n_icons:
        for i in range(n_icons):
            xi=x-(n_icons-i)*(isz+3*S)-4*S
            pic(c,ICON[icon],xi,Y(y),isz,isz,alpha=(0.25 if i>=n_icons-lost else 1))
    else: pic(c,ICON[icon],x-isz-6*S,Y(y),isz,isz)
def popup(c,y,text,color):
    sc=TS*S*12/ergo.pt*1.7; ergo.draw(c,RX(640-14)-ergo.width(text,sc),Y(y),text,sc,color)
def banner(c,text,sub=None):
    sc=S*30/hope.pt; tw=hope.width(text,sc); hope.draw(c,W/2-tw/2,Y(70),text,sc,TXT)
    if sub: sc2=S*12/ergo.pt*1.3; ergo.draw(c,W/2-ergo.width(sub,sc2)/2,Y(110),sub,sc2,(230,230,230))
def label(c,x,y,text,col):
    d=ImageDraw.Draw(c); f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
    bb=d.textbbox((x,y),text,font=f); d.rectangle((bb[0]-6,bb[1]-4,bb[2]+6,bb[3]+4),fill=(0,0,0,190),outline=col,width=2); d.text((x,y),text,font=f,fill=col)
OGC=(120,210,255); MODC=(255,120,230)
def scene(mode,level,labels):
    c=bg(level)
    og_left(c,LX,S); og_right(c,RX,S,saber=(mode!='free')); crosshair(c,CX,S)
    if mode=='mission':
        row(c,14,'money','1,250',GOLD); popup(c,34,'+5',GOLD)
    if mode=='free':
        row(c,14,'money','1,250',GOLD); row(c,38,'frags','7 / 20',GREEN); row(c,62,'lives','',RED,n_icons=5,lost=1)
        weaponbar(c,CX,S)
    if mode=='duel':
        row(c,14,'money','1,250',GOLD); row(c,38,'frags','4 / 10',GREEN); row(c,62,'lives','',RED,n_icons=3,lost=0)
        banner(c,'WAVE 3','2 enemies')
    if labels:
        label(c,LX(8),Y(352),'ORIGINAL: health (red) + shield (green)',OGC)
        label(c,RX(640-8)-560,Y(352),'ORIGINAL: Force (blue) + '+('saber stance' if mode!='free' else 'ammo (yellow)'),OGC)
        label(c,CX(320+16),Y(244),'ORIGINAL: crosshair',OGC)
        label(c,RX(640-200)-330,Y(16),'NEW: money',MODC)
        if mode=='mission': label(c,RX(640-200)-330,Y(36),'NEW: "+5" when you earn money (fades)',MODC)
        if mode!='mission':
            label(c,RX(640-200)-330,Y(40),'NEW: kills / target',MODC); label(c,RX(640-200)-330,Y(64),'NEW: lives (lost = dim)',MODC)
        if mode=='free': label(c,CX(140),Y(395),'ORIGINAL: weapon choice - only while switching',OGC)
        if mode=='duel': label(c,CX(200),Y(126),'NEW: wave announcement, 2-3 s at wave start',MODC)
    return c
def stretched(level):
    c=bg(level); sx=W/640
    og_left(c,lambda x:x*sx,sx); og_right(c,lambda x:x*sx,sx,True); crosshair(c,lambda x:x*sx,sx)
    label(c,30,Y(330),'ORIGINAL GAME ON 16:9: the 4:3 HUD is stretched sideways',(255,200,80))
    return c
out='/home/claude/hudmock/'
for mode,lvl in [('mission','levelshots/t1_fatal'),('free','levelshots/mp/ffa3'),('duel','levelshots/mp/duel1')]:
    scene(mode,lvl,True).convert('RGB').save(out+f'HUD_{mode}_labels.png')
    scene(mode,lvl,False).convert('RGB').save(out+f'HUD_{mode}_clean.png')
stretched('levelshots/t1_fatal').convert('RGB').save(out+'HUD_original_stretched.png')
print('ok', ergo.pt, hope.pt)
