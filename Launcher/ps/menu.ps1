# Jedi Millenium main menu (portrait window). Runs as "Jedi Millenium Data\Mod\menu.txt"
# through iex, so no new program file is needed (Smart App Control friendly).
# Pictures, fonts and sounds are read from the player's own Jedi Academy install.
# Env: JM_DATA (data folder), JM_GAME (private game folder), JM_JA (Jedi Academy GameData).
$ErrorActionPreference = 'Stop'
$DATA = $env:JM_DATA; $GAME = $env:JM_GAME; $JA = $env:JM_JA
$LOG = Join-Path $DATA 'launcher.log'
function Write-Log($t) { Add-Content -LiteralPath $LOG -Value ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $t) }
try {
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.IO.Compression, System.IO.Compression.FileSystem, PresentationCore
Add-Type -ReferencedAssemblies System.Drawing, System.Windows.Forms, System.IO.Compression, System.IO.Compression.FileSystem -TypeDefinition @'
using System; using System.IO; using System.IO.Compression; using System.Drawing; using System.Drawing.Imaging; using System.Collections.Generic; using System.Windows.Forms;
public static class JM {
  static Dictionary<string,ZipArchiveEntry> idx = new Dictionary<string,ZipArchiveEntry>();
  [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  public static void Open(string baseDir){ foreach(var f in Directory.GetFiles(baseDir,"assets*.pk3")){ var z=ZipFile.OpenRead(f); foreach(var e in z.Entries) idx[e.FullName.ToLower()]=e; } }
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
public class JMForm : Form { public JMForm(){ DoubleBuffered=true; SetStyle(ControlStyles.AllPaintingInWmPaint|ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer,true); } }
'@
[void][JM]::SetProcessDPIAware()
[JM]::Open((Join-Path $JA 'base'))
} catch { Write-Log ("menu start failed: " + $_); [System.Windows.Forms.MessageBox]::Show("Jedi Millenium couldn't start its menu.`n`n$_", 'Jedi Millenium') | Out-Null; exit 1 }

# ---------------------------------------------------------------- stats
$STATS = Join-Path $DATA 'stats.txt'
$st = @{ credits = 0; k_force = 0; k_soldier = 0; k_droid = 0; w_mission = 0; w_arena = 0; diff = 1; enemy = 'Sith'; weapons = 0; force = '' }
if (Test-Path -LiteralPath $STATS) { foreach ($l in Get-Content -LiteralPath $STATS) { $kv = $l.Split('=', 2); if ($kv.Count -eq 2) { $st[$kv[0]] = $kv[1] } } }
foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'diff', 'weapons') { $st[$k] = [int]$st[$k] }
function Save-Stats { Set-Content -LiteralPath $STATS -Value ($st.Keys | Sort-Object | ForEach-Object { "$_=$($st[$_])" }) -Encoding ASCII }

# ---------------------------------------------------------------- art and sounds (from the player's install)
$ergo = New-Object JFont 'ergoec'; $hope = New-Object JFont 'anewhope'
$C = [Drawing.Color]
$GOLD = $C::FromArgb(245, 197, 66); $YEL = $C::FromArgb(255, 255, 0); $WHITE = $C::FromArgb(235, 235, 235)
$GREY = $C::FromArgb(185, 185, 195); $BLUE = $C::FromArgb(120, 150, 255); $RED2 = $C::FromArgb(220, 90, 90)
$img = @{
    bg = [JM]::Load('gfx/menus/main_background'); stars = [JM]::Load('gfx/menus/star_field'); ring = [JM]::Load('gfx/menus/main_ring')
    big = [JM]::Load('gfx/menus/menu_buttonback2'); small = [JM]::Load('gfx/menus/menu_box_dark')
    money = [JM]::Tint([JM]::Load('gfx/menus/mission_loc_but_off'), $GOLD, $true)
    saber = [JM]::Load('gfx/hud/w_icon_lightsaber'); sith = [JM]::Load('gfx/hud/mpi_rflag'); rep = [JM]::Load('gfx/hud/mpi_bflag')
}
$hx = [JM]::Load('gfx/menus/hex_pattern_2_gold'); $img.star = [JM]::Tint($hx.Clone((New-Object Drawing.Rectangle(48, 28, 36, 34)), $hx.PixelFormat), $GOLD, $true)
$CACHE = Join-Path $DATA 'Cache'; if (-not (Test-Path -LiteralPath $CACHE)) { New-Item -ItemType Directory -Path $CACHE | Out-Null }
function Get-Cached($p) { $f = Join-Path $CACHE ($p -replace '/', '_'); if (-not (Test-Path -LiteralPath $f)) { [IO.File]::WriteAllBytes($f, [JM]::Raw($p)) }; $f }
# the game names these .wav in its menus but ships them as .mp3
function New-Sound($p, $vol) { $m = New-Object System.Windows.Media.MediaPlayer; try { $m.Open([Uri](Get-Cached $p)); $m.Volume = $vol } catch { Write-Log "no sound $p : $_" }; $m | Add-Member -MemberType ScriptMethod -Name Fire -Value { $this.Stop(); $this.Position = [TimeSpan]::Zero; $this.Play() } -PassThru }
$sndClick = New-Sound 'sound/interface/button1.mp3' 0.8
$sndHover = New-Sound 'sound/interface/menuroam.mp3' 0.5
$music = New-Object System.Windows.Media.MediaPlayer
try { $music.Open([Uri](Get-Cached 'music/t2_dpred/impbaseb_action.mp3')); $music.Volume = 0.35; $music.Play() } catch { Write-Log "no music: $_" }

# ---------------------------------------------------------------- layout (600 x 1000 design units)
$LW = 600; $LH = 1000
$DIFFS = @('Padawan', 'Jedi', 'Jedi Knight', 'Jedi Master')
$MISSIONS = @('t1_fatal', 't1_inter', 't1_rail', 't1_sour', 't1_surprise', 't2_dpred', 't2_rancor', 't2_rogue', 't2_wedge',
    't3_byss', 't3_hevil', 't3_rift', 't3_stamp', 'hoth2', 'hoth3', 'vjun1', 'vjun2', 'vjun3', 'taspir1', 'kor1', 'kor2')
$FFA = @('mp/ffa1', 'mp/ffa2', 'mp/ffa3', 'mp/ffa4', 'mp/ffa5')
$DUEL = 1..10 | ForEach-Object { "mp/duel$_" }
# exact names from the game's botfiles/bots.txt (all multiplayer bots)
$BOTS = @{ Sith = @('Reborn', 'New Reborn', 'Reborn Master', 'Reborn Twin', 'Tavion', 'Desann', 'Alora', 'Cultist', 'Shadowtrooper'); Republic = @('Jedi', 'Jedi Trainer', 'Kyle Katarn', 'Luke Skywalker', 'Rosh Penin', 'Jan Ors', 'Morgan Katarn') }
$buttons = @(
    @{ id = 'reset'; r = @(478, 212, 80, 22) }, @{ id = 'diff'; r = @(30, 350, 260, 80) }, @{ id = 'enemy'; r = @(310, 350, 260, 80) },
    @{ id = 'shop'; r = @(140, 450, 320, 58) }, @{ id = 'character'; r = @(60, 522, 230, 50) }, @{ id = 'settings'; r = @(310, 522, 230, 50) },
    @{ id = 'mission'; r = @(60, 596, 480, 66) }, @{ id = 'ffa'; r = @(60, 676, 480, 66) }, @{ id = 'duel'; r = @(60, 756, 480, 66) },
    @{ id = 'tutorial'; r = @(60, 846, 230, 46) }, @{ id = 'credits'; r = @(310, 846, 230, 46) }, @{ id = 'exit'; r = @(440, 930, 100, 30) })
$script:hover = $null; $script:note = $null; $script:noteUntil = [datetime]::MinValue; $script:run = $null

function Write-Center($g, $f, $text, $y, $px, $col, $a = 1) { $sc = $px / $f.pt; $f.Text($g, ($LW - $f.Width($text, $sc)) / 2, $y, $text, $sc, $col, $a, $true) }
function Draw-Icon($g, $im, $x, $y, $size, $a = 1.0) { $k = $size / [Math]::Max($im.Width, $im.Height); [JM]::Draw($g, $im, $x, $y + ($size - $im.Height * $k) / 2, $im.Width * $k, $im.Height * $k, $a) }
function Draw-Frame($g, $x, $y, $w, $h, $fill, $border, $bw, $fa) {
    [JM]::Draw($g, $fill, $x, $y, $w, $h, $fa)
    $g.DrawRectangle((New-Object Drawing.Pen $border, $bw), $x, $y, $w, $h)
    $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(60, $border)), ($bw + 6)), $x - 3, $y - 3, $w + 6, $h + 6)
}
function Draw-Label($g, $f, $x, $y, $w, $text, $px, $col) { $sc = $px / $f.pt; $f.Text($g, $x + ($w - $f.Width($text, $sc)) / 2, $y, $text, $sc, $col, 1, $true) }

# static part, rebuilt when something changes
function Build-Menu {
    $b = New-Object Drawing.Bitmap $LW, $LH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, -200, 0, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(120, 0, 0, 10))), 0, 0, $LW, $LH)
    [JM]::Draw($g, $img.ring, -120, 560, 840, 840, 0.35)
    Write-Center $g $hope 'JEDI MILLENIUM' 28 46 $GOLD
    # stats
    Draw-Frame $g 30 100 540 140 $img.small $GOLD 2 0.9
    Draw-Icon $g $img.star 48 128 84
    $sc = 20 / $ergo.pt
    $ergo.Text($g, 150, 118, 'KILLS', $sc * 1.1, $YEL, 1, $true)
    $ergo.Text($g, 240, 121, ("Force users {0}   Soldiers {1}" -f $st.k_force, $st.k_soldier), $sc * 0.9, $WHITE, 1, $true)
    $ergo.Text($g, 240, 148, ("Droids {0}" -f $st.k_droid), $sc * 0.9, $WHITE, 1, $true)
    $g.DrawLine((New-Object Drawing.Pen ($C::FromArgb(110, $GOLD)), 1), 150, 180, 550, 180)
    $ergo.Text($g, 150, 192, 'WINS', $sc * 1.1, $YEL, 1, $true)
    $ergo.Text($g, 240, 195, ("Missions {0}   Arenas {1}" -f $st.w_mission, $st.w_arena), $sc * 0.9, $WHITE, 1, $true)
    Draw-Frame $g 478 212 80 22 $img.small $RED2 1 0.95; Draw-Label $g $hope 478 216 80 'RESET' 11 $RED2
    # credits
    Write-Center $g $ergo 'CREDITS' 258 20 $YEL
    $txt = '{0:N0}' -f $st.credits; $w = 44 + 12 + $ergo.Width($txt, 36 / $ergo.pt); $x0 = ($LW - $w) / 2
    Draw-Icon $g $img.money $x0 286 44; $ergo.Text($g, $x0 + 56, 286, $txt, 36 / $ergo.pt, $GOLD, 1, $true)
    # difficulty + enemies
    Draw-Frame $g 30 350 260 80 $img.small $BLUE 1 0.9; $ergo.Text($g, 44, 354, 'DIFFICULTY', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 44, 384, $DIFFS[$st.diff], 20 / $ergo.pt, $WHITE, 1, $true)
    for ($i = 0; $i -le $st.diff; $i++) { Draw-Icon $g $img.saber (196 + $i * 20) 362 56 }
    Draw-Frame $g 310 350 260 80 $img.small $BLUE 1 0.9; $ergo.Text($g, 324, 354, 'ENEMIES', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 324, 384, $st.enemy, 20 / $ergo.pt, $WHITE, 1, $true)
    Draw-Icon $g $(if ($st.enemy -eq 'Sith') { $img.sith } else { $img.rep }) 488 356 68
    # buttons
    Draw-Frame $g 140 450 320 58 $img.big $GOLD 3 1; Write-Center $g $hope 'SHOP' 461 34 $GOLD
    Draw-Frame $g 60 522 230 50 $img.big $GOLD 2 1; Draw-Label $g $hope 60 532 230 'CHARACTER' 26 $GOLD
    Draw-Frame $g 310 522 230 50 $img.big $GOLD 2 1; Draw-Label $g $hope 310 532 230 'SETTINGS' 26 $GOLD
    $y = 596; foreach ($t in 'MISSION', 'FREE ARENA', 'DUEL ARENA') { Draw-Frame $g 60 $y 480 66 $img.big $GOLD 2 1; Write-Center $g $hope $t ($y + 14) 36 $WHITE; $y += 80 }
    Draw-Frame $g 60 846 230 46 $img.small $BLUE 1 0.85; Draw-Label $g $hope 60 856 230 'TUTORIAL' 22 $GREY
    Draw-Frame $g 310 846 230 46 $img.small $BLUE 1 0.85; Draw-Label $g $hope 310 856 230 'CREDITS' 22 $GREY
    Draw-Frame $g 440 930 100 30 $img.small $GREY 1 0.95; Draw-Label $g $hope 440 936 100 'EXIT' 15 $GREY
    $g.Dispose(); $b
}
$script:menuBmp = Build-Menu

# drifting particles (drawn by code)
$rnd = New-Object Random
$parts = for ($i = 0; $i -lt 60; $i++) { @{ x = $rnd.NextDouble() * $LW; y = $rnd.NextDouble() * $LH; v = 0.15 + $rnd.NextDouble() * 0.45; r = 1 + $rnd.NextDouble() * 2.5; p = $rnd.NextDouble() * 6.28; gold = ($rnd.Next(3) -eq 0) } }

# ---------------------------------------------------------------- window
$wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$Z = [Math]::Min(1.0, ($wa.Height - 60) / $LH)
$form = New-Object JMForm
$form.Text = 'Jedi Millenium'; $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object Drawing.Size ([int]($LW * $Z)), ([int]($LH * $Z)); $form.BackColor = 'Black'
# started hidden (no console): Windows hides the first window too, so show it again
$form.Add_Shown({ [void][JM]::ShowWindow($form.Handle, 5); $form.Activate() })
try { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon((Join-Path $GAME 'jasp.exe')) } catch {}
$form.Add_Paint({
        $g = $_.Graphics; $g.ScaleTransform($Z, $Z); $g.InterpolationMode = 'Bilinear'
        $g.DrawImageUnscaled($script:menuBmp, 0, 0)
        $t = [Environment]::TickCount / 1000.0
        foreach ($p in $parts) {
            $a = 0.55 + 0.45 * [Math]::Sin($t * 2 + $p.p); $col = $(if ($p.gold) { $GOLD } else { $C::FromArgb(140, 190, 255) })
            foreach ($k in 4, 2, 1) { $g.FillEllipse((New-Object Drawing.SolidBrush ($C::FromArgb([int](60 / $k * $a), $col))), [float]($p.x - $p.r * $k), [float]($p.y - $p.r * $k), [float]($p.r * $k * 2), [float]($p.r * $k * 2)) }
        }
        if ($script:hover) { $r = $script:hover.r; $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(200, 255, 255, 255)), 2), $r[0] - 2, $r[1] - 2, $r[2] + 4, $r[3] + 4) }
        if ($script:note -and [datetime]::Now -lt $script:noteUntil) {
            $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(225, 0, 0, 0))), 0, 380, $LW, 240)
            $g.DrawLine((New-Object Drawing.Pen $GOLD, 2), 0, 380, $LW, 380); $g.DrawLine((New-Object Drawing.Pen $GOLD, 2), 0, 620, $LW, 620)
            $y = 400; foreach ($ln in $script:note) { Write-Center $g $ln.f $ln.t $y $ln.px $ln.c; $y += $ln.px + 18 }
        }
    })
function Find-Button($e) { $x = $e.X / $Z; $y = $e.Y / $Z; foreach ($b in $buttons) { $r = $b.r; if ($x -ge $r[0] -and $x -le $r[0] + $r[2] -and $y -ge $r[1] -and $y -le $r[1] + $r[3]) { return $b } }; $null }
$form.Add_MouseMove({ $b = Find-Button $_; if ($b -ne $script:hover) { $script:hover = $b; if ($b) { $sndHover.Fire() } } })
function Show-Note($lines, $sec = 4) { $script:note = $lines; $script:noteUntil = [datetime]::Now.AddSeconds($sec) }
function Line($t, $px = 30, $col = $WHITE, $f = $null) { @{ t = $t; px = $px; c = $col; f = $(if ($f) { $f } else { $hope }) } }

# ---------------------------------------------------------------- starting the game
function Get-ScreenSize { $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; @($b.Width, $b.Height) }
function Start-JA($exe, $cfgName, $cfgText, $extra) {
    $s = Get-ScreenSize
    Set-Content -LiteralPath (Join-Path $GAME "base\$cfgName") -Value $cfgText -Encoding ASCII
    foreach ($f in 'base\qconsole.log', 'base\games.log') { $p = Join-Path $GAME $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p } }
    $args = "+set fs_cdpath `"$JA`" +set fs_basepath `"$GAME`" $(if ($exe -eq 'jasp.exe') { "+set r_mode -1 +set r_customwidth $($s[0]) +set r_customheight $($s[1]) +set r_fullscreen 1" } else { '+set r_mode 4 +set r_fullscreen 0' }) $extra +exec $cfgName"
    Write-Log "start $exe $args"
    $env:__COMPAT_LAYER = 'HighDpiAware'
    $p = Start-Process -FilePath (Join-Path $GAME $exe) -WorkingDirectory $GAME -ArgumentList $args -PassThru
    $env:__COMPAT_LAYER = $null
    $p
}
function Start-Mode($mode) {
    $music.Pause()
    $diff = $st.diff; $map = $null
    if ($mode -in 'mission', 'tutorial') {
        $map = $(if ($mode -eq 'tutorial') { 'yavin2' } else { $MISSIONS | Get-Random })
        $char = '+set g_char_model jedi_zf +set g_char_skin_head head_b1 +set g_char_skin_torso torso_b1 +set g_char_skin_legs lower_b1 +set g_saber_color orange +set sex f +set snd jedi_zf'
        $p = Start-JA 'jasp.exe' 'jm_start.cfg' "set logfile 2`r`nset developer 1`r`nmap $map`r`n" "+set g_spskill $diff $char"
    } else {
        $gt = $(if ($mode -eq 'ffa') { 0 } else { 3 }); $map = $(if ($mode -eq 'ffa') { $FFA | Get-Random } else { $DUEL | Get-Random })
        # Free Arena: always crowded, 5 to 7 bots (the map holds 8 players); Duel: 3 waiting in line
        $n = $(if ($mode -eq 'ffa') { Get-Random -Minimum 5 -Maximum 8 } else { 3 }); $skill = $diff + 2   # bot skill 2-5 from Difficulty
        $pool = @($BOTS[$st.enemy] | Get-Random -Count 99); while ($pool.Count -lt $n) { $pool += $BOTS[$st.enemy] | Get-Random }
        $bots = ($pool[0..($n - 1)] | ForEach-Object { "addbot `"$_`" $skill" }) -join "`r`n"
        $sz = Get-ScreenSize
        # multiplayer crashes if it starts in a custom (widescreen) mode, so it starts small and switches after the map is up (tested)
        $cfg = "set logfile 2`r`nset g_log games.log`r`nset g_logSync 1`r`nmap $map`r`nwait 200`r`n$bots`r`nset r_mode -1`r`nset r_customwidth $($sz[0])`r`nset r_customheight $($sz[1])`r`nset r_fullscreen 1`r`nvid_restart`r`nwait 100`r`nteam free`r`n"
        $lim = $(if ($mode -eq 'ffa') { '+set fraglimit 20' } else { '+set fraglimit 1 +set duel_fraglimit 10' })
        # our multiplayer rules (Mod\jm_rules.pk3, built from Rules/): the player keeps owned weapons and powers, bots stay saber-only
        $rules = ''
        $pk = Join-Path $DATA 'Mod\jm_rules.pk3'
        if (Test-Path -LiteralPath $pk) {
            Copy-Item -LiteralPath $pk -Destination (Join-Path $GAME 'base\jm_rules.pk3') -Force
            $rules = "+set vm_game 1 +set sv_pure 0 +set jm_weapons $($st.weapons)"
            if ($st.force) { $rules += " +set jm_force $($st.force)" }   # 18 digits, one level 0-3 per force power
        }
        $p = Start-JA 'jamp.exe' 'jm_start.cfg' $cfg "+set fs_homepath `"$GAME`" +set g_gametype $gt $lim +set timelimit 0 +set g_doWarmup 0 +set g_weaponDisable 524279 +set g_duelWeaponDisable 524279 +set g_spskill $skill +set name Player $rules"
    }
    $script:run = @{ p = $p; mode = $mode; map = $map; seen = 0; done = $false; kills = 0; won = $false; endAt = $null }
    $form.Hide()
}
function Read-New($file) { if (-not (Test-Path -LiteralPath $file)) { return '' }; $fs = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite'); try { if ($fs.Length -le $script:run.seen) { return '' }; $fs.Position = $script:run.seen; $sr = New-Object IO.StreamReader($fs); $t = $sr.ReadToEnd(); $script:run.seen = $fs.Length; $t } finally { $fs.Close() } }
function Watch-Game {
    $gm = $script:run; if (-not $gm) { return }
    if ($gm.mode -in 'ffa', 'duel') {
        $t = Read-New (Join-Path $GAME 'base\games.log')
        foreach ($m in [regex]::Matches($t, 'Kill: (\d+) (\d+) \d+:')) { if ($m.Groups[1].Value -eq '0' -and $m.Groups[2].Value -ne '0') { $gm.kills++ } }
        if (-not $gm.endAt -and $t -match 'Exit: ') {
            $gm.endAt = [datetime]::Now.AddSeconds(5)
            $sc = [regex]::Matches($t, 'score: (-?\d+)\s+ping: \d+\s+client: (\d+)') | ForEach-Object { @{ s = [int]$_.Groups[1].Value; c = $_.Groups[2].Value } }
            if ($sc) { $top = ($sc | Sort-Object { $_.s } -Descending)[0]; $gm.won = ($top.c -eq '0') }
        }
    } else {
        $t = Read-New (Join-Path $GAME 'base\qconsole.log')
        if (-not $gm.endAt -and $gm.mode -eq 'mission' -and $t -match '(?m)(mapname|Server:)\s*academy') { $gm.won = $true; $gm.endAt = [datetime]::Now.AddSeconds(1) }
    }
    if ($gm.endAt -and [datetime]::Now -gt $gm.endAt -and -not $gm.p.HasExited) { $gm.p.Kill() }
    if ($gm.p.HasExited) { End-Game }
}
function End-Game {
    $gm = $script:run; $script:run = $null
    $earn = 0; $lines = @()
    if ($gm.mode -in 'ffa', 'duel') {
        $per = 0; for ($i = 0; $i -lt $gm.kills; $i++) { $per += $rnd.Next(10, 16) }
        $earn += $per; $st.k_force += $gm.kills
        if ($gm.won) { $earn += $(if ($gm.mode -eq 'ffa') { 30 } else { 20 }); $st.w_arena++; $lines += Line 'ARENA CLEARED' 40 $GOLD } else { $lines += Line 'MATCH OVER' 40 $WHITE }
        $lines += Line ("Kills: {0}" -f $gm.kills) 24 $WHITE $ergo
    } elseif ($gm.mode -eq 'mission') {
        if ($gm.won) { $earn += 30; $st.w_mission++; $lines += Line 'MISSION CLEARED' 40 $GOLD } else { $lines += Line 'MISSION OVER' 40 $WHITE }
    }
    if ($earn -gt 0) { $st.credits += $earn; $lines += Line ("+{0} credits" -f $earn) 28 $YEL $ergo }
    Save-Stats; Write-Log ("game over mode={0} map={1} kills={2} won={3} earned={4}" -f $gm.mode, $gm.map, $gm.kills, $gm.won, $earn)
    $script:menuBmp = Build-Menu
    if ($lines) { Show-Note $lines 5 }
    $form.Show(); [void][JM]::ShowWindow($form.Handle, 5); $form.Activate(); $music.Play()
}

$form.Add_MouseClick({
        $ev = $_; $b = Find-Button $ev; if (-not $b) { return }; $sndClick.Fire()
        switch ($b.id) {
            'diff' { $d = $(if ($ev.X / $Z -lt 160) { -1 } else { 1 }); $st.diff = [Math]::Max(0, [Math]::Min(3, $st.diff + $d)); Save-Stats; $script:menuBmp = Build-Menu }
            'enemy' { $st.enemy = $(if ($st.enemy -eq 'Sith') { 'Republic' } else { 'Sith' }); Save-Stats; $script:menuBmp = Build-Menu }
            'reset' {
                $a = [Windows.Forms.MessageBox]::Show("Erase all your stats (kills, wins and credits)? This can't be undone.", 'Reset Stats', 'YesNo', 'Warning')
                if ($a -eq 'Yes') { foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'weapons') { $st[$k] = 0 }; $st.force = ''; Save-Stats; $script:menuBmp = Build-Menu }
            }
            { $_ -in 'mission', 'ffa', 'duel', 'tutorial' } { Start-Mode $b.id }
            { $_ -in 'shop', 'character', 'settings' } { Show-Note @((Line 'COMING SOON' 36 $GOLD), (Line 'This part is not built yet.' 22 $WHITE $ergo)) 3 }
            'credits' { Show-Note @((Line 'JEDI MILLENIUM' 34 $GOLD), (Line 'by Marcin Tomala' 22 $WHITE $ergo), (Line 'Uses your own copy of Star Wars' 18 $GREY $ergo), (Line 'Jedi Knight: Jedi Academy (Raven / LucasArts)' 18 $GREY $ergo)) 6 }
            'exit' { $form.Close() }
        }
    })
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 50
$timer.Add_Tick({
        if ($script:run) { Watch-Game; return }
        foreach ($p in $parts) { $p.y -= $p.v; if ($p.y -lt -10) { $p.y = $LH + 10; $p.x = $rnd.NextDouble() * $LW } }
        if ($music.NaturalDuration.HasTimeSpan -and $music.Position -ge $music.NaturalDuration.TimeSpan) { $music.Position = [TimeSpan]::Zero; $music.Play() }
        $form.Invalidate()
    })
$timer.Start()
Write-Log 'menu up'
[Windows.Forms.Application]::Run($form)
$music.Close()
