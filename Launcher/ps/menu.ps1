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
  public static string[] Entries(string prefix){ var l=new List<string>(); foreach(var k in idx.Keys) if(k.StartsWith(prefix)) l.Add(k); l.Sort(); return l.ToArray(); }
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
    // smooth text: exact (not rounded) glyph places and sizes, good scaling, no bleeding from the next glyph in the font picture
    var ia=new ImageAttributes(); ia.SetColorMatrix(cm); ia.SetWrapMode(System.Drawing.Drawing2D.WrapMode.TileFlipXY); float fy0=y+pt*sc; int W=img.Width,H=img.Height;
    var im0=g.InterpolationMode; var po0=g.PixelOffsetMode; g.InterpolationMode=System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic; g.PixelOffsetMode=System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
    foreach(char ch in t){ int c=ch&255; if(gw[c]>0&&gh[c]>0){ var src=new RectangleF(s1[c]*W,t1[c]*H,(s2[c]-s1[c])*W,(t2[c]-t1[c])*H); float dx=x+off[c]*sc, dy=fy0-bl[c]*sc, dw=gw[c]*sc, dh=gh[c]*sc;
        g.DrawImage(img,new PointF[]{ new PointF(dx,dy), new PointF(dx+dw,dy), new PointF(dx,dy+dh) },src,GraphicsUnit.Pixel,ia);} x+=adv[c]*sc; }
    g.InterpolationMode=im0; g.PixelOffsetMode=po0;
  }
}
public class JMForm : Form { public JMForm(){ DoubleBuffered=true; SetStyle(ControlStyles.AllPaintingInWmPaint|ControlStyles.UserPaint|ControlStyles.OptimizedDoubleBuffer,true); } }
'@
[void][JM]::SetProcessDPIAware()
[JM]::Open((Join-Path $JA 'base'))
} catch { Write-Log ("menu start failed: " + $_); [System.Windows.Forms.MessageBox]::Show("Jedi Millenium couldn't start its menu.`n`n$_", 'Jedi Millenium') | Out-Null; exit 1 }

# ---------------------------------------------------------------- stats
$STATS = Join-Path $DATA 'stats.txt'
$st = @{ credits = 0; k_force = 0; k_soldier = 0; k_droid = 0; w_mission = 0; w_arena = 0; w_duel = 0; diff = 1; enemy = 'Sith'; buy_w = 0; buy_f = ''; ch_model = 'jedi_zf'; ch_head = 'head_b1'; ch_torso = 'torso_b1'; ch_lower = 'lower_b1'; ch_r = 255; ch_g = 255; ch_b = 255; saber_color = 'orange'; saber = 'single_1'; off_m = ''; off_f = ''; off_d = ''; music = 1; windowed = 0; skipcin = 0; realsaber = 0; pool_v = 0 }
if (Test-Path -LiteralPath $STATS) { foreach ($l in Get-Content -LiteralPath $STATS) { $kv = $l.Split('=', 2); if ($kv.Count -eq 2) { $st[$kv[0]] = $kv[1] } } }
foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'w_duel', 'diff', 'buy_w', 'ch_r', 'ch_g', 'ch_b', 'music', 'windowed', 'skipcin', 'realsaber', 'pool_v') { $st[$k] = [int]$st[$k] }
$st.Remove('weapons'); $st.Remove('force')   # old test keys, replaced by the Shop's buy_w / buy_f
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
try { $music.Open([Uri](Get-Cached 'music/t2_dpred/impbaseb_action.mp3')); $music.Volume = 0.35; if ($st.music) { $music.Play() } } catch { Write-Log "no music: $_" }

# ---------------------------------------------------------------- layout (600 x 1000 design units)
$LW = 600; $LH = 1000
$DIFFS = @('Padawan', 'Jedi', 'Jedi Knight', 'Jedi Master')
$MISSIONS = @('t1_fatal', 't1_inter', 't1_rail', 't1_sour', 't1_surprise', 't2_dpred', 't2_rancor', 't2_rogue', 't2_wedge',
    't3_byss', 't3_hevil', 't3_rift', 't3_stamp', 'hoth2', 'hoth3', 'vjun1', 'vjun2', 'vjun3', 'taspir1', 'kor1', 'kor2', 't3_bounty', 't1_danger')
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
    $txt = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N0}', $st.credits); $w = 44 + 12 + $ergo.Width($txt, 36 / $ergo.pt); $x0 = ($LW - $w) / 2
    Draw-Icon $g $img.money $x0 286 44; $ergo.Text($g, $x0 + 56, 286, $txt, 36 / $ergo.pt, $GOLD, 1, $true)
    # difficulty + enemies
    Draw-Frame $g 30 350 260 80 $img.small $BLUE 1 0.9; $ergo.Text($g, 44, 354, 'DIFFICULTY', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 44, 384, $DIFFS[$st.diff], 20 / $ergo.pt, $WHITE, 1, $true)
    for ($i = 0; $i -le $st.diff; $i++) { Draw-Icon $g $img.saber (196 + $i * 20) 362 56 }
    Draw-Frame $g 310 350 260 80 $img.small $BLUE 1 0.9; $ergo.Text($g, 324, 354, 'ENEMIES', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 324, 384, $st.enemy, 20 / $ergo.pt, $WHITE, 1, $true)
    if ($st.enemy -eq 'Random') { Draw-Icon $g $img.sith 466 362 52; Draw-Icon $g $img.rep 512 362 52 } else { Draw-Icon $g $(if ($st.enemy -eq 'Sith') { $img.sith } else { $img.rep }) 488 356 68 }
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

# ---------------------------------------------------------------- shop (4:3 window, 1000 x 750 design units)
# Bought items wait in stats.txt (buy_w = weapon bits, buy_f = one level digit per force power) and are used up
# by the next arena match. Money is taken (or given back) at once and saved straight away.
$SW = 1000; $SH = 750
$GUN_PRICE = 200; $FORCE_STEP = @{ 2 = 200; 3 = 400 }   # level 1 is free; level 2 costs 200, level 3 another 400 (600 in all)
$PISTOL = 1 -shl 4   # WP_BRYAR_PISTOL: the blaster pistol everyone always has
$GUNS = @(
    @{ b = 5; n = 'Blaster Rifle'; i = 'w_icon_blaster' }, @{ b = 6; n = 'Disruptor Rifle'; i = 'w_icon_disruptor' },
    @{ b = 7; n = 'Bowcaster'; i = 'w_icon_bowcaster' }, @{ b = 8; n = 'Heavy Repeater'; i = 'w_icon_repeater' },
    @{ b = 9; n = 'DEMP 2'; i = 'w_icon_demp2' }, @{ b = 10; n = 'Flechette'; i = 'w_icon_flechette' },
    @{ b = 11; n = 'Rocket Launcher'; i = 'w_icon_merrsonn' }, @{ b = 15; n = 'Concussion Rifle'; i = 'w_icon_c_rifle' },
    @{ b = 12; n = 'Thermal Detonators'; i = 'w_icon_thermal' }, @{ b = 13; n = 'Trip Mines'; i = 'w_icon_tripmine' },
    @{ b = 14; n = 'Detonation Packs'; i = 'w_icon_detpack' })
# force power numbers as the game counts them (0 heal ... 17 saber throw)
$POWERS = @(
    @{ p = 0; n = 'Heal'; i = 'new_f_icon_lt_heal' }, @{ p = 9; n = 'Protect'; i = 'new_f_icon_lt_protect' },
    @{ p = 10; n = 'Absorb'; i = 'new_f_icon_lt_absorb' }, @{ p = 5; n = 'Mind Trick'; i = 'new_f_icon_lt_mind_trick' },
    @{ p = 2; n = 'Speed'; i = 'new_f_icon_speed' }, @{ p = 3; n = 'Push'; i = 'new_f_icon_push' },
    @{ p = 4; n = 'Pull'; i = 'new_f_icon_pull' }, @{ p = 14; n = 'Sight'; i = 'new_f_icon_sight' },
    @{ p = 6; n = 'Grip'; i = 'new_f_icon_dk_grip' }, @{ p = 7; n = 'Lightning'; i = 'new_f_icon_dk_l1' },
    @{ p = 13; n = 'Drain'; i = 'new_f_icon_dk_drain' }, @{ p = 8; n = 'Rage'; i = 'new_f_icon_dk_rage' })
# always yours: Force Jump (1) and the three saber skills (15-17) full, the shop powers at level 1, no team powers (11, 12)
$BASE_FORCE = @(1, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 3, 3, 3)
$ALWAYS = @('new_f_icon_jump', 'new_f_icon_saber_attack', 'new_f_icon_saber_defend', 'new_f_icon_saber_throw')
$simg = @{ pistol = [JM]::Load('gfx/hud/w_icon_blaster_pistol') }
foreach ($w in $GUNS) { $simg[$w.i] = [JM]::Load("gfx/hud/$($w.i)") }
foreach ($p in $POWERS) { $simg[$p.i] = [JM]::Load("gfx/mp/$($p.i)") }
foreach ($a in $ALWAYS) { $simg[$a] = [JM]::Load("gfx/mp/$a") }
# level circles from the multiplayer Force menu: grey = not yours, white = always yours, yellow = bought
foreach ($k in 1..3) { $ci = [JM]::Load("gfx/menus/forcecircle$k"); $simg["c$k"] = @{ off = [JM]::Tint($ci, $C::FromArgb(95, 95, 110), $true); base = [JM]::Tint($ci, $WHITE, $true); buy = [JM]::Tint($ci, $YEL, $true) } }

function Get-Bought($p) { if ($st.buy_f.Length -gt $p) { [int][string]$st.buy_f[$p] } else { 0 } }
function Set-Bought($p, $lvl) { $d = ($st.buy_f.PadRight(18, '0')).ToCharArray(); $d[$p] = [char](48 + $lvl); $s = -join $d; $st.buy_f = $(if ($s -match '^0+$') { '' } else { $s }) }
function Get-Level($p) { [Math]::Max($BASE_FORCE[$p], (Get-Bought $p)) }

function Get-ShopButtons {
    $l = @()
    for ($i = 0; $i -lt $GUNS.Count; $i++) { $j = $i + 1; $l += @{ id = "w$i"; r = @((30 + ($j % 2) * 232), (138 + [Math]::Floor($j / 2) * 84), 222, 76) } }
    for ($i = 0; $i -lt $POWERS.Count; $i++) { foreach ($k in 2, 3) { $l += @{ id = "f$i-$k"; r = @((744 + ($k - 1) * 40), (138 + $i * 40), 34, 34) } } }
    $l + @{ id = 'back'; r = @(800, 680, 170, 46) }
}
function Build-Shop {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 0, 0, 10))), 0, 0, $SW, $SH)
    $sc = 1 / $ergo.pt
    $hope.Text($g, 30, 22, 'SHOP', 46 / $hope.pt, $GOLD, 1, $true)    # help, at the top (Marcin)
    $ergo.Text($g, 222, 26, 'Click to buy. Click again to get your money back.', 15 * $sc, $WHITE, 1, $true)
    $ergo.Text($g, 222, 50, 'Weapons and powers you buy are used in your next match: Mission or Arena.', 15 * $sc, $GREY, 1, $true)
    $txt = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N0}', $st.credits); $tw = $ergo.Width($txt, 34 * $sc); Draw-Icon $g $img.money (970 - $tw - 54) 26 42; $ergo.Text($g, 970 - $tw, 28, $txt, 34 * $sc, $GOLD, 1, $true)
    # weapons
    Draw-Frame $g 20 92 474 576 $img.small $BLUE 1 0.85; $ergo.Text($g, 34, 102, 'WEAPONS', 18 * $sc, $YEL, 1, $true)
    $ergo.Text($g, 200, 106, 'full ammo, one match', 13 * $sc, $GREY, 1, $true)
    $tiles = @(@{ x = 30; y = 138; n = 'Blaster Pistol'; im = $simg.pistol; own = 'base' })
    for ($i = 0; $i -lt $GUNS.Count; $i++) { $j = $i + 1; $w = $GUNS[$i]; $tiles += @{ x = 30 + ($j % 2) * 232; y = 138 + [Math]::Floor($j / 2) * 84; n = $w.n; im = $simg[$w.i]; own = $(if ($st.buy_w -band (1 -shl $w.b)) { 'buy' } else { 'no' }) } }
    foreach ($t in $tiles) {
        $col = $(switch ($t.own) { 'buy' { $YEL } 'base' { $WHITE } default { $C::FromArgb(110, 120, 170) } })
        Draw-Frame $g $t.x $t.y 222 76 $img.small $col $(if ($t.own -eq 'buy') { 2 } else { 1 }) 0.9
        Draw-Icon $g $t.im ($t.x + 6) ($t.y + 8) 78 $(if ($t.own -eq 'no') { 0.75 } else { 1 })
        $ergo.Text($g, $t.x + 90, $t.y + 10, $t.n, 15 * $sc, $WHITE, 1, $true)
        if ($t.own -eq 'base') { $ergo.Text($g, $t.x + 90, $t.y + 44, 'Always yours', 14 * $sc, $GREY, 1, $true) }
        else {
            Draw-Icon $g $img.money ($t.x + 90) ($t.y + 42) 22; $ergo.Text($g, $t.x + 116, $t.y + 43, "$GUN_PRICE", 16 * $sc, $GOLD, 1, $true)
            if ($t.own -eq 'buy') { $ergo.Text($g, $t.x + 160, $t.y + 44, 'BOUGHT', 14 * $sc, $YEL, 1, $true) }
        }
    }
    # force powers
    Draw-Frame $g 506 92 474 576 $img.small $BLUE 1 0.85; $ergo.Text($g, 520, 102, 'FORCE POWERS', 18 * $sc, $YEL, 1, $true)
    for ($i = 0; $i -lt $POWERS.Count; $i++) {
        $pw = $POWERS[$i]; $y = 138 + $i * 40; $lv = Get-Level $pw.p; $bought = Get-Bought $pw.p
        Draw-Icon $g $simg[$pw.i] 518 $y 34; $ergo.Text($g, 562, $y + 7, $pw.n, 16 * $sc, $WHITE, 1, $true)
        foreach ($k in 1..3) { $s = $(if ($k -le $BASE_FORCE[$pw.p]) { 'base' } elseif ($k -le $bought) { 'buy' } else { 'off' }); Draw-Icon $g $simg["c$k"][$s] (744 + ($k - 1) * 40) $y 34 }
        if ($lv -lt 3) { Draw-Icon $g $img.money 872 ($y + 6) 22; $ergo.Text($g, 898, $y + 7, "$($FORCE_STEP[$lv + 1])", 16 * $sc, $GOLD, 1, $true) }
        else { $ergo.Text($g, 880, $y + 8, 'FULL', 14 * $sc, $YEL, 1, $true) }
    }
    $y = 138 + $POWERS.Count * 40 + 6; $g.DrawLine((New-Object Drawing.Pen ($C::FromArgb(110, $GOLD)), 1), 520, $y, 966, $y)
    $x = 518; foreach ($a in $ALWAYS) { Draw-Icon $g $simg[$a] $x ($y + 10) 30; $x += 36 }
    $ergo.Text($g, 668, $y + 10, 'Jump and lightsaber skills:', 13 * $sc, $GREY, 1, $true); $ergo.Text($g, 668, $y + 28, 'always full in the arenas', 13 * $sc, $GREY, 1, $true)
    # back

    Draw-Frame $g 800 680 170 46 $img.big $GOLD 2 1; Draw-Label $g $hope 800 690 170 'BACK' 26 $GOLD
    $g.Dispose(); $b
}
function Invoke-ShopClick($id) {
    if ($id -match '^w(\d+)$') {
        $bit = 1 -shl $GUNS[[int]$Matches[1]].b
        if ($st.buy_w -band $bit) { $st.buy_w = $st.buy_w -bxor $bit; $st.credits += $GUN_PRICE }
        elseif ($st.credits -lt $GUN_PRICE) { Show-Note @((Line 'NOT ENOUGH CREDITS' 34 $GOLD), (Line "This costs $GUN_PRICE." 22 $WHITE $ergo)) 2; return }
        else { $st.buy_w = $st.buy_w -bor $bit; $st.credits -= $GUN_PRICE }
    } elseif ($id -match '^f(\d+)-(\d)$') {
        $p = $POWERS[[int]$Matches[1]].p; $k = [int]$Matches[2]; $lv = Get-Level $p
        if ($k -le $lv) { $new = $k - 1; for ($l = $lv; $l -gt [Math]::Max($new, $BASE_FORCE[$p]); $l--) { $st.credits += $FORCE_STEP[$l] } }   # click a lit circle: give back down to the one before it
        else { $cost = 0; for ($l = $lv + 1; $l -le $k; $l++) { $cost += $FORCE_STEP[$l] }; if ($st.credits -lt $cost) { Show-Note @((Line 'NOT ENOUGH CREDITS' 34 $GOLD), (Line "This costs $cost." 22 $WHITE $ergo)) 2; return }; $st.credits -= $cost; $new = $k }
        Set-Bought $p $(if ($new -le $BASE_FORCE[$p]) { 0 } else { $new })
    }
    Save-Stats; $script:shopBmp = Build-Shop
}
# the loadout an arena match gets: what is always yours plus what was bought (then the shop is emptied)
function Use-Purchases {
    $w = $PISTOL -bor $st.buy_w
    $f = -join (0..17 | ForEach-Object { [Math]::Max($BASE_FORCE[$_], (Get-Bought $_)) })
    Write-Log ("arena loadout weapons={0} force={1} (bought weapons={2} force={3})" -f $w, $f, $st.buy_w, $st.buy_f)
    $st.buy_w = 0; $st.buy_f = ''; Save-Stats
    @($w, $f)
}
# a mission gets only what was bought, as single player console commands (they need the game's cheat switch, helpusobi)
# single player knows the weapons by their item names (ext_data/items.dat); keys are our multiplayer weapon numbers
$SP_GUN = @{ 5 = 'weapon_blaster'; 6 = 'weapon_disruptor'; 7 = 'weapon_bowcaster'; 8 = 'weapon_repeater'; 9 = 'weapon_demp2'; 10 = 'weapon_flechette'; 11 = 'weapon_rocket_launcher'; 12 = 'weapon_thermal'; 13 = 'weapon_trip_mine'; 14 = 'weapon_det_pack'; 15 = 'weapon_concussion_rifle' }
$SP_FORCE = @{ 0 = 'setForceHeal'; 2 = 'setForceSpeed'; 3 = 'setForcePush'; 4 = 'setForcePull'; 5 = 'setMindTrick'; 6 = 'setForceGrip'; 7 = 'setForceLightning'; 8 = 'setForceRage'; 9 = 'setForceProtect'; 10 = 'setForceAbsorb'; 13 = 'setForceDrain'; 14 = 'setForceSight' }
# Force levels: the mission's own level stays if it is higher. The game prints each level we ask for
# ("Current forcePush level is 2") into qconsole.log; the menu reads it and writes jm_give.cfg, which the game runs a moment later.
$SP_DESC = @{ 'forceHeal' = 'setForceHeal'; 'forceSpeed' = 'setForceSpeed'; 'forcePush' = 'setForcePush'; 'forcePull' = 'setForcePull'; 'forceMindTrick' = 'setMindTrick'; 'mindTrick' = 'setMindTrick'; 'forceJump' = 'setForceJump'; 'saberOffense' = 'setSaberOffense'; 'saberDefense' = 'setSaberDefense'; 'saberThrow' = 'setSaberThrow'; 'forceGrip' = 'setForceGrip'; 'forceLightning' = 'setForceLightning'; 'forceRage' = 'setForceRage'; 'forceProtect' = 'setForceProtect'; 'forceAbsorb' = 'setForceAbsorb'; 'forceDrain' = 'setForceDrain'; 'forceSight' = 'setForceSight' }
# missions that start you with no weapons (info_player_start NOWEAPON): you keep your lightsaber anyway (Marcin)
$NO_WEAPON_START = @('t2_dpred')
$SP_REPORTS = @('setForceGrip', 'setForceHeal', 'setForceJump', 'setForceLightning', 'setForcePull', 'setForcePush', 'setForceSpeed', 'setMindTrick', 'setSaberDefense', 'setSaberOffense', 'setSaberThrow')   # commands that print "Current ... level is N" when asked (checked in the game program)
function Use-MissionPurchases($map) {
    $give = @(); $ask = @(); $lv = @{}
    if ($NO_WEAPON_START -contains $map) { $give += 'runscript jm_saber' }   # our level script (Mission\scripts): sets the saber the way the game's own scripts do (picking up the saber item crashed the game)
    $gunCmds = @(); foreach ($w in $GUNS) { if ($st.buy_w -band (1 -shl $w.b)) { $gunCmds += "give $($SP_GUN[$w.b])" } }   # picks the weapon up, as if found in the level
    if ($gunCmds) { $give += $gunCmds + 'give ammo' }   # every ammo type filled up
    # DESIGN: lightsaber skills and Force Jump always full, every other power at least level 1 (higher if bought or if the mission gives more),
    # so a mission never lacks a power it needs (a fresh start has the campaign's powers at 0)
    # (the game reports its current level only for these; the others are set only when bought, so a mission's higher level is never lowered blindly)
    foreach ($k in $SP_FORCE.Keys) { $c = $SP_FORCE[$k]; $l = Get-Bought $k; if ($SP_REPORTS -contains $c) { $l = [Math]::Max(1, $l); $ask += $c; $lv[$c] = $l } elseif ($l -gt 0) { $lv[$c] = $l } }
    foreach ($k in 'setForceJump', 'setSaberOffense', 'setSaberDefense', 'setSaberThrow') { $ask += $k; $lv[$k] = 3 }
    Write-Log ("mission loadout: {0}; force {1}" -f ($give -join '; '), (($lv.Keys | ForEach-Object { "$_ $($lv[$_])" }) -join ', '))
    $st.buy_w = 0; $st.buy_f = ''; Save-Stats
    @{ give = $give; ask = $ask; lv = $lv }
}
# jm_give.cfg: the gives plus a bought level wherever it is higher than what the game reported (none reported yet = the bought level)
function Write-GiveCfg($b, $seen) {
    $c = @($b.give); foreach ($k in $b.lv.Keys) { if (-not $seen.ContainsKey($k) -or $seen[$k] -lt $b.lv[$k]) { $c += "$k $($b.lv[$k])" } }
    Set-Content -LiteralPath (Join-Path $GAME 'base\jm_give.cfg') -Value (($c -join "`r`n") + "`r`n") -Encoding ASCII
    $c
}
# ---------------------------------------------------------------- character (4:3): the campaign's character creator parts
# Species, face, torso, legs and skin colour come from the game's own models/players/jedi_*/ files (icons + playerchoice.txt).
$SPECIES = @(
    @{ m = 'jedi_hf'; n = 'Human'; sex = 'f' }, @{ m = 'jedi_hm'; n = 'Human'; sex = 'm' }, @{ m = 'jedi_tf'; n = "Twi'lek"; sex = 'f' },
    @{ m = 'jedi_zf'; n = 'Zabrak'; sex = 'f' }, @{ m = 'jedi_rm'; n = 'Rodian'; sex = 'm' }, @{ m = 'jedi_kdm'; n = 'Kel Dor'; sex = 'm' })
$SABER_COLORS = @(@{ n = 'red'; c = $C::FromArgb(255, 40, 40) }, @{ n = 'orange'; c = $C::FromArgb(255, 140, 20) }, @{ n = 'yellow'; c = $C::FromArgb(255, 235, 40) },
    @{ n = 'green'; c = $C::FromArgb(40, 230, 60) }, @{ n = 'blue'; c = $C::FromArgb(50, 120, 255) }, @{ n = 'purple'; c = $C::FromArgb(190, 60, 255) })
$HILTS = 1..9 | ForEach-Object { "single_$_" }
$charData = @{}
function Get-SpeciesData($m) {
    if ($charData[$m]) { return $charData[$m] }
    $parts = @{ head = @(); torso = @(); lower = @() }
    foreach ($p in 'head', 'torso', 'lower') { foreach ($x in 'a1', 'b1', 'c1', 'd1', 'e1', 'f1') { if ([JM]::Has("models/players/$m/icon_${p}_$x.jpg") -or [JM]::Has("models/players/$m/icon_${p}_$x.png")) { $parts[$p] += "${p}_$x" } } }
    $cols = @(); $pc = [Text.Encoding]::ASCII.GetString([JM]::Raw("models/players/$m/playerchoice.txt"))
    foreach ($mm in [regex]::Matches($pc, '(?s)(\S+)\s*\{\s*setcvar\s+ui_char_color_red\s+(\d+)\s*setcvar\s+ui_char_color_green\s+(\d+)\s*setcvar\s+ui_char_color_blue\s+(\d+)')) { $cols += @{ sh = $mm.Groups[1].Value; r = [int]$mm.Groups[2].Value; g = [int]$mm.Groups[3].Value; b = [int]$mm.Groups[4].Value } }
    # more colours (DECISIONS): white, black and strong hues after the species' own; they tint the textures, so white is as light as the texture
    foreach ($x in @(@(255, 255, 255), @(40, 40, 40), @(255, 40, 40), @(255, 140, 20), @(255, 235, 40), @(60, 220, 60), @(40, 220, 220), @(50, 100, 255), @(170, 60, 255), @(255, 80, 190))) { if (-not ($cols | Where-Object { $_.r -eq $x[0] -and $_.g -eq $x[1] -and $_.b -eq $x[2] })) { $cols += @{ sh = 'extra'; r = $x[0]; g = $x[1]; b = $x[2] } } }
    $icons = @{}; foreach ($p in $parts.Keys) { foreach ($v in $parts[$p]) { $icons[$v] = [JM]::Load("models/players/$m/icon_$v") } }
    $charData[$m] = @{ parts = $parts; cols = $cols; icons = $icons }; $charData[$m]
}
function Get-CharButtons {
    $l = @(); $d = Get-SpeciesData $st.ch_model
    for ($i = 0; $i -lt $SPECIES.Count; $i++) { $l += @{ id = "sp$i"; r = @((30 + $i * 98), 120, 88, 88) } }
    $y = 250; foreach ($p in 'head', 'torso', 'lower') { for ($i = 0; $i -lt $d.parts[$p].Count; $i++) { $l += @{ id = "$p$i"; r = @((30 + $i * 98), $y, 88, 88) } }; $y += 118 }
    for ($i = 0; $i -lt $d.cols.Count; $i++) { $l += @{ id = "col$i"; r = @((30 + ($i % 12) * 50), (612 + [Math]::Floor($i / 12) * 48), 42, 42) } }
    for ($i = 0; $i -lt $SABER_COLORS.Count; $i++) { $l += @{ id = "sc$i"; r = @((670 + $i * 50), 470, 42, 42) } }
    $l += @{ id = 'hiltL'; r = @(670, 560, 44, 44) }, @{ id = 'hiltR'; r = @(926, 560, 44, 44) }, @{ id = 'back'; r = @(800, 680, 170, 46) }
    $l
}
function Build-Char {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 0, 0, 10))), 0, 0, $SW, $SH)
    $sc = 1 / $ergo.pt; $d = Get-SpeciesData $st.ch_model
    $hope.Text($g, 30, 22, 'CHARACTER', 46 / $hope.pt, $GOLD, 1, $true)
    $ergo.Text($g, 400, 40, 'Click to change. Used in missions and arenas.', 15 * $sc, $GREY, 1, $true)
    $ergo.Text($g, 30, 98, 'SPECIES', 15 * $sc, $YEL, 1, $true)
    for ($i = 0; $i -lt $SPECIES.Count; $i++) {
        $s = $SPECIES[$i]; $on = ($s.m -eq $st.ch_model); $x = 30 + $i * 98
        Draw-Frame $g $x 120 88 88 $img.small $(if ($on) { $YEL } else { $BLUE }) $(if ($on) { 2 } else { 1 }) 0.9
        Draw-Icon $g $script:speciesIcon[$s.m] ($x + 4) 124 80 $(if ($on) { 1 } else { 0.7 })
        $lab = "$($s.n) $(if ($s.sex -eq 'f') { 'F' } else { 'M' })"; $ergo.Text($g, $x + (88 - $ergo.Width($lab, 12 * $sc)) / 2, 210, $lab, 12 * $sc, $WHITE, 1, $true)
    }
    $y = 250; foreach ($p in 'head', 'torso', 'lower') {
        $ergo.Text($g, 30, $y - 20, @{ head = 'FACE'; torso = 'TORSO'; lower = 'LEGS' }[$p], 15 * $sc, $YEL, 1, $true)
        $cur = $st["ch_$p"]
        for ($i = 0; $i -lt $d.parts[$p].Count; $i++) { $v = $d.parts[$p][$i]; $on = ($v -eq $cur); $x = 30 + $i * 98
            Draw-Frame $g $x $y 88 88 $img.small $(if ($on) { $YEL } else { $BLUE }) $(if ($on) { 2 } else { 1 }) 0.9; if ($p -ne 'head') { $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 175, 180, 200))), $x + 2, $y + 2, 85, 85) }; Draw-Icon $g $d.icons[$v] ($x + 4) ($y + 4) 80 $(if ($on) { 1 } else { 0.8 }) }   # torso/legs pictures are dark: light tile behind them
        $y += 118
    }
    $ergo.Text($g, 30, 592, 'COLOR', 15 * $sc, $YEL, 1, $true)
    for ($i = 0; $i -lt $d.cols.Count; $i++) { $c0 = $d.cols[$i]; $x = 30 + ($i % 12) * 50; $yy = 612 + [Math]::Floor($i / 12) * 48; $on = ($c0.r -eq $st.ch_r -and $c0.g -eq $st.ch_g -and $c0.b -eq $st.ch_b)
        $g.FillEllipse((New-Object Drawing.SolidBrush ($C::FromArgb($c0.r, $c0.g, $c0.b))), $x + 4, ($yy + 4), 34, 34); $g.DrawEllipse((New-Object Drawing.Pen $(if ($on) { $YEL } else { $C::FromArgb(120, 255, 255, 255) }), $(if ($on) { 3 } else { 1 })), $x + 2, ($yy + 2), 38, 38) }
    # preview: the chosen parts' own icons
    Draw-Frame $g 650 92 330 340 $img.small $BLUE 1 0.85
    $ergo.Text($g, 664, 102, 'YOU', 15 * $sc, $YEL, 1, $true)
    $k = 0; foreach ($p in 'head', 'torso', 'lower') { $v = $st["ch_$p"]; if ($p -ne 'head') { $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 175, 180, 200))), (664 + $k * 104), 150, 98, 98) }; if ($d.icons[$v]) { Draw-Icon $g $d.icons[$v] (664 + $k * 104) 150 98 } ; $k++ }
    $tint = $C::FromArgb($st.ch_r, $st.ch_g, $st.ch_b); $g.FillRectangle((New-Object Drawing.SolidBrush $tint), 664, 270, 302, 10)
    $sp = $SPECIES | Where-Object { $_.m -eq $st.ch_model } | Select-Object -First 1
    $ergo.Text($g, 664, 300, "$($sp.n) $(if ($sp.sex -eq 'f') { 'female' } else { 'male' })", 18 * $sc, $WHITE, 1, $true)
    $sabc = ($SABER_COLORS | Where-Object { $_.n -eq $st.saber_color } | Select-Object -First 1).c
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(160, 160, 170))), 664, 350, 60, 10)
    foreach ($w in 12, 8, 4) { $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(70, $sabc))), 724, (355 - $w), 242, ($w * 2)) }; $g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::White)), 724, 353, 238, 4)
    # lightsaber
    Draw-Frame $g 650 440 330 186 $img.small $BLUE 1 0.85; $ergo.Text($g, 664, 446, 'LIGHTSABER', 15 * $sc, $YEL, 1, $true)
    for ($i = 0; $i -lt $SABER_COLORS.Count; $i++) { $s = $SABER_COLORS[$i]; $x = 670 + $i * 50; $on = ($s.n -eq $st.saber_color)
        $g.FillEllipse((New-Object Drawing.SolidBrush $s.c), $x + 4, 474, 34, 34); $g.DrawEllipse((New-Object Drawing.Pen $(if ($on) { $WHITE } else { $C::FromArgb(90, 255, 255, 255) }), $(if ($on) { 3 } else { 1 })), $x + 2, 472, 38, 38) }
    Draw-Frame $g 670 560 44 44 $img.small $GOLD 1 1; Draw-Label $g $hope 670 566 44 '<' 26 $GOLD
    Draw-Frame $g 926 560 44 44 $img.small $GOLD 1 1; Draw-Label $g $hope 926 566 44 '>' 26 $GOLD
    $ergo.Text($g, 735, 570, "Hilt $([array]::IndexOf($HILTS, $st.saber) + 1) of $($HILTS.Count)", 18 * $sc, $WHITE, 1, $true)
    Draw-Frame $g 800 680 170 46 $img.big $GOLD 2 1; Draw-Label $g $hope 800 690 170 'BACK' 26 $GOLD
    $g.Dispose(); $b
}
function Invoke-CharClick($id) {
    $d = Get-SpeciesData $st.ch_model
    if ($id -match '^sp(\d+)$') { $s = $SPECIES[[int]$Matches[1]]; if ($s.m -ne $st.ch_model) { $st.ch_model = $s.m; $nd = Get-SpeciesData $s.m; foreach ($p in 'head', 'torso', 'lower') { if ($nd.parts[$p] -notcontains $st["ch_$p"]) { $st["ch_$p"] = $nd.parts[$p][0] } }; if ($nd.cols) { $st.ch_r = $nd.cols[0].r; $st.ch_g = $nd.cols[0].g; $st.ch_b = $nd.cols[0].b }; $script:btns = Get-CharButtons } }
    elseif ($id -match '^(head|torso|lower)(\d+)$') { $st["ch_$($Matches[1])"] = $d.parts[$Matches[1]][[int]$Matches[2]] }
    elseif ($id -match '^col(\d+)$') { $c0 = $d.cols[[int]$Matches[1]]; $st.ch_r = $c0.r; $st.ch_g = $c0.g; $st.ch_b = $c0.b }
    elseif ($id -match '^sc(\d+)$') { $st.saber_color = $SABER_COLORS[[int]$Matches[1]].n }
    elseif ($id -in 'hiltL', 'hiltR') { $i = [array]::IndexOf($HILTS, $st.saber); $i = ($i + $(if ($id -eq 'hiltR') { 1 } else { -1 }) + $HILTS.Count) % $HILTS.Count; $st.saber = $HILTS[$i] }
    Save-Stats; $script:charBmp = Build-Char
}
# the chosen character as single player settings (Character screen; defaults = Zabrak female, face 2, torso 2, orange single saber, first hilt)
function Get-CharArgs($mode) {
    $sb = $st.saber; if ($mode -eq 'tutorial' -and $sb -notlike 'single_*') { $sb = 'single_1' }   # DECISIONS: in the Tutorial only, a single saber with the first hilt (your colour)
    $sp = $SPECIES | Where-Object { $_.m -eq $st.ch_model } | Select-Object -First 1
    "+set g_char_model $($st.ch_model) +set g_char_skin_head $($st.ch_head) +set g_char_skin_torso $($st.ch_torso) +set g_char_skin_legs $($st.ch_lower) +set g_char_color_red $($st.ch_r) +set g_char_color_green $($st.ch_g) +set g_char_color_blue $($st.ch_b) +set g_saber $sb +set g_saber_color $($st.saber_color) +set sex $($sp.sex) +set snd $($st.ch_model)"
}
# Boba Fett (t3_bounty) and the sandworm desert (t1_danger) joined the mission list switched off (Marcin, 2026-12-06)
if ($st.pool_v -lt 2) { $st.off_m = (@($st.off_m -split ',' | Where-Object { $_ }) + @('t3_bounty', 't1_danger') | Select-Object -Unique) -join ','; $st.pool_v = 2 }
# ---------------------------------------------------------------- settings (4:3)
$MISSION_NAMES = @{ t1_fatal = 'Bakura - Emergency Assistance'; t1_inter = 'Academy - Kyle''s Lesson'; t1_rail = 'Corellia - Cult Investigation'; t1_sour = 'Tatooine - Mercenary Activity'; t1_surprise = 'Tatooine - Droid Recovery'
    t2_dpred = 'Dosuun - Cult Investigation'; t2_rancor = 'Nar Kreeta - Rescue Mission'; t2_rogue = 'Coruscant - Capture Crime Lord'; t2_wedge = 'Kril''dor - Covert Operation'
    t3_byss = 'Byss - Force Theft'; t3_hevil = 'Yalara - Dismantle Device'; t3_rift = 'Chandrila - Cult Sighting'; t3_stamp = 'Tanaab - Cult Investigation'; t3_bounty = 'Boba Fett - Bounty Hunter'; t1_danger = 'Sandworm desert'
    hoth2 = 'Hoth - Base Under Attack'; hoth3 = 'Hoth - Escape'; vjun1 = 'Vjun - Approach'; vjun2 = 'Vjun - Inside the Base'; vjun3 = 'Vjun - Rosh'; taspir1 = 'Taspir - The Way In'; kor1 = 'Korriban - Valley'; kor2 = 'Korriban - Tomb' }
function Get-Pool($all, $key) { $off = @($st[$key] -split ',' | Where-Object { $_ }); $on = @($all | Where-Object { $off -notcontains $_ }); if ($on) { $on } else { $all } }
function Get-SettingsButtons {
    $l = @(); for ($i = 0; $i -lt $MISSIONS.Count; $i++) { $l += @{ id = "m$i"; r = @(34, (124 + $i * 23), 440, 22) } }
    $l += @{ id = 'mall'; r = @(320, 98, 70, 22) }, @{ id = 'mnone'; r = @(400, 98, 80, 22) }
    for ($i = 0; $i -lt $FFA.Count; $i++) { $l += @{ id = "f$i"; r = @((530 + ($i % 3) * 145), (124 + [Math]::Floor($i / 3) * 28), 140, 24) } }
    for ($i = 0; $i -lt $DUEL.Count; $i++) { $l += @{ id = "d$i"; r = @((530 + ($i % 3) * 145), (232 + [Math]::Floor($i / 3) * 28), 140, 24) } }
    $l += @{ id = 'music'; r = @(530, 420, 300, 26) }, @{ id = 'windowed'; r = @(530, 456, 420, 26) }, @{ id = 'skipcin'; r = @(530, 492, 420, 26) }, @{ id = 'realsaber'; r = @(530, 528, 420, 26) }, @{ id = 'back'; r = @(800, 680, 170, 46) }
    $l
}
# hover tips in Settings (one or two plain lines at the bottom of the right panel)
$SET_TIPS = @{ music = @('The music in this menu.'); windowed = @('Play in a window (80% of your screen)', 'instead of full screen.')
    skipcin = @('Cutscenes in missions play fast and are', 'over in a moment. Off: watch them as usual.')
    realsaber = @('Lightsabers kill in a hit or two, yours and the', 'enemies''. Bosses and big monsters last a bit longer.')
    mall = @('Tick every mission.'); mnone = @('Untick all missions but the first one.'); back = @('Back to the main menu.') }
function Get-SetTip($id) { if ($SET_TIPS[$id]) { return $SET_TIPS[$id] }; if ($id -match '^m(\d+)$') { return @('Ticked: this mission can come up.') }; if ($id -match '^[fd](\d+)$') { return @('Ticked: this arena can come up.') }; $null }
function Draw-Check($g, $x, $y, $on, $text, $px = 15) {
    Draw-Frame $g $x ($y + 2) 18 18 $img.small $GOLD 1 0.95
    if ($on) { $pen = New-Object Drawing.Pen $GOLD, 3; $g.DrawLines($pen, [Drawing.PointF[]]@((New-Object Drawing.PointF ($x + 3), ($y + 11)), (New-Object Drawing.PointF ($x + 8), ($y + 16)), (New-Object Drawing.PointF ($x + 16), ($y + 4)))) }
    $ergo.Text($g, $x + 28, $y + 1, $text, $px / $ergo.pt, $(if ($on) { $WHITE } else { $GREY }), 1, $true)
}
function Build-Settings {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 0, 0, 10))), 0, 0, $SW, $SH)
    $sc = 1 / $ergo.pt
    $hope.Text($g, 30, 22, 'SETTINGS', 46 / $hope.pt, $GOLD, 1, $true)
    $ergo.Text($g, 370, 42, 'Ticked = can come up. At least one always stays on.', 15 * $sc, $GREY, 1, $true)
    Draw-Frame $g 20 92 474 576 $img.small $BLUE 1 0.85; $ergo.Text($g, 34, 100, 'MISSIONS', 18 * $sc, $YEL, 1, $true)
    Draw-Frame $g 320 98 70 22 $img.small $GOLD 1 0.95; Draw-Label $g $hope 320 101 70 'ALL' 13 $GOLD
    Draw-Frame $g 400 98 80 22 $img.small $GOLD 1 0.95; Draw-Label $g $hope 400 101 80 'NONE' 13 $GOLD
    $off = @($st.off_m -split ','); for ($i = 0; $i -lt $MISSIONS.Count; $i++) { $m = $MISSIONS[$i]; Draw-Check $g 34 (124 + $i * 23) ($off -notcontains $m) $MISSION_NAMES[$m] 14 }
    Draw-Frame $g 506 92 474 576 $img.small $BLUE 1 0.85; $ergo.Text($g, 520, 100, 'FREE ARENA MAPS', 18 * $sc, $YEL, 1, $true)
    $off = @($st.off_f -split ','); for ($i = 0; $i -lt $FFA.Count; $i++) { Draw-Check $g (530 + ($i % 3) * 145) (124 + [Math]::Floor($i / 3) * 28) ($off -notcontains $FFA[$i]) "Arena $($i + 1)" 14 }
    $ergo.Text($g, 520, 208, 'DUEL ARENA MAPS', 18 * $sc, $YEL, 1, $true)
    $off = @($st.off_d -split ','); for ($i = 0; $i -lt $DUEL.Count; $i++) { Draw-Check $g (530 + ($i % 3) * 145) (232 + [Math]::Floor($i / 3) * 28) ($off -notcontains $DUEL[$i]) "Duel $($i + 1)" 14 }
    $ergo.Text($g, 520, 392, 'GAME', 18 * $sc, $YEL, 1, $true)
    Draw-Check $g 530 420 ([bool]$st.music) 'Menu music'
    Draw-Check $g 530 456 ([bool]$st.windowed) 'Play in a window (off = full screen)'
    Draw-Check $g 530 492 ([bool]$st.skipcin) 'Skip cutscenes'
    Draw-Check $g 530 528 ([bool]$st.realsaber) 'Realistic lightsabers'
    Draw-Frame $g 800 680 170 46 $img.big $GOLD 2 1; Draw-Label $g $hope 800 690 170 'BACK' 26 $GOLD
    $g.Dispose(); $b
}
function Switch-Off($key, $all, $name) {
    $off = [Collections.ArrayList]@($st[$key] -split ',' | Where-Object { $_ })
    if ($off -contains $name) { $off.Remove($name) } elseif ($off.Count -lt $all.Count - 1) { [void]$off.Add($name) } else { Show-Note @((Line 'ONE MUST STAY ON' 30 $GOLD)) 2; return }
    $st[$key] = $off -join ','
}
function Invoke-SettingsClick($id) {
    if ($id -match '^m(\d+)$') { Switch-Off 'off_m' $MISSIONS $MISSIONS[[int]$Matches[1]] }
    elseif ($id -eq 'mall') { $st.off_m = '' }
    elseif ($id -eq 'mnone') { $st.off_m = ($MISSIONS | Select-Object -Skip 1) -join ',' }
    elseif ($id -match '^f(\d+)$') { Switch-Off 'off_f' $FFA $FFA[[int]$Matches[1]] }
    elseif ($id -match '^d(\d+)$') { Switch-Off 'off_d' $DUEL $DUEL[[int]$Matches[1]] }
    elseif ($id -eq 'music') { $st.music = 1 - $st.music; if ($st.music) { $music.Play() } else { $music.Pause() } }
    elseif ($id -eq 'windowed') { $st.windowed = 1 - $st.windowed }
    elseif ($id -eq 'skipcin') { $st.skipcin = 1 - $st.skipcin }
    elseif ($id -eq 'realsaber') { $st.realsaber = 1 - $st.realsaber }
    Save-Stats; $script:setBmp = Build-Settings
}
# ---------------------------------------------------------------- end screen (4:3, after every match)
# The match's last screenshot, blurred and darkened, behind the result (DECISIONS: dark background with the map's screenshot blurred).
function Build-End($r) {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBilinear'; $g.SmoothingMode = 'AntiAlias'
    $shot = $null; if ($r.shot) { try { $shot = [Drawing.Image]::FromFile($r.shot) } catch { Write-Log "no end picture: $_" } }
    if ($shot) {
        # blur: shrink to 1/12, then draw it big again (smooth scaling makes it soft)
        $sm = New-Object Drawing.Bitmap ([int]($SW / 12)), ([int]($SH / 12)); $gs = [Drawing.Graphics]::FromImage($sm); $gs.InterpolationMode = 'HighQualityBilinear'
        $k = [Math]::Max($sm.Width / $shot.Width, $sm.Height / $shot.Height); $gs.DrawImage($shot, ($sm.Width - $shot.Width * $k) / 2, ($sm.Height - $shot.Height * $k) / 2, $shot.Width * $k, $shot.Height * $k); $gs.Dispose(); $shot.Dispose()
        $g.DrawImage($sm, -20, -20, $SW + 40, $SH + 40); $sm.Dispose()
    } else { $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55) }
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(165, 0, 0, 8))), 0, 0, $SW, $SH)
    $g.DrawLine((New-Object Drawing.Pen ($C::FromArgb(150, $r.color)), 2), 120, 250, 880, 250)
    $px = 72; while ($px -gt 30 -and $hope.Width($r.title, $px / $hope.pt) -gt 940) { $px -= 4 }   # long titles get smaller
    Draw-Label $g $hope 0 (156 - $px / 2) $SW $r.title $px $r.color
    $y = 290; $sc = 30 / $ergo.pt
    foreach ($row in $r.rows) {
        $tw = $ergo.Width($row.t, $sc); $x = ($SW - $tw - $(if ($row.money) { 48 } else { 0 })) / 2
        if ($row.money) { Draw-Icon $g $img.money $x ($y + 2) 38; $x += 48 }
        $ergo.Text($g, $x, $y, $row.t, $sc, $row.c, 1, $true); $y += 58
    }
    Draw-Frame $g 400 640 200 56 $img.big $GOLD 2 1; Draw-Label $g $hope 400 652 200 'CONTINUE' 30 $GOLD
    $g.Dispose(); $b
}

# ---------------------------------------------------------------- arena briefing (4:3, before Free / Duel Arena)
# Same look as the in-game mission briefing (the game's mission-choice screen parts), drawn by the menu: arenas run in
# the multiplayer program, whose menus we don't change. PRESS ANYWHERE TO CONTINUE starts the match.
function Get-ArenaName($map) {
    if (-not $script:arenaNames) {
        $script:arenaNames = @{}
        foreach ($e in [JM]::Entries('scripts/')) { if ($e -notmatch '\.arena$') { continue }; $t = [Text.Encoding]::GetEncoding(28591).GetString([JM]::Raw($e)); foreach ($m in [regex]::Matches($t, 'map\s+"([^"]+)"[^}]*?longname\s+"([^"]+)"')) { $script:arenaNames[$m.Groups[1].Value.ToLower()] = $m.Groups[2].Value } }
    }
    $n = $script:arenaNames[$map.ToLower()]; if ($n) { $n } else { 'Unknown Place' }
}
function Build-ArenaBrief($mode, $map) {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $k = $SW / 640.0; $R = { param($x, $y, $w, $h) New-Object Drawing.RectangleF ([float]($x * $k)), ([float]($y * $k * $SH / $SW / 0.75)), ([float]($w * $k)), ([float]($h * $k * $SH / $SW / 0.75)) }
    try { $g.DrawImage([JM]::Load('gfx/menus/mission_back'), (& $R 0 0 640 480)) } catch {}
    $g.DrawImage([JM]::Load('gfx/menus/star_field_zoom'), (& $R 20 20 600 256))
    try { $g.DrawImage([JM]::Load('gfx/menus/mission_bottomleft_grid'), (& $R 17 309 357 153)) } catch {}
    $shot = $null; try { $shot = [JM]::Load("levelshots/$map") } catch {}
    $sr = & $R 176 44 288 216
    if ($shot) { $g.DrawImage($shot, $sr) } else { $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(200, 0, 0, 30))), $sr); Draw-Label $g $hope $sr.X ($sr.Y + $sr.Height / 2 - 18) $sr.Width 'UNKNOWN PLACE' 30 $GREY }
    $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(255, 0, 0, 204)), 2), $sr.X, $sr.Y, $sr.Width, $sr.Height)
    $title = "$(if ($mode -eq 'ffa') { 'FREE ARENA' } else { 'DUEL ARENA' }) - $((Get-ArenaName $map).ToUpper())"
    Draw-Label $g $ergo 0 (20 * $k) $SW $title 26 $C::FromArgb(140, 218, 255)
    $box = & $R 42 314 340 120; $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(178, 0, 0, 90))), $box); $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(255, 0, 0, 204)), 1), $box.X, $box.Y, $box.Width, $box.Height)
    $lines = $(if ($mode -eq 'ffa') { @('A free-for-all fight against the enemy side''s', 'Force users. Everyone fights everyone.', '', 'Reach the kill target before you run out of', '5 lives. Only your own kills count.') } else { @('The enemy side''s Force users come at you in', 'waves of 1, 2 or 3.', '', 'Defeat 10 or 15 of them before you run out of', '3 lives. The next wave comes 3 s after the last.') })
    $y = $box.Y + 10; foreach ($l in $lines) { $ergo.Text($g, $box.X + 12, $y, $l, 17 / $ergo.pt, $WHITE, 1, $true); $y += 26 }
    $side = $st.enemy; $ic = $(if ($side -eq 'Republic') { $img.rep } elseif ($side -eq 'Sith') { $img.sith } else { $null })
    $pr = & $R 415 312 149 100
    if ($ic) { Draw-Icon $g $ic ($pr.X + $pr.Width / 2 - 60) ($pr.Y + 4) 120 } else { Draw-Icon $g $img.sith ($pr.X + 10) ($pr.Y + 20) 80; Draw-Icon $g $img.rep ($pr.X + $pr.Width - 90) ($pr.Y + 20) 80 }
    Draw-Label $g $ergo $pr.X ($pr.Y + $pr.Height + 8) $pr.Width "ENEMIES: $($side.ToUpper())" 14 $GREY
    Draw-Label $g $hope 0 (440 * $k * $SH / $SW / 0.75) $SW 'PRESS ANYWHERE TO CONTINUE' 30 $C::FromArgb(255, 174, 0)
    $g.Dispose(); $b
}

# drifting particles (drawn by code)
$rnd = New-Object Random
$parts = for ($i = 0; $i -lt 60; $i++) { @{ x = $rnd.NextDouble() * $LW; y = $rnd.NextDouble() * $LH; v = 0.15 + $rnd.NextDouble() * 0.45; r = 1 + $rnd.NextDouble() * 2.5; p = $rnd.NextDouble() * 6.28; gold = ($rnd.Next(3) -eq 0) } }

# ---------------------------------------------------------------- window
$wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$script:Z = [Math]::Min(1.0, ($wa.Height - 60) / $LH)
$script:view = 'menu'; $script:btns = $buttons; $script:VW = $LW; $script:VH = $LH; $script:shopBmp = $null
# the main menu is portrait; the shop switches the window to 4:3
function Set-View($v) {
    $script:view = $v; $script:hover = $null; $script:note = $null
    if ($v -eq 'end') { $script:VW = $SW; $script:VH = $SH; $script:btns = @(@{ id = 'continue'; r = @(400, 640, 200, 56) }); $script:endBmp = Build-End $script:result; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'brief') { $script:VW = $SW; $script:VH = $SH; $script:btns = @(@{ id = 'go'; r = @(0, 0, $SW, $SH) }); $script:briefBmp = Build-ArenaBrief $script:pick.mode $script:pick.map; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'char') { if (-not $script:speciesIcon) { $script:speciesIcon = @{}; foreach ($s in $SPECIES) { $script:speciesIcon[$s.m] = [JM]::Load("models/players/$($s.m)/icon_head_a1") } }; $script:VW = $SW; $script:VH = $SH; $script:btns = Get-CharButtons; $script:charBmp = Build-Char; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'set') { $script:VW = $SW; $script:VH = $SH; $script:btns = Get-SettingsButtons; $script:setBmp = Build-Settings; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'shop') { $script:VW = $SW; $script:VH = $SH; $script:btns = Get-ShopButtons; $script:shopBmp = Build-Shop; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    else { $script:VW = $LW; $script:VH = $LH; $script:btns = $buttons; $script:menuBmp = Build-Menu; $script:Z = [Math]::Min(1.0, ($wa.Height - 60) / $LH) }
    $form.ClientSize = New-Object Drawing.Size ([int]($script:VW * $script:Z)), ([int]($script:VH * $script:Z))
    $form.Location = New-Object Drawing.Point ([int]($wa.X + ($wa.Width - $form.Width) / 2)), ([int]($wa.Y + ($wa.Height - $form.Height) / 2))
    $form.Invalidate()
}
$form = New-Object JMForm
$form.Text = 'Jedi Millenium'; $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object Drawing.Size ([int]($LW * $script:Z)), ([int]($LH * $script:Z)); $form.BackColor = 'Black'
# started hidden (no console): Windows hides the first window too, so show it again
$form.Add_Shown({ [void][JM]::ShowWindow($form.Handle, 5); $form.Activate() })
try { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon((Join-Path $GAME 'jasp.exe')) } catch {}
$form.Add_Paint({
        $g = $_.Graphics; $g.ScaleTransform($script:Z, $script:Z); $g.InterpolationMode = 'Bilinear'
        $g.DrawImageUnscaled($(switch ($script:view) { 'shop' { $script:shopBmp } 'char' { $script:charBmp } 'set' { $script:setBmp } 'end' { $script:endBmp } 'brief' { $script:briefBmp } default { $script:menuBmp } }), 0, 0)
        $kx = $script:VW / $LW; $ky = $script:VH / $LH
        $t = [Environment]::TickCount / 1000.0
        foreach ($p in $parts) {
            $a = 0.55 + 0.45 * [Math]::Sin($t * 2 + $p.p); $col = $(if ($p.gold) { $GOLD } else { $C::FromArgb(140, 190, 255) })
            foreach ($k in 4, 2, 1) { $g.FillEllipse((New-Object Drawing.SolidBrush ($C::FromArgb([int](60 / $k * $a), $col))), [float]($p.x * $kx - $p.r * $k), [float]($p.y * $ky - $p.r * $k), [float]($p.r * $k * 2), [float]($p.r * $k * 2)) }
        }
        if ($script:view -eq 'set' -and $script:hover) { $tip = Get-SetTip $script:hover.id; if ($tip) { $yy = 590; foreach ($tl in $tip) { $ergo.Text($g, 522, $yy, $tl, 15 / $ergo.pt, $C::FromArgb(255, 235, 200), 1, $true); $yy += 24 } } }
        if ($script:hover) { $r = $script:hover.r; $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(200, 255, 255, 255)), 2), $r[0] - 2, $r[1] - 2, $r[2] + 4, $r[3] + 4) }
        if ($script:note -and [datetime]::Now -lt $script:noteUntil) {
            $y0 = $script:VH / 2 - 120
            $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(225, 0, 0, 0))), 0, $y0, $script:VW, 240)
            $g.DrawLine((New-Object Drawing.Pen $GOLD, 2), 0, $y0, $script:VW, $y0); $g.DrawLine((New-Object Drawing.Pen $GOLD, 2), 0, ($y0 + 240), $script:VW, ($y0 + 240))
            $y = $y0 + 20; foreach ($ln in $script:note) { Draw-Label $g $ln.f 0 $y $script:VW $ln.t $ln.px $ln.c; $y += $ln.px + 18 }
        }
    })
function Find-Button($e) { $x = $e.X / $script:Z; $y = $e.Y / $script:Z; foreach ($b in $script:btns) { $r = $b.r; if ($x -ge $r[0] -and $x -le $r[0] + $r[2] -and $y -ge $r[1] -and $y -le $r[1] + $r[3]) { return $b } }; $null }
$form.Add_MouseMove({ $b = Find-Button $_; if ($b -ne $script:hover) { $script:hover = $b; if ($b) { $sndHover.Fire() } } })
function Show-Note($lines, $sec = 4) { $script:note = $lines; $script:noteUntil = [datetime]::Now.AddSeconds($sec) }
function Line($t, $px = 30, $col = $WHITE, $f = $null) { @{ t = $t; px = $px; c = $col; f = $(if ($f) { $f } else { $hope }) } }

# ---------------------------------------------------------------- starting the game
function Get-ScreenSize { $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; if ($st.windowed) { $w = [int]($b.Width * 0.8); @($w, [int]($w * $b.Height / $b.Width)) } else { @($b.Width, $b.Height) } }   # Settings: a window at 80% of the screen
function Start-JA($exe, $cfgName, $cfgText, $extra) {
    $s = Get-ScreenSize
    Set-Content -LiteralPath (Join-Path $GAME "base\$cfgName") -Value $cfgText -Encoding ASCII
    foreach ($f in 'base\qconsole.log', 'base\games.log') { $p = Join-Path $GAME $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p } }
    $args = "+set fs_cdpath `"$JA`" +set fs_basepath `"$GAME`" $(if ($exe -eq 'jasp.exe') { "+set r_mode -1 +set r_customwidth $($s[0]) +set r_customheight $($s[1]) +set r_fullscreen $(1 - $st.windowed)" } else { '+set r_mode 4 +set r_fullscreen 0' }) $extra +exec $cfgName"
    Write-Log "start $exe $args"
    $env:__COMPAT_LAYER = 'HighDpiAware'
    $p = Start-Process -FilePath (Join-Path $GAME $exe) -WorkingDirectory $GAME -ArgumentList $args -PassThru
    $env:__COMPAT_LAYER = $null
    $p
}
# ---------------------------------------------------------------- mission levels
# The menu writes a private copy of the mission's level file (Game\base\maps\<level>.bsp, read before the
# game's own files) with a new list of who is where. Everything a mission needs (names, scripts, keys,
# bosses, allies) stays as it was; only the enemy types change, and every enemy reports its death.
# Cutscene swap (Enemies: Republic): the good guys of a mission are shown as Sith side people (Marcin's picks).
$SWAP_PICK = @{ kyle = 'desann'; luke = 'reborn_twin'; rosh_penin = 'reborn'; rosh_penin_noforce = 'reborn'; jedi = 'cultist'; jedi2 = 'cultist'; prisoner = 'imperial' }
$SWAP_NAME = @{ kyle = 'jmky'; luke = 'jmlu'; rosh_penin = 'jm_rosh_pn'; rosh_penin_noforce = 'jm_rosh_nf'; jedi = 'jmje'; jedi2 = 'jmje2'; prisoner = 'jm_priso' }
# Random enemies (DECISIONS 2026-12-05): every swappable enemy becomes a soldier of the chosen side, then
# 10-20% of them (rounded up) become Force users, never more than 2 in one group. In kor1/kor2 all of them are Force users.
$RAND = @{
    Sith     = @{ soldier = @('StormTrooper', 'StormTrooper', 'StormTrooper', 'StormTrooper2', 'StormTrooper2', 'StormTrooper2', 'STOfficer', 'STCommander', 'ImpOfficer')
                  force = @('Reborn', 'RebornAcrobat', 'RebornFencer', 'RebornForceUser', 'RebornChiss', 'RebornRodian', 'RebornTrandoshan', 'RebornWeequay', 'reborn_new2', 'reborn_dual2', 'reborn_staff2', 'cultist_saber', 'cultist_saber_med', 'cultist_saber_strong', 'cultist_grip', 'cultist_lightning', 'cultist_drain')
                  elite = @('RebornMaster', 'ShadowTrooper') }
    Republic = @{ soldier = @('human_merc', 'human_merc', 'human_merc', 'human_merc_bow', 'human_merc_rep', 'human_merc_flc', 'human_merc_cnc', 'Rodian', 'Rodian2', 'Weequay', 'Trandoshan', 'GranShooter', 'Gran')
                  force = @('jmr_Jedi', 'jmr_Jedi2', 'jmr_JediF', 'jmr_jedi_hf1', 'jmr_jedi_hf2', 'jmr_jedi_hm1', 'jmr_jedi_hm2', 'jmr_jedi_kdm1', 'jmr_jedi_kdm2', 'jmr_jedi_rm1', 'jmr_jedi_rm2', 'jmr_jedi_tf1', 'jmr_jedi_tf2', 'jmr_jedi_zf1', 'jmr_jedi_zf2')
                  elite = @('jmr_JediMaster') }
}
$ALL_FORCE = @('kor1', 'kor2')
# never randomized: bosses, key carriers, flying rocket troopers, Tusken
$KEEP_TYPES = @('alora', 'alora2', 'tavion', 'tavion_new', 'tavion_scepter', 'tavion_sith_sword', 'dkothos', 'vkothos', 'rosh_dark', 'ragnos', 'rax', 'galak', 'galak_mech', 'lannik_racto', 'desann', 'boba_fett', 'cultist_destroyer', 'human_merc_key', 'rockettrooper', 'rockettrooper2', 'rockettrooper2officer', 'tusken', 'tuskensniper', 'reelo', 'noghri')
# entities that name their type by class (the type when NPC_type is empty)
$CLASS_TYPE = @{ NPC_Stormtrooper = 'StormTrooper'; NPC_StormtrooperOfficer = 'STOfficer'; NPC_Snowtrooper = 'SnowTrooper'; NPC_Tie_Pilot = 'StormPilot'; NPC_Imperial = 'Imperial'; NPC_ImpWorker = 'ImpWorker'
    NPC_Human_Merc = 'human_merc'; NPC_Rodian = 'Rodian'; NPC_Weequay = 'Weequay'; NPC_Trandoshan = 'Trandoshan'; NPC_Gran = 'Gran'; NPC_SwampTrooper = 'SwampTrooper'; NPC_Saboteur = 'saboteur'
    NPC_Reborn = 'Reborn'; NPC_Reborn_New = 'reborn_new'; NPC_Cultist = 'cultist'; NPC_Cultist_Saber = 'cultist_saber'; NPC_Cultist_Saber_Powers = 'cultist_saber_throw'; NPC_Cultist_Commando = 'cultistcommando'; NPC_ShadowTrooper = 'ShadowTrooper'
    NPC_HazardTrooper = 'hazardtrooper'; NPC_RocketTrooper = 'RocketTrooper2'; NPC_Noghri = 'Noghri'; NPC_Tusken = 'tuskensniper'; NPC_Cultist_Destroyer = 'cultist_destroyer'
    NPC_Tavion = 'tavion'; NPC_Tavion_New = 'tavion_new'; NPC_Alora = 'alora'; NPC_Desann = 'desann'; NPC_Galak = 'galak'; NPC_Rax = 'rax'; NPC_BobaFett = 'boba_fett'; NPC_Ragnos = 'ragnos'; NPC_Lannik_Racto = 'lannik_racto'; NPC_Kothos = 'vkothos'; NPC_Reelo = 'reelo' }
$FORCE_CLASSES = @('REBORN', 'SHADOWTROOPER', 'JEDI', 'TAVION', 'ALORA', 'DESANN', 'KYLE', 'LUKE')
$DROID_CLASSES = @('PROBE', 'MARK1', 'MARK2', 'INTERROGATOR', 'SENTRY', 'REMOTE', 'SEEKER', 'ATST', 'ASSASSIN_DROID', 'SABER_DROID', 'GALAKMECH')
function Get-NpcTable {
    if ($script:npcText) { return }
    $all = ''; foreach ($e in [JM]::Entries('ext_data/npcs/')) { $all += [Text.Encoding]::GetEncoding(28591).GetString([JM]::Raw($e)) + "`n" }
    $script:npcText = $all; $clean = [regex]::Replace($all, '//[^\n]*', ''); $script:npc = @{}
    foreach ($m in [regex]::Matches($clean, '(?ms)^\s*(\w+)\s*\{([^{}]*)\}')) {
        $b = $m.Groups[2].Value; $g = { param($k) $x = [regex]::Match($b, "(?im)^\s*$k\s+(\S+)"); if ($x.Success) { $x.Groups[1].Value.ToUpper() -replace '^(CLASS|TEAM)_', '' } }
        $script:npc[$m.Groups[1].Value.ToLower()] = @{ cls = (& $g 'class'); team = (& $g 'playerTeam') }
    }
}
# our extra characters: the cutscene look-alikes and the Jedi that fight you (Enemies: Republic)
function Write-OurNpcs {
    $nd = Join-Path $GAME 'base\ext_data\npcs'; New-Item -ItemType Directory -Force -Path $nd | Out-Null
    $p = Join-Path $nd 'jm_swap.npc'; $ver = '// Jedi Millenium characters v3'
    if ((Test-Path -LiteralPath $p) -and ((Get-Content -LiteralPath $p -TotalCount 1) -eq $ver)) { return }
    Get-NpcTable; $out = "$ver`r`n"
    $block = { param($name) $m = [regex]::Match($script:npcText, "(?ims)^\s*$name\s*\{([^{}]*)\}"); if ($m.Success) { $m.Groups[1].Value } }
    foreach ($k in $SWAP_NAME.Keys) { $b = & $block $k; if (-not $b) { continue }; $b = $b -replace '(?im)^\s*customSkin\s+\S+\s*$', '' -replace '(?im)^(\s*playerModel\s+)\S+', "`${1}$($SWAP_PICK[$k])"; $out += "$($SWAP_NAME[$k])`r`n{" + $b + "}`r`n`r`n" }
    foreach ($j in $RAND.Republic.force + $RAND.Republic.elite) {
        $b = & $block ($j.Substring(4)); if (-not $b) { continue }
        $b = $b -replace '(?im)^(\s*playerTeam\s+)\S+', '${1}TEAM_ENEMY' -replace '(?im)^(\s*enemyTeam\s+)\S+', '${1}TEAM_PLAYER'
        if ($b -notmatch '(?im)^\s*playerTeam') { $b += "`r`n`tplayerTeam`tTEAM_ENEMY`r`n`tenemyTeam`tTEAM_PLAYER`r`n" }
        $out += "$j`r`n{" + $b + "}`r`n`r`n"
    }
    # the secret Sith Lord: Tavion's fighting style and powers, Rosh's looks in red, red saber, Rosh's boss voice, Jedi Master strength
    $b = & $block 'tavion'
    if ($b) { $b = $b -replace '(?im)^(\s*playerModel\s+)\S+', '${1}rosh_penin' -replace '(?im)^(\s*sex\s+)\S+', '${1}male' -replace '(?im)^(\s*(snd|sndcombat|sndjedi)\s+)\S+', '${1}rosh_boss' -replace '(?im)^(\s*health\s+)\S+', '${1}700'; $out += "jm_sith_rosh`r`n{" + $b + "`tcustomSkin`tred`r`n}`r`n`r`n" }
    [IO.File]::WriteAllText($p, $out, [Text.Encoding]::GetEncoding(28591))
}
# The friendly Rosh as a random male Jedi student (looks and skin from the game's own student), written fresh for each secret mission
function Write-StudentRosh {
    Get-NpcTable; $st1 = @('jedi_hm1', 'jedi_hm2', 'jedi_kdm1', 'jedi_kdm2', 'jedi_rm1', 'jedi_rm2') | Get-Random
    $sb = [regex]::Match($script:npcText, "(?ims)^\s*$st1\s*\{([^{}]*)\}").Groups[1].Value
    $model = [regex]::Match($sb, '(?im)^\s*playerModel\s+(\S+)').Groups[1].Value; $skin = [regex]::Match($sb, '(?im)^\s*customSkin\s+(\S+)').Groups[1].Value
    $out = ''
    foreach ($pair in @(@('rosh_penin', 'jm_rosh_st'), @('rosh_penin_noforce', 'jm_rosh_st_nf'))) {
        $b = [regex]::Match($script:npcText, "(?ims)^\s*$($pair[0])\s*\{([^{}]*)\}").Groups[1].Value; if (-not $b) { continue }
        $b = $b -replace '(?im)^\s*customSkin\s+\S+\s*$', '' -replace '(?im)^(\s*playerModel\s+)\S+', "`${1}$model"; if ($skin) { $b += "`tcustomSkin`t$skin`r`n" }
        $out += "$($pair[1])`r`n{" + $b + "}`r`n`r`n"
    }
    [IO.File]::WriteAllText((Join-Path $GAME 'base\ext_data\npcs\jm_secret.npc'), $out, [Text.Encoding]::GetEncoding(28591))
}
# ---------------------------------------------------------------- Skip cutscenes / Realistic lightsabers (private copies of game data)
# Skip cutscenes: the game's own skip (what pressing a key during a cutscene does: run the scene's "skip" script and
# fast-forward until the camera is back) is put at the start of every cutscene script, in private copies
# (Game\base\scripts\...). Only scripts that name a skip script and switch the camera on and off are changed.
function Edit-SkipScript([byte[]]$b) {
    $ms = New-Object IO.MemoryStream; $ms.Write($b, 0, 8); $p = 8; $done = $false; $hasOn = $false; $hasOff = $false
    $blk = { param($id, $strs) $o = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter($o); $w.Write([int]$id); $w.Write([int]$strs.Count); $w.Write([byte]0); foreach ($s in $strs) { $sb = [Text.Encoding]::ASCII.GetBytes($s + [char]0); $w.Write([int]4); $w.Write([int]$sb.Length); $w.Write($sb) }; $w.Flush(); , $o.ToArray() }
    while ($p -lt $b.Length) {
        $start = $p; $id = [BitConverter]::ToInt32($b, $p); $n = [BitConverter]::ToInt32($b, $p + 4); $p += 9; $first = $null; $second = $null; $f0 = $null
        for ($i = 0; $i -lt $n; $i++) {
            $ty = [BitConverter]::ToInt32($b, $p); $sz = [BitConverter]::ToInt32($b, $p + 4); $p += 8
            if ($ty -eq 4 -or $ty -eq 5) { $s = [Text.Encoding]::ASCII.GetString($b, $p, $sz).TrimEnd([char]0); if ($i -eq 0) { $first = $s } elseif ($i -eq 1) { $second = $s } }
            elseif ($ty -eq 6 -and $i -eq 0) { $f0 = [BitConverter]::ToSingle($b, $p) }
            $p += $sz
        }
        $ms.Write($b, $start, $p - $start)
        if ($id -eq 35 -and $f0 -eq 62) { $hasOn = $true }; if ($id -eq 35 -and $f0 -eq 63) { $hasOff = $true }
        if (-not $done -and $id -eq 26 -and $first -eq 'SET_CINEMATIC_SKIPSCRIPT' -and $second) {
            $x = & $blk 32 @($second); $ms.Write($x, 0, $x.Length); $x = & $blk 26 @('SET_TIMESCALE', '100'); $ms.Write($x, 0, $x.Length); $done = $true
        }
    }
    if ($done -and $hasOn -and $hasOff) { , $ms.ToArray() } else { $null }
}
function Set-SkipCutscenes($on) {
    $cd = Join-Path $DATA 'Cache\skipcin'; $list = Join-Path $cd 'list.txt'
    if (-not (Test-Path -LiteralPath $list)) {
        New-Item -ItemType Directory -Force -Path $cd | Out-Null; $names = @()
        foreach ($e in [JM]::Entries('scripts/')) {
            if ($e -notmatch '\.ibi$') { continue }; $b = [JM]::Raw($e)
            if ([Text.Encoding]::ASCII.GetString($b).IndexOf('SET_CINEMATIC_SKIPSCRIPT') -lt 0) { continue }
            $nb = Edit-SkipScript $b; if (-not $nb) { continue }
            $dst = Join-Path $cd $e.Replace('/', '\'); New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllBytes($dst, $nb); $names += $e
        }
        Set-Content -LiteralPath $list -Value $names -Encoding ASCII; Write-Log "skip cutscenes: $($names.Count) cutscene scripts prepared"
    }
    foreach ($e in Get-Content -LiteralPath $list) {
        $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        if ($on) { New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; Copy-Item -LiteralPath (Join-Path $cd $e.Replace('/', '\')) -Destination $dst -Force }
        elseif (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }
    }
}
# Realistic lightsabers: every lightsaber of the game (ext_data/sabers/*.sab, private copies) does 30x damage, for you and the enemies
$SABER_SCALE = 30
function Set-RealisticSabers($on) {
    $d = Join-Path $GAME 'base\ext_data\sabers'
    foreach ($e in [JM]::Entries('ext_data/sabers/')) {
        if ($e -notmatch '\.sab$') { continue }; $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        if (-not $on) { if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }; continue }
        $l1 = [Text.Encoding]::GetEncoding(28591); $txt = $l1.GetString([JM]::Raw($e))
        $txt = $txt -replace '(?im)^\s*damageScale2?\s+\S+\s*$', ''
        $txt = [regex]::Replace($txt, '(?m)^(\s*\w+\s*\r?\n?\s*)\{', "`$1{`r`n`tdamageScale`t$SABER_SCALE`r`n`tdamageScale2`t$SABER_SCALE")
        New-Item -ItemType Directory -Force -Path $d | Out-Null; [IO.File]::WriteAllText($dst, $txt, $l1)
    }
    # bosses and big monsters take x20, not one-hit kills (DECISIONS 2026-12-05): 1.5x health in private copies of the game's character files
    foreach ($e in [JM]::Entries('ext_data/npcs/')) {
        if ($e -notmatch '\.npc$') { continue }; $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }
        if (-not $on) { continue }
        $l1 = [Text.Encoding]::GetEncoding(28591); $txt = $l1.GetString([JM]::Raw($e)); $hit = $false
        $txt = [regex]::Replace($txt, '(?ms)^(\s*)(\w+)(\s*\{.*?^\s*\})', { param($m)
            if ($BIG_ONES -notcontains $m.Groups[2].Value) { return $m.Value }; $script:bigHit = $true
            $m.Groups[1].Value + $m.Groups[2].Value + [regex]::Replace($m.Groups[3].Value, '(?im)^(\s*health\s+)(\d+)', { param($h) $h.Groups[1].Value + [string]([int]([int]$h.Groups[2].Value * 1.5)) }) })
        if ($script:bigHit) { $script:bigHit = $false; New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllText($dst, $txt, $l1) }
    }
}
$BIG_ONES = @('Tavion', 'Tavion_new', 'Tavion_scepter', 'Tavion_sith_sword', 'alora', 'alora_dual', 'DKothos', 'VKothos', 'rosh_dark', 'Ragnos', 'boba_fett', 'Desann', 'Galak_Mech', 'Kyle_boss', 'rancor', 'mutant_rancor', 'wampa', 'atst', 'mark1', 'mark2')
# Who an ally entity is (the class names its type unless NPC_type does); $null if we leave it alone
function Get-AllyType($e) {
    $ty = $e['NPC_type']; $sf = [int]$e['spawnflags']
    switch ($e['classname']) {
        'NPC_Kyle' { if (-not ($sf -band 1)) { return 'kyle' }; return $null }
        'NPC_Luke' { return 'luke' }
        'NPC_Rosh_Penin' { if ($sf -band 1) { return $null }; if ($sf -band 2) { return 'rosh_penin_noforce' }; return 'rosh_penin' }
        'NPC_Jedi' { if ($ty) { return $ty }; if ($sf -band 7) { return $null }; return @('jedi', 'jedi2') | Get-Random }
        'NPC_Prisoner' { if ($ty) { return $ty }; if ($sf -band 1) { return $null }; return 'prisoner' }
    }
    $ty
}
# Show allies as their look-alikes (only the ones named in $keys)
function Set-LookAlikes($ents, $keys) {
    foreach ($e in $ents) {
        $c = $e['classname']; if (-not $c -or -not $c.StartsWith('NPC_')) { continue }
        $ty = Get-AllyType $e; if (-not $ty) { continue }; $k = $ty.ToLower()
        if ($keys -contains $k -and $SWAP_NAME[$k]) { $e['NPC_type'] = $SWAP_NAME[$k]; if ($c -ne 'NPC_spawner') { $e['classname'] = 'NPC_spawner'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15) } }
    }
}
# what an entity is: $null (not a fighting enemy) or @{ type; cat = force/soldier/droid; swap = can be randomized }
function Get-EnemyKind($e) {
    $c = $e['classname']; if (-not $c -or -not $c.StartsWith('NPC_')) { return $null }
    $type = $e['NPC_type']
    if (-not $type) {
        if ($c -like 'NPC_Monster_*' -or $c -eq 'NPC_MineMonster') { return @{ type = $c; cat = 'soldier'; swap = $false } }
        if ($c -like 'NPC_Droid_*') { if ($c -in 'NPC_Droid_Gonk', 'NPC_Droid_Mouse', 'NPC_Droid_R2D2', 'NPC_Droid_R5D2', 'NPC_Droid_Protocol') { return $null }; return @{ type = $c; cat = 'droid'; swap = $false } }
        $type = $CLASS_TYPE[$c]; if (-not $type) { return $null }
        if ($c -eq 'NPC_Stormtrooper' -and ([int]$e['spawnflags'] -band 8)) { $type = 'RocketTrooper' }
    }
    $n = $script:npc[$type.ToLower()]; if (-not $n -or $n.team -ne 'ENEMY') { return $null }
    $cat = $(if ($n.cls -in $FORCE_CLASSES) { 'force' } elseif ($n.cls -in $DROID_CLASSES) { 'droid' } else { 'soldier' })
    $swap = ($type.ToLower() -notin $KEEP_TYPES) -and ($n.cls -in 'STORMTROOPER', 'SWAMPTROOPER', 'IMPERIAL', 'IMPWORKER', 'RODIAN', 'WEEQUAY', 'TRANDOSHAN', 'GRAN', 'SABOTEUR', 'REBORN', 'SHADOWTROOPER')   # heavy troopers stay where the level is built for them -and -not ([int]$e['spawnflags'] -band 32)   # 32 = cutscene-only character
    @{ type = $type; cat = $cat; swap = $swap }
}
function Read-Ents($txt) {
    $l = New-Object Collections.ArrayList
    foreach ($m in [regex]::Matches($txt, '\{([^{}]*)\}')) { $e = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::OrdinalIgnoreCase); foreach ($p in [regex]::Matches($m.Groups[1].Value, '"([^"]*)"\s+"([^"]*)"')) { $e[$p.Groups[1].Value] = $p.Groups[2].Value }; [void]$l.Add($e) }
    , $l
}
function Write-Ents($l) { $sb = New-Object Text.StringBuilder; foreach ($e in $l) { [void]$sb.Append("{`n"); foreach ($k in $e.Keys) { [void]$sb.Append("`"$k`" `"$($e[$k])`"`n") }; [void]$sb.Append("}`n") }; [void]$sb.Append([char]0); $sb.ToString() }
function Remove-LevelCopies { $md = Join-Path $GAME 'base\maps'; foreach ($m in $MISSIONS + @('yavin1', 'yavin1b', 'academy1', 'yavin2')) { $p = Join-Path $md "$m.bsp"; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } } }   # only ever our copies
# Write a private copy of a level whose "end of level" goes to another level (nothing else changes)
function Set-LevelEnd($map, $next) {
    $md = Join-Path $GAME 'base\maps'; New-Item -ItemType Directory -Force -Path $md | Out-Null
    $bytes = [JM]::Raw("maps/$map.bsp"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $ents = Read-Ents ($l1.GetString($bytes, [BitConverter]::ToInt32($bytes, 8), [BitConverter]::ToInt32($bytes, 12)))
    foreach ($e in $ents) { if ($e['classname'] -eq 'target_level_change') { $e['mapname'] = $next } }
    $nb = $l1.GetBytes((Write-Ents $ents)); $pad = (4 - $bytes.Length % 4) % 4
    $out = New-Object byte[] ($bytes.Length + $pad + $nb.Length); [Array]::Copy($bytes, $out, $bytes.Length); [Array]::Copy($nb, 0, $out, $bytes.Length + $pad, $nb.Length)
    [Array]::Copy([BitConverter]::GetBytes([int]($bytes.Length + $pad)), 0, $out, 8, 4); [Array]::Copy([BitConverter]::GetBytes([int]$nb.Length), 0, $out, 12, 4)
    [IO.File]::WriteAllBytes((Join-Path $md "$map.bsp"), $out)
}
# Tutorial (DECISIONS): the game's intro series yavin1 -> yavin1b -> yavin2 (Force training), unchanged except:
# yavin1b goes straight to yavin2 (the talk-only academy1 is left out), and the end of yavin2 loads academy2,
# which the menu sees and ends the tutorial (the game would open its mission choice screen there).
# Briefing screen (Marcin 2026-12-06): built in the game itself from the game's own mission-choice screen parts
# (ui/ingamemissionselect*.menu): planet, briefing text, the character who gives the mission talking with his own
# voice line; PRESS ANYWHERE TO CONTINUE starts the level. A private menu file + a private copy of the menu list.
$BRIEF = @{   # planet shader | speaker | voice line (sound/chars/...), as in the game's own mission-choice screens
    t1_sour = 'tatooine|kyle|kyle/07kyk001'; t1_surprise = 'tatooine|kyle|kyle/04kyk001'; t1_fatal = 'bakura|luke|luke/08luk001'; t1_danger = 'Blenjeel|luke|luke/06luk001'; t1_rail = 'Core|kyle|kyle/05kyk001'
    t2_rancor = 'NarKreeta|prot|protocol/12pro001'; t2_trip = 'Zonju|prot|protocol/15pro001'; t2_wedge = 'Krildor|wedge|wedge/13wea001'; t2_rogue = 'Coruscant|kyle|kyle/14kyk001'; t2_dpred = 'Dosuun|prot|protocol/16pro001'
    t3_rift = '|luke|luke/23luk001'; t3_stamp = '|kyle|kyle/25kyk001'; t3_hevil = '|luke|luke/22luk001'; t3_byss = 'Byss|kyle|kyle/21kyk001'; t3_bounty = '|kyle|kyle/24kyk001'
}
$SPEAKER = @{   # model, skin, rect, mins, maxs (from the game's menus); Enemies: Republic uses the cutscene picks (Wedge: Imperial officer, Claude's pick)
    kyle = @('kyle', 'menu', '415 288 145 145', '15 -20 18', '60 20 55'); luke = @('luke', 'menu', '415 285 149 149', '15 -20 18', '60 20 55')
    prot = @('protocol', 'menu', '426 317 116 116', '15 -20 17', '60 20 50'); wedge = @('rebel_pilot', 'default', '426 317 116 116', '15 -20 18', '60 20 50')
}
$SPEAKER_REP = @{ kyle = @('desann', 'default'); luke = @('reborn_twin', 'default'); wedge = @('imperial', 'officer') }
function Write-Briefing($map, $mode, $swap, $after) {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    $q = { param($s) '"' + ($s -replace '"', "'") + '"' }
    $title = $(if ($mode -eq 'tutorial') { 'TUTORIAL - FORCE TRAINING' } elseif ($map -eq 'yavin1b') { 'UNKNOWN PLACE' } elseif ($MISSION_NAMES[$map]) { $MISSION_NAMES[$map].ToUpper() } else { $map.ToUpper() })
    $text = $(if ($mode -eq 'tutorial') { '@BRIEFINGS_YAVIN2' } elseif ($map -eq 'yavin1b') { & $q 'A place of a dark disturbance of the Force. Survive the battle with the Secret Sith Lord. May the Force be with you.' } elseif ($map -eq 't1_inter') { & $q 'Kyle wants to see what you have learned so far. Meet him at the Academy and show him your skills.' } else { '@BRIEFINGS_' + $map.ToUpper() })
    $b = $(if ($BRIEF[$map]) { $BRIEF[$map].Split('|') } else { @('', '', '') })
    $pic = $(if ($b[0]) { "gfx/menus/planets/$($b[0])" } else { $null })
    $shot = $(if ($map -eq 'yavin1b') { 'models/players/rosh_penin/icon_red' } elseif ($mode -eq 'tutorial') { 'levelshots/yavin2' } else { "levelshots/$map" })
    $items = @()
    $items += "itemDef { name bg style WINDOW_STYLE_SHADER rect 0 0 640 480 background `"gfx/menus/mission_back`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name grid style WINDOW_STYLE_SHADER rect 17 309 357 153 background `"gfx/menus/mission_bottomleft_grid`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name botlf style WINDOW_STYLE_SHADER rect 0 300 80 180 background `"gfx/menus/mission_bottom_left`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name stars style WINDOW_STYLE_FILLED rect 20 20 600 256 background `"gfx/menus/star_field_zoom`" backcolor 1 1 1 1 visible 1 decoration }"
    if ($pic) { $items += "itemDef { name planet style WINDOW_STYLE_FILLED rect 192 20 256 256 background `"$pic`" backcolor 1 1 1 1 visible 1 decoration }" }
    else { $items += "itemDef { name shot style WINDOW_STYLE_FILLED rect 176 44 288 216 background `"$shot`" backcolor 1 1 1 1 border 1 bordercolor 0 0 .8 1 visible 1 decoration }" }
    $items += "itemDef { name title type ITEM_TYPE_TEXT rect 20 22 600 20 text $(& $q $title) font 2 forecolor .549 .854 1 1 textscale 1 textalign ITEM_ALIGN_CENTER textalignx 300 textaligny -1 visible 1 decoration }"
    $items += "itemDef { name boxbg style WINDOW_STYLE_FILLED rect 42 314 340 120 backcolor 0 0 .35 .7 border 1 bordercolor 0 0 .8 1 visible 1 decoration }"
    $items += "itemDef { name brief type ITEM_TYPE_TEXTSCROLL rect 46 316 312 116 text $text font 4 forecolor 1 1 1 1 textscale .7 textalign ITEM_ALIGN_LEFT textalignx 0 textaligny -1 lineHeight 14 visible 1 autowrapped decoration }"
    $voice = $null
    if ($b[1]) {
        $sp = $SPEAKER[$b[1]]; $mdl = $sp[0]; $skin = $sp[1]
        if ($swap -and $SPEAKER_REP[$b[1]]) { $mdl = $SPEAKER_REP[$b[1]][0]; $skin = $SPEAKER_REP[$b[1]][1] }
        $items += "itemDef { name speaker type ITEM_TYPE_MODEL rect $($sp[2]) model_g2anim `"BOTH_STAND1_TALK2`" model_g2skin `"models/players/$mdl/model_$skin.skin`" asset_model `"models/players/$mdl/model.glm`" model_angle 180 model_g2mins $($sp[3]) model_g2maxs $($sp[4]) model_rotation 0 model_fovx 10 model_fovy 10 isCharacter 1 visible 1 decoration }"
        $voice = "sound/chars/$($b[2]).mp3"
    }
    $items += "itemDef { name press type ITEM_TYPE_TEXT rect 0 440 640 24 text `"PRESS ANYWHERE TO CONTINUE`" font 2 forecolor 1 .682 0 1 textscale 1 textalign ITEM_ALIGN_CENTER textalignx 320 textaligny -1 visible 1 decoration }"
    $go = "play `"sound/interface/button1.wav`" uiScript startmap `"$map;exec $after`""
    $items += "itemDef { name go type ITEM_TYPE_BUTTON rect 0 0 640 480 visible 1 action { $go } }"
    $open = $(if ($voice) { "stopVoice playVoice `"$voice`"" } else { 'stopVoice' })
    $menu = "{`r`nmenuDef {`r`nname `"jm_brief`" fullScreen 1 rect 0 0 640 480 visible 1 focusColor 1 1 1 1`r`nonOpen { $open }`r`nonESC { $go }`r`nonAccept { $go }`r`n" + ($items -join "`r`n") + "`r`n}`r`n}`r`n"
    [IO.File]::WriteAllText((Join-Path $ud 'jm_brief.menu'), $menu, $l1)
    $list = $l1.GetString([JM]::Raw('ui/menus.txt')); $i = $list.LastIndexOf('}')
    [IO.File]::WriteAllText((Join-Path $ud 'menus.txt'), $list.Substring(0, $i) + "`tloadMenu { `"ui/jm_brief.menu`" }`r`n}`r`n", $l1)
}
function Build-Tutorial { Remove-LevelCopies; Set-LevelEnd 'yavin1b' 'yavin2'; Set-LevelEnd 'yavin2' 'academy2' }
# Push-capable enemies away from cliffs (DECISIONS 2026-12-05, a heuristic): the level's kill zones (trigger_hurt boxes, e.g. pits
# and chasms) are read from the level file; an enemy standing within 384 units of one that lies below its feet never becomes a Force user.
function Get-KillZones($bytes, $ents) {
    $lo = [BitConverter]::ToInt32($bytes, 8 + 7 * 8); $boxes = @()
    foreach ($e in $ents) {
        if ($e['classname'] -ne 'trigger_hurt' -or $e['model'] -notmatch '^\*(\d+)$') { continue }
        $p = $lo + [int]$Matches[1] * 40; $v = 0..5 | ForEach-Object { [BitConverter]::ToSingle($bytes, $p + $_ * 4) }
        if ($v[3] - $v[0] -gt 3000 -and $v[4] - $v[1] -gt 3000) { continue }   # a floor under the whole level marks no edge in particular
        $boxes += , $v
    }
    , $boxes
}
function Test-NearDrop($e, $drops) {
    $o = @(($e['origin'] -split '\s+') | ForEach-Object { [double]$_ }); if ($o.Count -lt 3) { return $false }
    foreach ($b in $drops) { if ($o[0] -gt $b[0] - 384 -and $o[0] -lt $b[3] + 384 -and $o[1] -gt $b[1] - 384 -and $o[1] -lt $b[4] + 384 -and $b[5] -lt $o[2] + 32 -and $b[5] -gt $o[2] - 2048) { return $true } }
    $false
}
function Build-MissionLevel($map, $side, $swapCutscenes) {
    $md = Join-Path $GAME 'base\maps'; New-Item -ItemType Directory -Force -Path $md | Out-Null
    Remove-LevelCopies
    Get-NpcTable; Write-OurNpcs
    $bytes = [JM]::Raw("maps/$map.bsp"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $ofs = [BitConverter]::ToInt32($bytes, 8); $len = [BitConverter]::ToInt32($bytes, 12)
    $ents = Read-Ents ($l1.GetString($bytes, $ofs, $len))
    if ($swapCutscenes) { Set-LookAlikes $ents @($SWAP_NAME.Keys) }
    elseif ($map -eq 'yavin1b') {
        # secret mission: only one Rosh. Enemies Sith: the friendly Rosh looks like a random Jedi student of the game (Marcin);
        # Enemies Republic: like Marcin's cutscene pick (Reborn)
        if ($side -eq 'Sith') { Write-StudentRosh; foreach ($e in $ents) { if ($e['classname'] -eq 'NPC_Rosh_Penin' -and -not ([int]$e['spawnflags'] -band 1)) { $e['NPC_type'] = $(if ([int]$e['spawnflags'] -band 2) { 'jm_rosh_st_nf' } else { 'jm_rosh_st' }); $e['classname'] = 'NPC_spawner'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15) } } }
        else { Set-LookAlikes $ents @('rosh_penin', 'rosh_penin_noforce') }
    }
    # who can be randomized, and their groups (spawned together = same name; else close together)
    $cand = @(); $hooked = @{ force = 0; soldier = 0; droid = 0; none = 0 }; $drops = Get-KillZones $bytes $ents
    foreach ($e in $ents) {
        $k = Get-EnemyKind $e; if (-not $k) { continue }
        $e['jm_cat'] = $k.cat
        if ($k.swap) {
            $grp = $e['targetname']; if (-not $grp) { $o = @(($e['origin'] -split '\s+') | ForEach-Object { [double]$_ }); if ($o.Count -ge 3) { $grp = 'at ' + [Math]::Floor($o[0] / 1024) + ' ' + [Math]::Floor($o[1] / 1024) + ' ' + [Math]::Floor($o[2] / 512) } }
            $cand += @{ e = $e; g = $grp; cliff = (Test-NearDrop $e $drops) }
        }
    }
    $r = $RAND[$side]; if (-not $r) { $cand = @() }; $allForce = $map -in $ALL_FORCE
    $nF = $(if ($allForce) { $cand.Count } else { [Math]::Ceiling($cand.Count * (Get-Random -Minimum 10 -Maximum 21) / 100.0) })
    $inGrp = @{}; $made = @{ force = 0; soldier = 0 }
    foreach ($c in ($cand | Get-Random -Count $cand.Count)) {
        $e = $c.e; $g = [string]$c.g
        if ($made.force -lt $nF -and ($allForce -or ([int]$inGrp[$g] -lt 2 -and -not $c.cliff))) { $ty = $(if ((Get-Random -Maximum 10) -eq 0) { $r.elite | Get-Random } else { $r.force | Get-Random }); $inGrp[$g] = [int]$inGrp[$g] + 1; $made.force++; $e['jm_cat'] = 'force' }
        else { $ty = $r.soldier | Get-Random; $made.soldier++; $e['jm_cat'] = 'soldier' }
        $e['classname'] = 'NPC_spawner'; $e['NPC_type'] = $ty; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15)   # low flags only chose the type
    }
    # secret mission (yavin1b): the last fighter (the cultist whose death starts the ending) is the Sith Lord; his death wins, the ending cutscene never runs
    if ($map -eq 'yavin1b') { foreach ($e in $ents) { if ($e['NPC_targetname'] -eq 'cultist_01') { $e['classname'] = 'NPC_spawner'; $e['NPC_type'] = 'jm_sith_rosh'; $e['spawnflags'] = '0'; $e.Remove('NPC_target'); $e['deathscript'] = 'jm_secretwin'; $e['jm_cat'] = 'force' } } }
    # every enemy reports its death' (a script prints an invisible line the menu reads): its death script, or else the thing it fires when it dies
    $runners = @{}
    foreach ($e in $ents) {
        $cat = $e['jm_cat']; if (-not $cat) { continue }; $e.Remove('jm_cat')
        if (-not $e['deathscript']) { $e['deathscript'] = "jm_k$cat"; $hooked[$cat]++ }
        elseif (-not $e['NPC_target']) { $e['NPC_target'] = "jm_k$cat"; $runners[$cat] = 1; $hooked[$cat]++ }
        else { $hooked.none++ }
    }
    foreach ($cat in $runners.Keys) { $x = New-Object Collections.Specialized.OrderedDictionary; $x['classname'] = 'target_scriptrunner'; $x['targetname'] = "jm_k$cat"; $x['usescript'] = "jm_k$cat"; $x['count'] = '-1'; $x['origin'] = '0 0 0'; [void]$ents.Add($x) }
    # the new list goes at the end of the file; the header points to it
    $nb = $l1.GetBytes((Write-Ents $ents)); $pad = (4 - $bytes.Length % 4) % 4
    $out = New-Object byte[] ($bytes.Length + $pad + $nb.Length); [Array]::Copy($bytes, $out, $bytes.Length); [Array]::Copy($nb, 0, $out, $bytes.Length + $pad, $nb.Length)
    [Array]::Copy([BitConverter]::GetBytes([int]($bytes.Length + $pad)), 0, $out, 8, 4); [Array]::Copy([BitConverter]::GetBytes([int]$nb.Length), 0, $out, 12, 4)
    [IO.File]::WriteAllBytes((Join-Path $md "$map.bsp"), $out)
    Write-Log ("mission level {0} ({1}): {2} enemies changed ({3} soldiers, {4} Force users); death reports: {5} Force, {6} soldiers, {7} droids, {8} not counted{9}" -f $map, $side, $cand.Count, $made.soldier, $made.force, $hooked.force, $hooked.soldier, $hooked.droid, $hooked.none, $(if ($swapCutscenes) { '; cutscene swap on' }))
}# the secret duel's Sith Rosh: the game's bot list (from your install) plus our one entry, as a private copy
$FFA_SIZE = @{ 'mp/ffa1' = 0; 'mp/ffa2' = 1; 'mp/ffa3' = 1; 'mp/ffa4' = 1; 'mp/ffa5' = 2 }   # map size from the level's bounds (Vjun Sentinel small ... Taspir 2 large)
$SECRET_DUEL_MAPS = @('mp/duel3', 'mp/duel4', 'mp/duel10', 'mp/duel2')   # Imperial Shaft, Imperial Control Room, Vjun Fuel Processing, Generator Room
function Write-BotList {
    $d = Join-Path $GAME 'base\botfiles'; New-Item -ItemType Directory -Force -Path $d | Out-Null
    $l1 = [Text.Encoding]::GetEncoding(28591); $txt = $l1.GetString([JM]::Raw('botfiles/bots.txt'))
    $txt += "`r`n{`r`nname`t`t`"Sith Rosh`"`r`nmodel`t`trosh_penin/red`r`ncolor1`t`t0`r`ncolor2`t`t0`r`nsaber1`t`t`"single_9`"`r`nsaber2`t`t`"none`"`r`npersonality`t/botfiles/Tavion.jkb`r`n}`r`n"   # Rosh's looks, red saber, Tavion's fighting style
    [IO.File]::WriteAllText((Join-Path $d 'bots.txt'), $txt, $l1)
}
function Start-Mode($mode) {
    $secret = $false
    $side = $st.enemy; if ($side -eq 'Random') { $side = @('Sith', 'Republic') | Get-Random; Write-Log "enemies: random -> $side" }   # Enemies: Random picks a side for each match
    try { Set-RealisticSabers ([bool]$st.realsaber) } catch { Write-Log "realistic lightsabers: $_" }
    $music.Pause()
    $diff = $st.diff; $map = $null
    if ($mode -in 'mission', 'tutorial') {
        $map = $(if ($mode -eq 'tutorial') { 'yavin1' } else { Get-Pool $MISSIONS 'off_m' | Get-Random })
        if ($mode -eq 'mission' -and $st.w_mission -ge 10 -and (Get-Random -Maximum 1000) -eq 0) { $map = 'yavin1b'; Write-Log 'secret mission' }   # secret mission: after 10 won missions, weight 1 against 999 for the normal pool (Marcin: 0.1%)
        $char = Get-CharArgs $mode
        if ($env:JM_TESTMAP -and $mode -eq 'mission') { $map = $env:JM_TESTMAP }   # automatic tests only
        Set-SkipCutscenes ([bool]$st.skipcin)
        if ($mode -eq 'mission') { Build-MissionLevel $map $side ($side -eq 'Republic') } else { Build-Tutorial }
        # our level scripts (Mod\scripts\*.IBI) into the private copy
        $sd = Join-Path $DATA 'Mod\scripts'; if (Test-Path -LiteralPath $sd) { $gd = Join-Path $GAME 'base\scripts'; New-Item -ItemType Directory -Force -Path $gd | Out-Null; Copy-Item -Path (Join-Path $sd '*.IBI') -Destination $gd -Force }
        $buy = $null; if ($mode -eq 'mission') { $buy = Use-MissionPurchases $map }   # the training keeps the purchases for later
        $cfg = "set logfile 2`r`nset developer 1`r`nset com_maxfps 85`r`nset g_dismemberment 3`r`n"   # a fixed frame rate (jumps and physics depend on it in this engine); dismemberment on (DESIGN)
        $after = ''   # what runs once the level is up (jm_after.cfg)
        if ($buy -and ($buy.give -or $buy.ask)) {
            # after the level is up (loading a level switches cheats off): ask the levels, then run jm_give.cfg (the menu rewrites it once it read the answers), then cheats off
            [void](Write-GiveCfg $buy @{})
            $after += "wait 200`r`nhelpusobi 1`r`nwait 30`r`n" + (($buy.ask | ForEach-Object { "$_`r`n" }) -join '') + "wait 150`r`nexec jm_give.cfg`r`nwait 100`r`nhelpusobi 0`r`n"
        }
        if ($env:JM_TESTCFG) { $after += $env:JM_TESTCFG.Replace(';', "`r`n") + "`r`n" }   # automatic tests only
        Set-Content -LiteralPath (Join-Path $GAME 'base\jm_after.cfg') -Value $after -Encoding ASCII
        # the briefing screen starts the level when the player clicks (automatic tests can skip it with JM_NOBRIEF)
        if ($env:JM_NOBRIEF) { $cfg += "map $map`r`nexec jm_after.cfg`r`n" } else { Write-Briefing $map $mode ($mode -eq 'mission' -and $side -eq 'Republic') 'jm_after.cfg'; $cfg += "uimenu jm_brief`r`n" }
        $p = Start-JA 'jasp.exe' 'jm_start.cfg' $cfg "+set g_spskill $diff $char"
    } else {
        if (-not $script:pick -or $script:pick.mode -ne $mode) { $script:pick = Get-ArenaPick $mode }; $map = $script:pick.map; $skill = $diff + 2   # bot skill 2-5 from Difficulty
        $sz = Get-ScreenSize
        foreach ($u in 'menus.txt', 'jm_brief.menu') { $up = Join-Path $GAME "base\ui\$u"; if (Test-Path -LiteralPath $up) { Remove-Item -LiteralPath $up -Force } }   # the mission briefing's private menu files are single player only
        # our multiplayer rules (Mod\jm_rules.pk3, built from Rules/): owned weapons and powers, kill target, lives, Duel Arena waves
        $pk = Join-Path $DATA 'Mod\jm_rules.pk3'; $useRules = Test-Path -LiteralPath $pk
        if ($useRules) {
            Copy-Item -LiteralPath $pk -Destination (Join-Path $GAME 'base\jm_rules.pk3') -Force
            $lo = Use-Purchases   # what is always yours + what was bought; the shop is emptied
            # our HUD (vm/cgame.qvm) only if this rules file has one
            $z = [IO.Compression.ZipFile]::OpenRead($pk); $hasHud = [bool]($z.Entries | Where-Object { $_.FullName.Replace('\', '/') -eq 'vm/cgame.qvm' }); $z.Dispose()
            $rules = "+set vm_game 1 +set vm_cgame $([int]$hasHud) +set sv_pure 0 +set jm_weapons $($lo[0]) +set jm_force $($lo[1]) +set jm_skill $skill +set jm_money $($st.credits) +set jm_pool `"$($BOTS[$side] -join '|')`""   # weapon bits; 18 digits, one level 0-3 per force power
            if ($mode -eq 'ffa') {
                # Free Arena: 5 to 7 bots fight everyone; the player needs 15-30 kills and has 5 lives
                $gt = 0; $team = 'free'; $sz3 = $FFA_SIZE[$map]; if ($null -eq $sz3) { $sz3 = 1 }; $n = 5 + $sz3   # by map size (DECISIONS): small 5 bots / 15-20 kills, medium 6 / 20-25, large 7 / 25-30
                $rules += " +set jm_mode 1 +set jm_target $(Get-Random -Minimum (15 + 5 * $sz3) -Maximum (21 + 5 * $sz3)) +set jm_lives 5 +set fraglimit 0"
            } else {
                # Duel Arena: the rules send waves of 1-3 enemies (all on the red team, so they don't fight each other); 10 or 15 kills, 3 lives
                $gt = 6; $team = 'blue'; $n = 0; $target = @(10, 15) | Get-Random; if ($env:JM_TESTTARGET) { $target = [int]$env:JM_TESTTARGET }   # automatic tests only
                # secret duel (DECISIONS): after 10 won Duel Arenas, sometimes Sith Rosh comes alone as the last wave, on an Empire map
                if ($script:pick.secret) { $secret = $true; $target++; $rules += ' +set jm_boss "Sith Rosh"'; Write-Log 'secret duel' }
                $rules += " +set jm_mode 2 +set jm_target $target +set jm_lives 3 +set fraglimit 0 +set g_teamForceBalance 0"
            }
        } else {
            # without our rules file: plain Free For All / Duel
            $gt = $(if ($mode -eq 'ffa') { 0 } else { 3 }); $team = 'free'; $n = $(if ($mode -eq 'ffa') { Get-Random -Minimum 5 -Maximum 8 } else { 3 })
            $rules = $(if ($mode -eq 'ffa') { '+set fraglimit 20' } else { '+set fraglimit 1 +set duel_fraglimit 10' })
        }
        Write-BotList
        $botCmds = ''
        if ($n) { $pool = @($BOTS[$side] | Get-Random -Count 99); while ($pool.Count -lt $n) { $pool += $BOTS[$side] | Get-Random }; $botCmds = ($pool[0..($n - 1)] | ForEach-Object { "addbot `"$_`" $skill" }) -join "`r`n" }
        # multiplayer crashes if it starts in a custom (widescreen) mode, so it starts small and switches after the map is up (tested)
        $cfg = "set logfile 2`r`nset g_log games.log`r`nset g_logSync 1`r`nset com_maxfps 85`r`nset g_dismember 100`r`nset cg_dismember 2`r`nmap $map`r`nwait 200`r`n$botCmds`r`nset r_mode -1`r`nset r_customwidth $($sz[0])`r`nset r_customheight $($sz[1])`r`nset r_fullscreen $(1 - $st.windowed)`r`nvid_restart`r`nwait 100`r`nteam $team`r`n"
        if ($env:JM_TESTCFG) { $cfg += $env:JM_TESTCFG.Replace(';', "`r`n") + "`r`n" }   # automatic tests only: extra game commands
        $p = Start-JA 'jamp.exe' 'jm_start.cfg' $cfg "+set fs_homepath `"$GAME`" +set g_gametype $gt +set timelimit 0 +set g_doWarmup 0 +set g_weaponDisable 524279 +set g_duelWeaponDisable 524279 +set g_spskill $skill +set g_forcerespawn 3 +set name Player +set model $($st.ch_model) +set char_color_red $($st.ch_r) +set char_color_green $($st.ch_g) +set char_color_blue $($st.ch_b) +set saber1 $($st.saber) +set color1 $([array]::IndexOf(@($SABER_COLORS | ForEach-Object { $_.n }), $st.saber_color)) $rules"   # back in 3 s after a death
    }    $script:run = @{ p = $p; mode = $mode; map = $map; seen = 0; done = $false; kills = 0; earned = 0; won = $false; died = $false; started = (Get-Date); endAt = $null; rules = ($mode -in 'ffa', 'duel' -and $useRules); secret = [bool]$secret; buy = $buy; lvSeen = @{}; gave = $false; kf = 0; ks = 0; kd = 0 }
    $script:pick = $null; $form.Hide()
}
# the last picture of a mission for the end screen (the game can't be asked for one from outside, so the screen is copied)
function Save-ScreenShot {
    if (-not $st.windowed) { return }   # a full screen game can't be copied (tested: the copy shows an old picture)
    try {
        $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $bm = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($bm); $g.CopyFromScreen($b.X, $b.Y, 0, 0, $bm.Size); $g.Dispose()
        $d = Join-Path $GAME 'base\screenshots'; New-Item -ItemType Directory -Force -Path $d | Out-Null; $bm.Save((Join-Path $d 'jm_end.jpg'), [Drawing.Imaging.ImageFormat]::Jpeg); $bm.Dispose()
    } catch { Write-Log "no end picture: $_" }
}
function Read-New($file) { if (-not (Test-Path -LiteralPath $file)) { return '' }; $fs = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite'); try { if ($fs.Length -le $script:run.seen) { return '' }; $fs.Position = $script:run.seen; $sr = New-Object IO.StreamReader($fs); $t = $sr.ReadToEnd(); $script:run.seen = $fs.Length; $t } finally { $fs.Close() } }
function Watch-Game {
    $gm = $script:run; if (-not $gm) { return }
    if ($gm.mode -in 'ffa', 'duel') {
        $t = Read-New (Join-Path $GAME 'base\games.log')
        if ($gm.rules) { $gm.kills += [regex]::Matches($t, 'JM_Kill: ').Count; foreach ($em in [regex]::Matches($t, 'JM_(?:Kill|End): .*earned (\d+)')) { $gm.earned = [int]$em.Groups[1].Value }; if ($t -match 'JM_End: (won|lost)') { $gm.won = ($Matches[1] -eq 'won'); $gm.died = -not $gm.won }; if ($t -match 'JM_End: won.* secret') { $gm.secretWon = $true } }   # our rules count the kills that pay
        else { foreach ($m in [regex]::Matches($t, 'Kill: (\d+) (\d+) \d+:')) { if ($m.Groups[1].Value -eq '0' -and $m.Groups[2].Value -ne '0') { $gm.kills++ } } }
        if (-not $gm.endAt -and $t -match 'Exit: ') {
            $gm.endAt = [datetime]::Now.AddSeconds(5)
            $sc = [regex]::Matches($t, 'score: (-?\d+)\s+ping: \d+\s+client: (\d+)') | ForEach-Object { @{ s = [int]$_.Groups[1].Value; c = $_.Groups[2].Value } }
            if ($sc -and -not $gm.rules) { $top = ($sc | Sort-Object { $_.s } -Descending)[0]; $gm.won = ($top.c -eq '0') }
        }
    } else {
        $t = Read-New (Join-Path $GAME 'base\qconsole.log')
        if (-not $gm.endAt -and $gm.mode -eq 'mission' -and $t -match '(?m)(mapname|Server:)\s*academy') { $gm.won = $true; $gm.endAt = [datetime]::Now.AddSeconds(1) }
        if (-not $gm.endAt -and $gm.mode -eq 'tutorial' -and $t -match '(?m)^Server:\s*academy2') { $gm.won = $true; $gm.endAt = [datetime]::Now; Write-Log 'tutorial finished' }
        if ($gm.mode -eq 'mission') {
            # deaths our level copy reports (invisible center lines), and the player's own death (the game switches to its "death" music)
            foreach ($m in [regex]::Matches($t, 'cp "\^(\d)\^(\d)\^\d"')) { switch ($m.Groups[1].Value + $m.Groups[2].Value) { '12' { $gm.kf++ } '23' { $gm.ks++ } '34' { $gm.kd++ } '56' { if (-not $gm.endAt) { $gm.won = $true; $gm.secretWon = $true; $gm.endAt = [datetime]::Now.AddSeconds(4); Write-Log 'secret Sith Lord defeated' } } } }
            if (-not $gm.endAt -and -not $gm.won -and $t -match 'cs \d+ "death"') { $gm.died = $true; $gm.endAt = [datetime]::Now.AddSeconds(3); Write-Log 'player died (one life)' }
        }
        if ($gm.buy -and $gm.buy.ask) {
            foreach ($m in [regex]::Matches($t, 'Current (\w+) level is (\d+)')) { $k = $SP_DESC[$m.Groups[1].Value]; if ($k) { $gm.lvSeen[$k] = [int]$m.Groups[2].Value } }
            if ($gm.lvSeen.Count -ge $gm.buy.ask.Count -and -not $gm.gave) { $gm.gave = $true; $c = Write-GiveCfg $gm.buy $gm.lvSeen; Write-Log ("mission levels before: {0}; giving: {1}" -f (($gm.lvSeen.Keys | ForEach-Object { "$_ $($gm.lvSeen[$_])" }) -join ', '), ($c -join '; ')) }
        }
    }
    if ($gm.endAt -and [datetime]::Now -gt $gm.endAt -and -not $gm.p.HasExited) { if ($gm.mode -eq 'mission') { Save-ScreenShot }; $gm.p.Kill() }
    if ($gm.p.HasExited) { End-Game }
}
function End-Game {
    $gm = $script:run; $script:run = $null
    $earn = 0; $rows = @(); $title = 'GAME OVER'; $tc = $WHITE
    if ($gm.mode -in 'ffa', 'duel') {
        if ($gm.rules) { $earn += $gm.earned }   # our rules rolled the money (it was shown in the game)
        else { for ($i = 0; $i -lt $gm.kills; $i++) { $earn += $rnd.Next(10, 16) }; if ($gm.won) { $earn += $(if ($gm.mode -eq 'ffa') { 300 } else { 200 }) } }
        $st.k_force += $gm.kills
        if ($gm.won) { $st.w_arena++; if ($gm.mode -eq 'duel') { $st.w_duel++ }; $title = $(if ($gm.secretWon) { 'SECRET SITH LORD DEFEATED' } else { 'ARENA CLEARED' }); $tc = $GOLD } elseif ($gm.died) { $title = 'YOU DIED'; $tc = $RED2 } else { $title = 'MATCH OVER'; $tc = $WHITE }
        $rows += @{ t = ("Kills: {0}" -f $gm.kills); c = $WHITE }
    } elseif ($gm.mode -eq 'mission') {
        # money for kills (DESIGN: Force users 10-15, soldiers 3-6, droids 2-4) and 300 for the mission
        for ($i = 0; $i -lt $gm.kf; $i++) { $earn += $rnd.Next(10, 16) }; for ($i = 0; $i -lt $gm.ks; $i++) { $earn += $rnd.Next(3, 7) }; for ($i = 0; $i -lt $gm.kd; $i++) { $earn += $rnd.Next(2, 5) }
        $st.k_force += $gm.kf; $st.k_soldier += $gm.ks; $st.k_droid += $gm.kd; $gm.kills = $gm.kf + $gm.ks + $gm.kd
        if ($gm.won) { $earn += $(if ($gm.secretWon) { 1000 } else { 300 }); $st.w_mission++; $title = $(if ($gm.secretWon) { 'SECRET SITH LORD DEFEATED' } else { 'MISSION CLEARED' }); $tc = $GOLD } elseif ($gm.died) { $title = 'YOU DIED'; $tc = $RED2 } else { $title = 'MISSION OVER'; $tc = $WHITE }
        $rows += @{ t = ("Force users {0}   Soldiers {1}   Droids {2}" -f $gm.kf, $gm.ks, $gm.kd); c = $WHITE }
    } elseif ($gm.mode -eq 'tutorial') {
        if ($gm.won) { $title = 'TRAINING COMPLETE'; $tc = $GOLD } else { $title = 'TRAINING OVER'; $tc = $WHITE }
    }
    $st.credits += $earn
    $rows += @{ t = ("+{0}" -f $earn); c = $YEL; money = $true }
    $rows += @{ t = [string]::Format([Globalization.CultureInfo]::InvariantCulture, 'Total {0:N0}', $st.credits); c = $GOLD; money = $true }
    # the match's last screenshot (our rules take one when the arena ends)
    $shot = Get-ChildItem -LiteralPath (Join-Path $GAME 'base\screenshots') -Filter *.jpg -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $gm.started } | Sort-Object LastWriteTime | Select-Object -Last 1
    $script:result = @{ title = $title; color = $tc; rows = $rows; shot = $(if ($shot) { $shot.FullName }) }
    Save-Stats; Write-Log ("game over mode={0} map={1} kills={2} won={3} earned={4}" -f $gm.mode, $gm.map, $gm.kills, $gm.won, $earn)
    $script:menuBmp = Build-Menu
    Set-View 'end'
    $form.Show(); [void][JM]::ShowWindow($form.Handle, 5); $form.Activate(); if ($st.music) { $music.Play() }
}

# arena map (and secret duel) are picked before the briefing, so the briefing shows the right place
function Get-ArenaPick($mode) {
    $secret = $false
    if ($mode -eq 'ffa') { $map = Get-Pool $FFA 'off_f' | Get-Random }
    else {
        $map = Get-Pool $DUEL 'off_d' | Get-Random
        # secret duel (DECISIONS): after 10 won Duel Arenas, sometimes Sith Rosh comes alone as the last wave, on an Empire map
        if ($st.w_duel -ge 10 -and ((Get-Random -Maximum 4) -eq 0 -or $env:JM_TESTSECRET)) { $secret = $true; $map = $SECRET_DUEL_MAPS | Get-Random }
    }
    @{ mode = $mode; map = $map; secret = $secret }
}
function Start-Brief { $m = $script:pick.mode; Set-View 'menu'; try { Start-Mode $m } catch { $script:pick = $null; Write-Log ("start failed: $_ at " + $_.InvocationInfo.PositionMessage); $form.Show(); if ($st.music) { $music.Play() }; Show-Note @((Line 'COULD NOT START' 34 $RED2), (Line 'Details are in launcher.log.' 20 $WHITE $ergo)) 4 } }
$form.Add_MouseClick({
        $ev = $_; $b = Find-Button $ev; if (-not $b) { return }; $sndClick.Fire()
        if ($script:view -eq 'end') { Set-View 'menu'; return }
        if ($script:view -eq 'brief') { Start-Brief; return }
        if ($script:view -eq 'shop') { if ($b.id -eq 'back') { Set-View 'menu' } else { Invoke-ShopClick $b.id }; return }
        if ($script:view -eq 'set') { if ($b.id -eq 'back') { Set-View 'menu' } else { Invoke-SettingsClick $b.id }; return }
        if ($script:view -eq 'char') { if ($b.id -eq 'back') { Set-View 'menu' } else { Invoke-CharClick $b.id }; return }
        switch ($b.id) {
            'diff' { $d = $(if ($ev.X / $script:Z -lt 160) { -1 } else { 1 }); $st.diff = [Math]::Max(0, [Math]::Min(3, $st.diff + $d)); Save-Stats; $script:menuBmp = Build-Menu }
            'enemy' { $st.enemy = $(switch ($st.enemy) { 'Sith' { 'Republic' } 'Republic' { 'Random' } default { 'Sith' } }); Save-Stats; $script:menuBmp = Build-Menu }
            'reset' {
                $a = [Windows.Forms.MessageBox]::Show("Erase all your stats (kills, wins and credits)? This can't be undone.", 'Reset Stats', 'YesNo', 'Warning')
                if ($a -eq 'Yes') { foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'w_duel', 'buy_w') { $st[$k] = 0 }; $st.buy_f = ''; Save-Stats; $script:menuBmp = Build-Menu }
            }
            { $_ -in 'ffa', 'duel' } { $script:pick = Get-ArenaPick $b.id; Set-View 'brief' }
            { $_ -in 'mission', 'tutorial' } { try { Start-Mode $b.id } catch { Write-Log ("start failed: $_ at " + $_.InvocationInfo.PositionMessage); $form.Show(); if ($st.music) { $music.Play() }; Show-Note @((Line 'COULD NOT START' 34 $RED2), (Line 'Details are in launcher.log.' 20 $WHITE $ergo)) 4 } }
            'shop' { Set-View 'shop' }
            'character' { Set-View 'char' }
            'settings' { Set-View 'set' }
            'credits' { Show-Note @((Line 'JEDI MILLENIUM' 34 $GOLD), (Line 'by Marcin Tomala' 22 $WHITE $ergo), (Line 'Uses your own copy of Star Wars' 18 $GREY $ergo), (Line 'Jedi Knight: Jedi Academy (Raven / LucasArts)' 18 $GREY $ergo)) 6 }
            'exit' { $form.Close() }
        }
    })
$form.KeyPreview = $true
$form.Add_KeyDown({ if ($script:view -eq 'brief') { if ($_.KeyCode -eq 'Escape') { $sndClick.Fire(); $script:pick = $null; Set-View 'menu' } elseif ($_.KeyCode -in 'Return', 'Space') { $sndClick.Fire(); Start-Brief }; return }; if ($_.KeyCode -in 'Escape', 'Return', 'Space' -and $script:view -eq 'end') { $sndClick.Fire(); Set-View 'menu'; return }; if ($_.KeyCode -eq 'Escape' -and $script:view -in 'shop', 'char', 'set') { $sndClick.Fire(); Set-View 'menu' } })
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 50
$timer.Add_Tick({
        if ($script:run) { Watch-Game; return }
        foreach ($p in $parts) { $p.y -= $p.v; if ($p.y -lt -10) { $p.y = $LH + 10; $p.x = $rnd.NextDouble() * $LW } }
        if ($st.music -and $music.NaturalDuration.HasTimeSpan -and $music.Position -ge $music.NaturalDuration.TimeSpan) { $music.Position = [TimeSpan]::Zero; $music.Play() }
        $form.Invalidate()
    })
$timer.Start()
Write-Log 'menu up'
if ($env:JM_TESTBRIEF) { $script:pick = Get-ArenaPick $env:JM_TESTBRIEF; Set-View 'brief'; $script:briefBmp.Save((Join-Path $DATA 'brief_test.png')); Write-Log 'test: arena briefing saved' }   # automatic tests only
if ($env:JM_TESTVIEW -eq 'char') { Set-View 'char'; $script:charBmp.Save((Join-Path $DATA 'char_test.png')); Write-Log 'test: character screen saved' }   # automatic tests only
if ($env:JM_TESTSTART) { $form.Add_Shown({ Start-Mode $env:JM_TESTSTART }) }   # automatic tests only: start a mode right away
[Windows.Forms.Application]::Run($form)
$music.Close()
