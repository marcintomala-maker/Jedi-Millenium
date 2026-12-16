# Route A HUD mockups (Windows PowerShell 5.1, Full Language).
# Uses the player's own game files and in-game screenshots; outputs stay
# outside the repo (they contain game art).
# Usage: hud_mockup_routeA.ps1 -Base <GameData\base> -Shots <dir with shots> -Out <dir>
param([string]$Base,[string]$Shots,[string]$Out)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing, System.IO.Compression, System.IO.Compression.FileSystem
Add-Type -ReferencedAssemblies System.Drawing,System.IO.Compression,System.IO.Compression.FileSystem -TypeDefinition @'
using System; using System.IO; using System.IO.Compression; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic;
public static class JM {
  static Dictionary<string,ZipArchiveEntry> idx = new Dictionary<string,ZipArchiveEntry>();
  public static void Open(string baseDir){ for(int i=0;i<4;i++){ var z=ZipFile.OpenRead(Path.Combine(baseDir,"assets"+i+".pk3")); foreach(var e in z.Entries) idx[e.FullName.ToLower()]=e; } }
  public static byte[] Raw(string p){ var e=idx[p.ToLower()]; using(var s=e.Open()) using(var m=new MemoryStream()){ s.CopyTo(m); return m.ToArray(); } }
  public static bool Has(string p){ return idx.ContainsKey(p.ToLower()); }
  public static Bitmap Load(string p){
    foreach(var ext in new[]{"",".tga",".jpg",".png"}){ if(Has(p+ext)){ var d=Raw(p+ext); if((p+ext).ToLower().EndsWith(".tga")) return Tga(d); return new Bitmap(new MemoryStream(d)); } }
    throw new Exception("missing "+p);
  }
  public static Bitmap Tga(byte[] d){
    int idl=d[0], type=d[2], w=d[12]|d[13]<<8, h=d[14]|d[15]<<8, bpp=d[16], desc=d[17]; int bp=bpp/8; int pos=18+idl;
    var px=new byte[w*h*4]; int n=0;
    Func<int,int> put=(o)=>{ byte b=d[o],g=d[o+1],r=d[o+2],a=bp==4?d[o+3]:(byte)255; if(bp==1){b=g=r=d[o];a=255;} px[n*4]=b;px[n*4+1]=g;px[n*4+2]=r;px[n*4+3]=a; n++; return 0; };
    if(type==2||type==3){ while(n<w*h){ put(pos); pos+=bp; } }
    else { while(n<w*h){ int c=d[pos++]; if((c&0x80)!=0){ int cnt=(c&0x7f)+1; for(int k=0;k<cnt&&n<w*h;k++) put(pos); pos+=bp; } else { int cnt=c+1; for(int k=0;k<cnt&&n<w*h;k++){ put(pos); pos+=bp; } } } }
    var bmp=new Bitmap(w,h,PixelFormat.Format32bppArgb); bool top=(desc&0x20)!=0;
    var bd=bmp.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
    for(int y=0;y<h;y++){ int sy=top?y:h-1-y; System.Runtime.InteropServices.Marshal.Copy(px,sy*w*4,bd.Scan0+y*bd.Stride,w*4); }
    bmp.UnlockBits(bd); return bmp;
  }
  // tint by luminance; black -> transparent when lumAlpha
  public static Bitmap Tint(Bitmap src, Color c, bool lumAlpha){
    var b=new Bitmap(src.Width,src.Height,PixelFormat.Format32bppArgb);
    for(int y=0;y<src.Height;y++) for(int x=0;x<src.Width;x++){ var p=src.GetPixel(x,y); double l=(p.R*.3+p.G*.59+p.B*.11)/255.0; int a=p.A; if(lumAlpha) a=(int)(a*Math.Min(1.0,l*2)); b.SetPixel(x,y,Color.FromArgb(a,(int)(c.R*l),(int)(c.G*l),(int)(c.B*l))); }
    return Trim(b);
  }
  public static Bitmap Trim(Bitmap b){ int x0=b.Width,y0=b.Height,x1=0,y1=0; for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) if(b.GetPixel(x,y).A>24){ if(x<x0)x0=x; if(y<y0)y0=y; if(x>x1)x1=x; if(y>y1)y1=y; } if(x1<x0) return b; return b.Clone(new Rectangle(x0,y0,x1-x0+1,y1-y0+1),PixelFormat.Format32bppArgb); }
  public static void Draw(Graphics g, Image im, float x, float y, float w, float h, float alpha){
    var cm=new ColorMatrix(); cm.Matrix33=alpha; var ia=new ImageAttributes(); ia.SetColorMatrix(cm);
    g.DrawImage(im,new Rectangle((int)x,(int)y,(int)w,(int)h),0,0,im.Width,im.Height,GraphicsUnit.Pixel,ia);
  }
}
public class JFont {
  Bitmap img; short[] gw=new short[256],gh=new short[256],adv=new short[256],off=new short[256]; int[] bl=new int[256]; float[] s1=new float[256],t1=new float[256],s2=new float[256],t2=new float[256]; public short pt;
  public JFont(string name){ var d=JM.Raw("fonts/"+name+".fontdat"); img=JM.Load("fonts/"+name);
    for(int i=0;i<256;i++){ int o=i*28; gw[i]=BitConverter.ToInt16(d,o); gh[i]=BitConverter.ToInt16(d,o+2); adv[i]=BitConverter.ToInt16(d,o+4); off[i]=BitConverter.ToInt16(d,o+6); bl[i]=BitConverter.ToInt32(d,o+8); s1[i]=BitConverter.ToSingle(d,o+12); t1[i]=BitConverter.ToSingle(d,o+16); s2[i]=BitConverter.ToSingle(d,o+20); t2[i]=BitConverter.ToSingle(d,o+24); }
    pt=BitConverter.ToInt16(d,256*28); }
  public float Width(string t,float sc){ float w=0; foreach(char c in t) w+=adv[c&255]*sc; return w; }
  public void Text(Graphics g,float x,float y,string t,float sc,Color col,float alpha,bool shadow){
    if(shadow) Text(g,x+Math.Max(2,pt*sc*.08f),y+Math.Max(2,pt*sc*.08f),t,sc,Color.FromArgb(20,20,20),alpha,false);
    var cm=new ColorMatrix(new float[][]{ new float[]{col.R/255f,0,0,0,0}, new float[]{0,col.G/255f,0,0,0}, new float[]{0,0,col.B/255f,0,0}, new float[]{0,0,0,alpha,0}, new float[]{0,0,0,0,1}});
    var ia=new ImageAttributes(); ia.SetColorMatrix(cm); float fy0=y+pt*sc; int W=img.Width,H=img.Height;
    foreach(char ch in t){ int c=ch&255; if(gw[c]>0&&gh[c]>0){ var src=new Rectangle((int)Math.Round(s1[c]*W),(int)Math.Round(t1[c]*H),(int)Math.Round((s2[c]-s1[c])*W),(int)Math.Round((t2[c]-t1[c])*H)); var dst=new Rectangle((int)Math.Round(x+off[c]*sc),(int)Math.Round(fy0-bl[c]*sc),(int)Math.Round(gw[c]*sc),(int)Math.Round(gh[c]*sc)); g.DrawImage(img,dst,src.X,src.Y,src.Width,src.Height,GraphicsUnit.Pixel,ia);} x+=adv[c]*sc; }
  }
}
'@
[JM]::Open($Base)
$ergo=New-Object JFont 'ergoec'; $hope=New-Object JFont 'anewhope'
$GOLD=[Drawing.Color]::FromArgb(245,197,66); $RED=[Drawing.Color]::FromArgb(255,40,40); $GREEN=[Drawing.Color]::FromArgb(60,220,90); $WHITE=[Drawing.Color]::FromArgb(235,235,235); $YEL=[Drawing.Color]::FromArgb(255,255,0)
$icLives=[JM]::Tint([JM]::Load('gfx/menus/dp_arrow_ron'),$RED,$true)
$icFrags=[JM]::Tint([JM]::Load('gfx/menus/scrollbar_thumb'),$GREEN,$true)
$icMoney=[JM]::Tint([JM]::Load('gfx/menus/mission_loc_but_off'),$GOLD,$true)
$W=1920;$H=1080;$S=$H/480
function New-Canvas($shot){ $bmp=New-Object Drawing.Bitmap $W,$H; $g=[Drawing.Graphics]::FromImage($bmp); $g.InterpolationMode='HighQualityBicubic'; $src=[Drawing.Image]::FromFile($shot); $g.DrawImage($src,0,0,$W,$H); $src.Dispose(); $g.FillRectangle([Drawing.Brushes]::Black,0,0,260,14); return @($bmp,$g) }
function Write-Center($g,$f,$text,$y,$pt,$col,$alpha=1.0){ $sc=$pt*$S/$f.pt; $x=($W-$f.Width($text,$sc))/2; $f.Text($g,$x,$y,$text,$sc,$col,$alpha,$true) }
function Write-Label($g,$x,$y,$text,$col){ $fn=New-Object Drawing.Font('Segoe UI',17,[Drawing.FontStyle]::Bold); $sz=$g.MeasureString($text,$fn); $br=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(200,0,0,0)); $g.FillRectangle($br,$x-8,$y-4,$sz.Width+16,$sz.Height+8); $pen=New-Object Drawing.Pen $col,2; $g.DrawRectangle($pen,$x-8,$y-4,$sz.Width+16,$sz.Height+8); $g.DrawString($text,$fn,(New-Object Drawing.SolidBrush $col),$x,$y) }
function Draw-Icon($g,$im,$x,$y,$size,$alpha=1.0){ $k=$size/[Math]::Max($im.Width,$im.Height); [JM]::Draw($g,$im,$x,$y+($size-$im.Height*$k)/2,$im.Width*$k,$im.Height*$k,$alpha) }
$NEW=[Drawing.Color]::FromArgb(255,120,230); $OG=[Drawing.Color]::FromArgb(120,210,255)

# Kill pop-up timeline, 4 frames: credits number with "+X" under it;
# at 0.75 s "+X" goes and the number updates; 1 s later it fades out.
$STEPS=@(@{t='0.00 s: kill';n='1,250';p='+5';a=1.0},@{t='0.75 s: +5 gone, number updates';n='1,255';p='';a=1.0},@{t='1.75 s: fading out';n='1,255';p='';a=0.4},@{t='2.00 s: gone';n='';p='';a=0})
function Save-Strip($name,$title,$frames){ # $frames = array of bitmaps
  $fw=($W-100)/4; $fh=$fw*$frames[0].Height/$frames[0].Width; $st=New-Object Drawing.Bitmap $W,([int]($fh+120)); $gs=[Drawing.Graphics]::FromImage($st); $gs.Clear([Drawing.Color]::FromArgb(18,18,18)); $gs.InterpolationMode='HighQualityBicubic'
  $gs.DrawString($title,(New-Object Drawing.Font('Segoe UI',18,[Drawing.FontStyle]::Bold)),(New-Object Drawing.SolidBrush $NEW),20,12)
  for($i=0;$i -lt 4;$i++){ $x=20+$i*($fw+20); $gs.DrawImage($frames[$i],$x,95,$fw,$fh); $gs.DrawString($STEPS[$i].t,(New-Object Drawing.Font('Segoe UI',14,[Drawing.FontStyle]::Bold)),[Drawing.Brushes]::White,$x,58) }
  $st.Save("$Out\$name"); $gs.Dispose() }

# 1. SP mission: kill pop-up (level-script text, centre of screen)
$fr=@(); foreach($st in $STEPS){ $c=New-Canvas "$Shots\mission.jpg"; $g=$c[1]
  if($st.n){ Write-Center $g $ergo $st.n (120*$S) 30 $GOLD $st.a }
  if($st.p){ Write-Center $g $ergo $st.p (158*$S) 24 $YEL $st.a }
  $cr=$c[0].Clone((New-Object Drawing.Rectangle(560,180,800,400)),$c[0].PixelFormat); $fr+=$cr; $g.Dispose() }
Save-Strip 'A1_SP_mission_kill_popup.png' 'SINGLE PLAYER MISSION: kill pop-up (level-script text in the middle of the screen; no icons in single player)' $fr

# 2. SP duel arena: wave/kills/lives text
$c=New-Canvas "$Shots\duel.jpg"; $g=$c[1]
Write-Center $g $hope 'WAVE 2' (60*$S) 30 $GOLD
Write-Center $g $ergo 'Kills 6 / 15     Lives 2' (98*$S) 16 $WHITE
Write-Label $g 40 40 'SINGLE PLAYER DUEL ARENA: wave banner + kills and lives as text (shows on each kill / death / new wave)' $NEW
$c[0].Save("$Out\A2_SP_duel_wave_text.png"); $g.Dispose()

# 3. SP death -> respawn sequence (3 panels)
$strip=New-Object Drawing.Bitmap $W,440; $gs=[Drawing.Graphics]::FromImage($strip); $gs.Clear([Drawing.Color]::FromArgb(18,18,18)); $gs.InterpolationMode='HighQualityBicubic'
$pw=($W-80)/3; $ph=$pw*9/16
$titles=@('1. Fade out to black (about 1 s)','2. One second: lives left + Respawning...','3. Fade back in, a few rooms back, no enemies near')
for($i=0;$i -lt 3;$i++){
  $p=New-Object Drawing.Bitmap $W,$H; $gp=[Drawing.Graphics]::FromImage($p); $src=[Drawing.Image]::FromFile($(if($i -eq 2){"$Shots\respawn.jpg"}else{"$Shots\duel.jpg"})); $gp.DrawImage($src,0,0,$W,$H); $src.Dispose(); $gp.FillRectangle([Drawing.Brushes]::Black,0,0,260,14)
  if($i -eq 0){ $gp.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(170,0,0,0))),0,0,$W,$H) }
  if($i -eq 1){ $gp.Clear([Drawing.Color]::Black); Write-Center $gp $hope '2 LIVES LEFT' (180*$S) 30 $RED; Write-Center $gp $ergo 'Respawning...' (240*$S) 16 $WHITE }
  if($i -eq 2){ $gp.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(80,0,0,0))),0,0,$W,$H) }
  $x=20+$i*($pw+20); $gs.DrawImage($p,$x,70,$pw,$ph); $gp.Dispose(); $p.Dispose()
  $gs.DrawString($titles[$i],(New-Object Drawing.Font('Segoe UI',16,[Drawing.FontStyle]::Bold)),[Drawing.Brushes]::White,$x,25)
}
$strip.Save("$Out\A3_SP_death_respawn.png"); $gs.Dispose()

# 4. MP free arena: icon counters top-left (QVM)
$IX=14*$S; $BIG=32*$S; $LIFE=16*$S; $TS=3.8*0.55*$S*12/$ergo.pt
$fr=@(); foreach($st in $STEPS){ $c=New-Canvas "$Shots\arena.jpg"; $g=$c[1]
  Draw-Icon $g $icFrags $IX (12*$S) $BIG; $ergo.Text($g,$IX+$BIG+8*$S,16*$S,'7 / 20',$TS,$GREEN,1,$true)
  for($i=0;$i -lt 5;$i++){ Draw-Icon $g $icLives ($IX+$i*($LIFE+4*$S)) (52*$S) $LIFE $(if($i -ge 4){0.25}else{1}) }
  if($st.n){ $a=$st.a; $ergo.Text($g,$IX,76*$S,'CREDITS',$TS*0.6,$YEL,$a,$true); Draw-Icon $g $icMoney $IX (88*$S) $BIG $a; $ergo.Text($g,$IX+$BIG+8*$S,92*$S,$st.n,$TS,$GOLD,$a,$true) }
  if($st.p){ $ergo.Text($g,$IX+$BIG+8*$S,118*$S,$st.p,$TS,$YEL,$st.a,$true) }
  $cr=$c[0].Clone((New-Object Drawing.Rectangle(0,0,800,600)),$c[0].PixelFormat); $fr+=$cr; $g.Dispose() }
Save-Strip 'A4_MP_free_arena_counters.png' 'MULTIPLAYER FREE ARENA (our own QVM rules): kills / target, lives (lost = dim), credits pop-up on a kill' $fr

# 5. Launcher portrait main menu (v2): textured background + particles,
#    framed stats (KILLS / WINS), CREDITS, choices above modes, two button styles
$LW=600;$LH=1000; $m=New-Object Drawing.Bitmap $LW,$LH; $gm=[Drawing.Graphics]::FromImage($m); $gm.InterpolationMode='HighQualityBicubic'; $gm.SmoothingMode='AntiAlias'
$gm.DrawImage([JM]::Load('gfx/menus/main_background'),-200,0,1000,1000)
$sf=[JM]::Load('gfx/menus/star_field'); [JM]::Draw($gm,$sf,0,0,2000,1000,0.55)
$gm.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(120,0,0,10))),0,0,$LW,$LH)
[JM]::Draw($gm,[JM]::Load('gfx/menus/main_ring'),-120,560,840,840,0.35)
$rnd=New-Object Random 7
for($i=0;$i -lt 70;$i++){ $x=$rnd.Next($LW); $y=$rnd.Next($LH); $r=1+$rnd.NextDouble()*3; $col=$(if($rnd.Next(3) -eq 0){$GOLD}else{[Drawing.Color]::FromArgb(140,190,255)})
  foreach($k in 4,2,1){ $br=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb([int](60/$k),$col)); $gm.FillEllipse($br,[float]($x-$r*$k),[float]($y-$r*$k),[float]($r*$k*2),[float]($r*$k*2)) } }
function Write-CenterL($f,$text,$y,$px,$col,$a=1){ $sc=$px/$f.pt; $f.Text($gm,($LW-$f.Width($text,$sc))/2,$y,$text,$sc,$col,$a,$true) }
function Draw-Frame($x,$y,$w,$h,$fill,$border,$bw,$fa){ [JM]::Draw($gm,$fill,$x,$y,$w,$h,$fa); $pen=New-Object Drawing.Pen $border,$bw; $gm.DrawRectangle($pen,$x,$y,$w,$h); $pen2=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(60,$border)),($bw+6); $gm.DrawRectangle($pen2,$x-3,$y-3,$w+6,$h+6) }
$btnBig=[JM]::Load('gfx/menus/menu_buttonback2'); $btnSmall=[JM]::Load('gfx/menus/menu_box_dark'); $BLUE=[Drawing.Color]::FromArgb(120,150,255); $GREY=[Drawing.Color]::FromArgb(185,185,195)
Write-CenterL $hope 'JEDI MILLENNIUM' 28 46 $GOLD
# stats frame with trophy-like gold star (from the game's own hex pattern art)
$hx=[JM]::Load('gfx/menus/hex_pattern_2_gold'); $star=[JM]::Tint($hx.Clone((New-Object Drawing.Rectangle(48,28,36,34)),$hx.PixelFormat),$GOLD,$true)
Draw-Frame 30 100 540 140 $btnSmall $GOLD 2 0.9
Draw-Icon $gm $star 48 128 84
$sc=20/$ergo.pt
$ergo.Text($gm,150,118,'KILLS',$sc*1.1,$YEL,1,$true); $ergo.Text($gm,240,121,'Force users 214   Soldiers 931',$sc*0.9,$WHITE,1,$true); $ergo.Text($gm,240,148,'Droids 57',$sc*0.9,$WHITE,1,$true)
$gm.DrawLine((New-Object Drawing.Pen ([Drawing.Color]::FromArgb(110,$GOLD)),1),150,180,550,180)
$ergo.Text($gm,150,192,'WINS',$sc*1.1,$YEL,1,$true); $ergo.Text($gm,240,195,'Missions 12   Arenas 8',$sc*0.9,$WHITE,1,$true)
# credits
Write-CenterL $ergo 'CREDITS' 258 20 $YEL
Draw-Icon $gm $icMoney 205 286 44; $ergo.Text($gm,260,286,'1,250',36/$ergo.pt,$GOLD,1,$true)
# RESET (stats) small button in the stats frame corner, like UT Millenium
$RED2=[Drawing.Color]::FromArgb(220,90,90)
function Small-Btn($x,$y,$w,$h,$t,$col){ Draw-Frame $x $y $w $h $btnSmall $col 1 0.95; $sc3=($h*0.5)/$hope.pt; $hope.Text($gm,$x+($w-$hope.Width($t,$sc3))/2,$y+$h*0.2,$t,$sc3,$col,1,$true) }
Small-Btn 478 212 80 22 'RESET' $RED2
# difficulty (saber icons, count = level) + enemies (MP team flag)
$sab=[JM]::Load('gfx/hud/w_icon_lightsaber'); $flag=[JM]::Load('gfx/hud/mpi_rflag')
Draw-Frame 30 350 260 80 $btnSmall $BLUE 1 0.9; $ergo.Text($gm,44,354,'DIFFICULTY',14/$ergo.pt,$GREY,1,$true); $ergo.Text($gm,44,380,'<  Jedi  >',22/$ergo.pt,$WHITE,1,$true)
for($i=0;$i -lt 2;$i++){ Draw-Icon $gm $sab (180+$i*26) 362 56 }
Draw-Frame 310 350 260 80 $btnSmall $BLUE 1 0.9; $ergo.Text($gm,324,354,'ENEMIES',14/$ergo.pt,$GREY,1,$true); $ergo.Text($gm,324,380,'<  Sith  >',22/$ergo.pt,$WHITE,1,$true)
Draw-Icon $gm $flag 488 356 68
# shop, then character + settings (gold), then the game modes
Draw-Frame 140 450 320 58 $btnBig $GOLD 3 1; Write-CenterL $hope 'SHOP' 461 34 $GOLD
foreach($o in @(@{x=60;t='CHARACTER'},@{x=310;t='SETTINGS'})){ Draw-Frame $o.x 522 230 50 $btnBig $GOLD 2 1; $sc2=26/$hope.pt; $hope.Text($gm,$o.x+(230-$hope.Width($o.t,$sc2))/2,532,$o.t,$sc2,$GOLD,1,$true) }
$y=596; foreach($b in 'MISSION','FREE ARENA','DUEL ARENA'){ Draw-Frame 60 $y 480 66 $btnBig $GOLD 2 1; Write-CenterL $hope $b ($y+14) 36 $WHITE; $y+=80 }
# less important: tutorial + credits, then small EXIT
foreach($o in @(@{x=60;t='TUTORIAL'},@{x=310;t='CREDITS'})){ Draw-Frame $o.x 846 230 46 $btnSmall $BLUE 1 0.85; $sc2=22/$hope.pt; $hope.Text($gm,$o.x+(230-$hope.Width($o.t,$sc2))/2,856,$o.t,$sc2,$GREY,1,$true) }
Small-Btn 440 930 100 30 'EXIT' $GREY
$m.Save("$Out\A5_launcher_main_menu.png"); $gm.Dispose()
'done'







