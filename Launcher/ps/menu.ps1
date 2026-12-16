# Jedi Millennium main menu (portrait window). Runs as "Jedi Millennium Data\Mod\menu.txt"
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
  [System.Runtime.InteropServices.DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [System.Runtime.InteropServices.DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid); [System.Runtime.InteropServices.DllImport("user32.dll")] static extern void keybd_event(byte k, byte s, int f, IntPtr e);
  public static int ForegroundPid(){ uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return (int)p; }
  public static void BringBack(IntPtr h){ if(IsIconic(h)) ShowWindow(h,9); keybd_event(0x12,0,0,IntPtr.Zero); SetForegroundWindow(h); keybd_event(0x12,0,2,IntPtr.Zero); }   // a tapped Alt lets a background program hand focus back
  public static void Open(string baseDir){ foreach(var f in Directory.GetFiles(baseDir,"assets*.pk3")){ var z=ZipFile.OpenRead(f); foreach(var e in z.Entries) idx[e.FullName.ToLower()]=e; } }
  public static byte[] Raw(string p){ var e=idx[p.ToLower()]; using(var s=e.Open()) using(var m=new MemoryStream()){ s.CopyTo(m); return m.ToArray(); } }
  // Screen brightness (Ania 2026-12-07): the game raises the screen's brightness curve and puts it back only when it closes by itself.
  // When our menu ends a game (end of a mission) the curve stayed bright, so the menu keeps the curve from before the game and puts it back.
  [System.Runtime.InteropServices.DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h); [System.Runtime.InteropServices.DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
  [System.Runtime.InteropServices.DllImport("gdi32.dll")] static extern bool GetDeviceGammaRamp(IntPtr dc, ushort[] r); [System.Runtime.InteropServices.DllImport("gdi32.dll")] static extern bool SetDeviceGammaRamp(IntPtr dc, ushort[] r);
  static ushort[] gamma;
  public static void SaveGamma(){ var r=new ushort[768]; var dc=GetDC(IntPtr.Zero); bool ok=GetDeviceGammaRamp(dc,r); ReleaseDC(IntPtr.Zero,dc); if(!ok) return; if(r[128]>36000||r[384]>36000||r[640]>36000){ for(int i=0;i<256;i++){ r[i]=r[i+256]=r[i+512]=(ushort)(i*257); } dc=GetDC(IntPtr.Zero); SetDeviceGammaRamp(dc,r); ReleaseDC(IntPtr.Zero,dc); } gamma=r; }   // a curve left bright by an earlier game becomes the normal one (and is put back on the screen at once)
  public static int Ramp(){ var r=new ushort[768]; var dc=GetDC(IntPtr.Zero); bool ok=GetDeviceGammaRamp(dc,r); ReleaseDC(IntPtr.Zero,dc); return ok ? r[128] : -1; }
  public static void RestoreGamma(){ if(gamma==null) return; var dc=GetDC(IntPtr.Zero); SetDeviceGammaRamp(dc,gamma); ReleaseDC(IntPtr.Zero,dc); }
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
} catch { Write-Log ("menu start failed: " + $_); [System.Windows.Forms.MessageBox]::Show("Jedi Millennium couldn't start its menu.`n`n$_", 'Jedi Millennium') | Out-Null; exit 1 }
# One menu at a time (Ania 2026-12-16): starting Jedi Millennium again while a game was open made a 2nd menu, and its
# mission then failed to start (the open game holds its log file). A 2nd start now brings the open game or menu to the front.
function Get-OpenGame { @(Get-Process jasp, jamp -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -and $_.Path.StartsWith($GAME, [StringComparison]::OrdinalIgnoreCase) } catch { $false } }) }
$script:oneMenu = New-Object Threading.Mutex($false, 'Local\JediMillennium.Menu')
$owned = $false; try { $owned = $script:oneMenu.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned = $true }   # abandoned: the last menu was closed by force
if (-not $owned) {
    $w = @(Get-OpenGame | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }) + @(Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID -and $_.MainWindowTitle -eq 'Jedi Millennium' -and $_.MainWindowHandle -ne [IntPtr]::Zero })
    if ($w.Count) { try { [JM]::BringBack($w[0].MainWindowHandle) } catch { } }
    Write-Log "already open: brought $(if ($w.Count) { $w[0].ProcessName } else { 'nothing' }) to the front"
    exit 0
}

# ---------------------------------------------------------------- stats
$STATS = Join-Path $DATA 'stats.txt'
$st = @{ credits = 0; k_force = 0; k_soldier = 0; k_droid = 0; w_mission = 0; w_arena = 0; w_duel = 0; diff = 1; enemy = 'Sith'; buy_w = 0; buy_f = ''; ch_model = 'jedi_zf'; ch_head = 'head_c1'; ch_torso = 'torso_f1'; ch_lower = 'lower_d1'; ch_r = 255; ch_g = 235; ch_b = 40; saber_color = 'green'; saber = 'single_1'; off_m = ''; off_f = ''; off_d = ''; music = 1; windowed = 0; skipcin = 0; realsaber = 0; morefu = 0; pool_v = 0; set_tab = 'game'; limbs = 1; subs = 1; fov = 90; res = 'desktop'; dist = 1; gamma = 10; glow = 1; shadows = 2; vsync = 0; fps = 85; vol = 5; mvol = 3; vvol = 10; sens = 5; invert = 0; shop_tab = 'force'; saber_type = 'single'; saber2 = ''; saber2_color = 'yellow' }
if (Test-Path -LiteralPath $STATS) { foreach ($l in Get-Content -LiteralPath $STATS) { $kv = $l.Split('=', 2); if ($kv.Count -eq 2) { $st[$kv[0]] = $kv[1] } } }
foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'w_duel', 'diff', 'buy_w', 'ch_r', 'ch_g', 'ch_b', 'music', 'windowed', 'skipcin', 'realsaber', 'morefu', 'pool_v', 'limbs', 'subs', 'fov', 'dist', 'gamma', 'glow', 'shadows', 'vsync', 'fps', 'vol', 'mvol', 'vvol', 'sens', 'invert') { $st[$k] = [int]$st[$k] }
# new defaults for players who already have a stats file (Ania 2026-12-06/07): field of view 90; More Force users on, then off again with subtitles on (third list)
if ([int]$st.set_v -lt 1) { $st.fov = 90; $st.set_v = 1 }
if ([int]$st.set_v -lt 2) { $st.morefu = 1; $st.set_v = 2 }
if ([int]$st.set_v -lt 3) { $st.morefu = 0; $st.subs = 1; $st.set_v = 3 }
if ([int]$st.set_v -lt 4) { $st.gamma = 8; $st.set_v = 4 }   # fourth list: Brightness 8
if ([int]$st.set_v -lt 5) { if (($null -eq $st.key_force -or $st.key_force -eq 'F') -and ($null -eq $st.key_cam -or $st.key_cam -eq 'V')) { $st.key_force = 'F V'; $st.key_cam = 'B' }; $st.set_v = 5 }   # V also uses the Force; camera on B (only if those two keys were never changed)
if ([int]$st.set_v -lt 6) { $st.gamma = 10; $st.set_v = 6 }   # Ania 2026-12-08: Brightness back to the original (1.0)
$st.Remove('weapons'); $st.Remove('force')   # old test keys, replaced by the Shop's buy_w / buy_f
function Save-Stats { Set-Content -LiteralPath $STATS -Value ($st.Keys | Sort-Object | ForEach-Object { "$_=$($st[$_])" }) -Encoding ASCII }

# ---------------------------------------------------------------- art and sounds (from the player's install)
$ergo = New-Object JFont 'ergoec'; $hope = New-Object JFont 'anewhope'
$C = [Drawing.Color]
$GOLD = $C::FromArgb(245, 197, 66); $YEL = $C::FromArgb(255, 255, 0); $WHITE = $C::FromArgb(235, 235, 235)
$GREY = $C::FromArgb(185, 185, 195); $OBJ_BLUE = $C::FromArgb(140, 218, 255)   # objectives on the end screen: the blue of the game's mission titles, apart from the white kill lines
 $BLUE = $C::FromArgb(120, 150, 255); $RED2 = $C::FromArgb(220, 90, 90)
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
$END_SFX = @{ line = 'sound/interface/menuroam.mp3'; stamp = 'sound/interface/button1.mp3' }   # end screen: each line coming in, and each DONE / FAILED and the title
$sndLine = New-Sound $END_SFX.line 0.5; $sndStamp = New-Sound $END_SFX.stamp 0.5
$music = New-Object System.Windows.Media.MediaPlayer
# Settings > Sound applies to this menu too (Ania 2026-12-08): effects from Sound effects, music from Music (the old fixed levels sit at the defaults 5 and 3)
function Set-MenuVolumes { $sndClick.Volume = [Math]::Min(1.0, 0.064 * $st.vol); $sndHover.Volume = 0.04 * $st.vol; $sndLine.Volume = [Math]::Min(1.0, 0.06 * $st.vol); $sndStamp.Volume = [Math]::Min(1.0, 0.07 * $st.vol);   # Ania 2026-12-09: button sounds 60% quieter (were 0.16 and 0.1)
    $music.Volume = [Math]::Min(1.0, 0.35 * $st.mvol / 3) }
# End screen music (Ania 2026-12-10), Jedi Academy's own: a win plays the closing credits theme; a death or a failed mission plays
# the game's short death music, then the dark Korriban music. The last track repeats; the menu music comes back on Continue.
$END_MUSIC = @{ won = @('music/endcredits.mp3'); lost = @('music/death_music.mp3', 'music/kor_dark/korrib_dark_explore.mp3') }
$endMus = New-Object System.Windows.Media.MediaPlayer; $script:endQueue = @()
function Start-EndMusic($r) {
    $q = $(if ($r.won) { $END_MUSIC.won } elseif ($r.lost) { $END_MUSIC.lost } else { @() })
    if (-not $st.music -or -not $q) { if ($st.music) { $music.Play() }; return }   # quitting a match keeps the menu music
    $script:endQueue = @($q | Where-Object { [JM]::Has($_) }); if (-not $script:endQueue) { $music.Play(); return }
    Start-NextEndTrack
}
function Start-NextEndTrack {
    $p = $script:endQueue[0]; if ($script:endQueue.Count -gt 1) { $script:endQueue = @($script:endQueue | Select-Object -Skip 1) }
    try { $endMus.Open([Uri](Get-Cached $p)); $endMus.Volume = $music.Volume; $endMus.Play() } catch { Write-Log "no end music $p : $_" }
}
function Stop-EndMusic { $endMus.Stop(); $endMus.Close(); $script:endQueue = @(); if ($st.music) { $music.Play() } }
try { $music.Open([Uri](Get-Cached 'music/yavin2/yavtemp2_explore.mp3')); Set-MenuVolumes; if ($st.music) { $music.Play() } } catch { Write-Log "no music: $_" }   # menu music: the Jedi temple's quiet music, calmer (Ania, fifth list)

# ---------------------------------------------------------------- layout (600 x 1000 design units)
$LW = 600; $LH = 1000
$DIFFS = @('Padawan', 'Jedi', 'Jedi Knight', 'Jedi Master')
$MISSIONS = @('t1_fatal', 't1_rail', 't1_sour', 't1_surprise', 't2_dpred', 't2_rancor', 't2_rogue', 't2_wedge',
    't3_byss', 't3_hevil', 't3_rift', 't3_stamp', 'hoth2', 'hoth3', 'vjun1', 'vjun2', 'vjun3', 'taspir1', 'kor1', 'kor2', 't3_bounty', 't1_danger')
$FFA = @('mp/ffa1', 'mp/ffa2', 'mp/ffa3', 'mp/ffa4', 'mp/ffa5')
# Mission end screen objectives (Ania 2026-12-10). Each mission's objectives in story order, from a read-only scan of the game's
# level scripts (every objective a script shows, succeeds or fails). Left out: the step counters the game swaps out as you play
# (t1_fatal "last 4/3/2 bombs", t2_wedge bombs left, t3_bounty caches left), t1_danger's hint and t2_rancor's prisoner count.
# The text itself is read from the player's install (strings/english/objectives.str), the same text the TAB screen shows.
$OBJ_LIST = @{ t1_fatal = 'T1_FATAL_OBJ1,T1_FATAL_OBJ6'; t1_rail = 'T1_RAIL_OBJ1,T1_RAIL_OBJ2,T1_RAIL_OBJ3'; t1_sour = 'T1_SOUR_OBJ1,T1_SOUR_OBJ2,T1_SOUR_OBJ3,T1_SOUR_OBJ4'
    t1_surprise = 'T1_SURPRISE_OBJ1,T1_SURPRISE_OBJ2,T1_SURPRISE_OBJ3'; t1_danger = 'T1_DANGER_OBJ1,T1_DANGER_OBJ2,T1_DANGER_OBJ3,T1_DANGER_OBJ4'
    t2_dpred = 'T2_DPREDICAMENT_OBJ1,T2_DPREDICAMENT_OBJ2,T2_DPREDICAMENT_OBJ3,T2_DPREDICAMENT_OBJ4'; t2_rancor = 'T2_RANCOR_OBJ1,T2_RANCOR_OBJ2,T2_RANCOR_OBJ3,T2_RANCOR_OBJ6,T2_RANCOR_OBJ4'
    t2_rogue = 'T2_ROGUE_OBJ1,T2_ROGUE_OBJ2'; t2_wedge = 'T2_WEDGE_OBJ1,T2_WEDGE_OBJ2,T2_WEDGE_OBJ3,T2_WEDGE_OBJ4,T2_WEDGE_OBJ5,T2_WEDGE_OBJ6,T2_WEDGE_OBJ7,T2_WEDGE_OBJ8'
    t3_byss = 'T3_BYSS_OBJ1,T3_BYSS_OBJ2,T3_BYSS_OBJ3'; t3_hevil = 'T3_HEVIL_OBJ1,T3_HEVIL_OBJ2'; t3_rift = 'T3_RIFT_OBJ1,T3_RIFT_OBJ2,T3_RIFT_OBJ3'
    t3_stamp = 'T3_STAMP_OBJ2,T3_STAMP_OBJ1,T3_STAMP_OBJ3,T3_STAMP_OBJ4'; t3_bounty = 'T3_BOUNTY_OBJ1,T3_BOUNTY_OBJ2,T3_BOUNTY_OBJ9'
    hoth2 = 'HOTH2_OBJ1,HOTH2_OBJ2'; hoth3 = 'HOTH3_OBJ1'; vjun1 = 'VJUN1_OBJ1,VJUN1_OBJ2'; vjun2 = 'VJUN2_OBJ1'; vjun3 = 'VJUN3_OBJ1'
    taspir1 = 'TASPIR1_OBJ1,TASPIR1_OBJ2,TASPIR1_OBJ4'; kor1 = 'KOR1_OBJ1,KOR1_OBJ2'; kor2 = 'KOR2_OBJ1,KOR2_OBJ2'; yavin2 = 'YAVIN2_OBJ1' }
# The hidden note a finished or failed objective writes carries its place in this list. Only ever add at the end (old script copies keep their numbers).
$OBJ_IDS = @(foreach ($k in 't1_fatal', 't1_rail', 't1_sour', 't1_surprise', 't1_danger', 't2_dpred', 't2_rancor', 't2_rogue', 't2_wedge', 't3_byss', 't3_hevil', 't3_rift', 't3_stamp', 't3_bounty', 'hoth2', 'hoth3', 'vjun1', 'vjun2', 'vjun3', 'taspir1', 'kor1', 'kor2', 'yavin2') { $OBJ_LIST[$k].Split(',') })
$OBJ_FOLDER = @{ t2_dpred = 't2_dpredicament' }   # the level whose scripts sit in a folder with another name
$DUEL = 1..10 | ForEach-Object { "mp/duel$_" }
# exact names from the game's botfiles/bots.txt (all multiplayer bots)
$BOTS = @{ Sith = @('Reborn', 'New Reborn', 'Reborn Master', 'Reborn Twin', 'Tavion', 'Desann', 'Alora', 'Cultist', 'Shadowtrooper', 'Baron Durago', 'Snepek'); Republic = @('Jedi', 'Jedi Trainer', 'Kyle Katarn', 'Luke Skywalker', 'Rosh Penin', 'Jan Ors', 'Morgan Katarn', 'Baron Durago', 'Snepek') }
$buttons = @(
    @{ id = 'reset'; r = @(478, 212, 80, 22) }, @{ id = 'diff'; r = @(30, 346, 260, 62) }, @{ id = 'enemy'; r = @(310, 346, 260, 62) },
    @{ id = 'shop'; r = @(140, 422, 320, 54) }, @{ id = 'character'; r = @(60, 488, 230, 46) }, @{ id = 'settings'; r = @(310, 488, 230, 46) },
    @{ id = 'm_morefu'; r = @(60, 546, 230, 34) }, @{ id = 'm_limbs'; r = @(310, 546, 230, 34) },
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
    Write-Center $g $hope 'JEDI MILLENNIUM' 10 46 $GOLD
    Write-Center $g $ergo 'by Marcin "Durago" Tomala' 66 15 $GREY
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
    Draw-Frame $g 30 346 260 62 $img.small $BLUE 1 0.9; $ergo.Text($g, 44, 349, 'DIFFICULTY', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 44, 373, $DIFFS[$st.diff], 20 / $ergo.pt, $WHITE, 1, $true)
    for ($i = 0; $i -le $st.diff; $i++) { Draw-Icon $g $img.saber (242 - ($st.diff - $i) * 14) 358 38 }   # right-aligned inside the box, so 4 sabers fit too
    Draw-Frame $g 310 346 260 62 $img.small $BLUE 1 0.9; $ergo.Text($g, 324, 349, 'ENEMIES', 14 / $ergo.pt, $GREY, 1, $true)
    $ergo.Text($g, 324, 366, $st.enemy, 20 / $ergo.pt, $WHITE, 1, $true)
    $ergo.Text($g, 325, 388, $(switch ($st.enemy) { 'Sith' { '(Normal)' } 'Republic' { '(Hard)' } default { '(Normal or Hard)' } }), 12 / $ergo.pt, $GREY, 1, $true)   # Ania: Republic Jedi are harder; Sith is the normal way to play
    if ($st.enemy -eq 'Random') { Draw-Icon $g $img.sith 470 352 48; Draw-Icon $g $img.rep 514 352 48 } else { Draw-Icon $g $(if ($st.enemy -eq 'Sith') { $img.sith } else { $img.rep }) 496 348 56 }
    # buttons
    Draw-Frame $g 140 422 320 54 $img.big $GOLD 3 1; Write-Center $g $hope 'SHOP' 432 32 $GOLD
    Draw-Frame $g 60 488 230 46 $img.big $GOLD 2 1; Draw-Label $g $hope 60 497 230 'CHARACTER' 24 $GOLD
    Draw-Frame $g 310 488 230 46 $img.big $GOLD 2 1; Draw-Label $g $hope 310 497 230 'SETTINGS' 24 $GOLD
    # two quick switches (Ania, third list): same settings as in Settings > Game
    foreach ($q in @(@(60, 'MORE FORCE USERS', $st.morefu), @(310, 'DISMEMBERMENT', $st.limbs))) {
        Draw-Frame $g $q[0] 546 230 34 $img.small $BLUE 1 0.8
        $g.DrawRectangle((New-Object Drawing.Pen $GREY, 1.5), $q[0] + 12, 555, 16, 16)
        if ($q[2]) { $g.FillRectangle((New-Object Drawing.SolidBrush $GOLD), $q[0] + 15, 558, 11, 11) }
        $ergo.Text($g, $q[0] + 38, 553, $q[1], 15 / $ergo.pt, $(if ($q[2]) { $WHITE } else { $GREY }), 1, $true)
    }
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
$SW = 1000; $SH = 750; $END_H = 980   # END_H: the mission end screen, tall enough for the mission with the most objectives (t2_wedge, 8) on a win (Ania 2026-12-10)
 $SHOP_H = 834   # the shop is one row taller (Saber Throw, fifth list)
$GUN_PRICE = 100; $FORCE_STEP = @{ 1 = 100; 2 = 200; 3 = 300 }   # Ania 2026-12-07: a weapon 100; Force levels 100, 200, 300 (the levels you already have are free)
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
    @{ p = 13; n = 'Drain'; i = 'new_f_icon_dk_drain' }, @{ p = 8; n = 'Rage'; i = 'new_f_icon_dk_rage' },
    @{ p = 17; n = 'Saber Throw'; i = 'new_f_icon_saber_throw' })   # the last one sits on its own row at the top (Ania, fifth list)
# always yours: Force Jump (1) and the three saber skills (15-17) full, the shop powers at level 1, no team powers (11, 12)
$BASE_FORCE = @(1, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 3, 3, 1)   # Saber Throw (17) starts at 1 and is bought up (fifth list)
$ALWAYS = @('new_f_icon_jump', 'new_f_icon_saber_attack', 'new_f_icon_saber_defend')
$simg = @{ pistol = [JM]::Load('gfx/hud/w_icon_blaster_pistol') }
foreach ($w in $GUNS) { $simg[$w.i] = [JM]::Load("gfx/hud/$($w.i)") }
foreach ($p in $POWERS) { $simg[$p.i] = [JM]::Load("gfx/mp/$($p.i)") }
foreach ($a in $ALWAYS) { $simg[$a] = [JM]::Load("gfx/mp/$a") }
# level circles from the multiplayer Force menu: grey = not yours, white = always yours, yellow = bought
foreach ($k in 1..3) { $ci = [JM]::Load("gfx/menus/forcecircle$k"); $simg["c$k"] = @{ off = [JM]::Tint($ci, $C::FromArgb(95, 95, 110), $true); base = [JM]::Tint($ci, $WHITE, $true); buy = [JM]::Tint($ci, $YEL, $true); lock = [JM]::Tint($ci, $C::FromArgb(45, 45, 55), $true) } }
$simg.glow = [JM]::Load('gfx/menus/menu_buttonback')   # the game's own blue button glow (its menus show it behind the button under the mouse)

# where a power's row is: Saber Throw on its own row at the top, the others in two columns of 6 under it
function Get-PowerXY($i) { if ($POWERS[$i].p -eq 17) { @(268, 160) } else { @((30 + [Math]::Floor($i / 6) * 476), (244 + ($i % 6) * 84)) } }
function Get-Bought($p) { if ($st.buy_f.Length -gt $p) { [int][string]$st.buy_f[$p] } else { 0 } }
function Set-Bought($p, $lvl) { $d = ($st.buy_f.PadRight(18, '0')).ToCharArray(); $d[$p] = [char](48 + $lvl); $s = -join $d; $st.buy_f = $(if ($s -match '^0+$') { '' } else { $s }) }
function Get-Level($p) { [Math]::Max($BASE_FORCE[$p], (Get-Bought $p)) }
# a level circle: always yours, bought, next to buy, or locked (Ania: level 3 only after level 2, so it is nearly black and can't be clicked)
function Get-CircleState($i, $k) { $p = $POWERS[$i].p; if ($k -le $BASE_FORCE[$p]) { 'base' } elseif ($k -le (Get-Bought $p)) { 'buy' } elseif ($k -gt (Get-Level $p) + 1) { 'lock' } else { 'off' } }
function Draw-Circle($g, $i, $k, $glow = $false) {
    $xy = Get-PowerXY $i; $x = $xy[0] + 290 + ($k - 1) * 56; $y = $xy[1] + 14; $s = Get-CircleState $i $k
    if ($glow) { [JM]::Draw($g, $simg.glow, $x - 6, $y - 6, 62, 62, 1.0); $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(160, 120, 190, 255)), 1), $x - 6, $y - 6, 62, 62) }
    Draw-Icon $g $simg["c$k"][$s] $x $y 50 $(if ($s -eq 'lock') { 0.55 } else { 1 })
}

# Shop in two tabs, FORCE and WEAPONS (Ania 2026-12-06: the small text and icons were hard to read), so everything can be big.
function Get-ShopButtons {
    $l = @(@{ id = 'tab_force'; r = @(30, 92, 300, 44) }, @{ id = 'tab_guns'; r = @(340, 92, 300, 44) })
    if ($st.shop_tab -eq 'guns') { for ($i = 0; $i -lt $GUNS.Count; $i++) { $j = $i + 1; $l += @{ id = "w$i"; r = @((30 + ($j % 3) * 316), (160 + [Math]::Floor($j / 3) * 128), 300, 120) } } }
    else { for ($i = 0; $i -lt $POWERS.Count; $i++) { $xy = Get-PowerXY $i; $x = $xy[0]; $y = $xy[1]; foreach ($k in 2, 3) { if ((Get-CircleState $i $k) -eq 'lock') { continue }; $l += @{ id = "f$i-$k"; r = @(($x + 290 + ($k - 1) * 56), ($y + 14), 50, 50) } } } }
    $l + @{ id = 'back'; r = @(800, 774, 170, 46) }
}
function Build-Shop {
    $b = New-Object Drawing.Bitmap $SW, $SHOP_H; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 0, 0, 10))), 0, 0, $SW, $SHOP_H)
    $sc = 1 / $ergo.pt
    $hope.Text($g, 30, 22, 'SHOP', 46 / $hope.pt, $GOLD, 1, $true)    # help, at the top, centred and bigger (Ania)
    Draw-Label $g $ergo 0 18 $SW 'Click to buy or refund an upgrade or weapon.' 21 $WHITE
    Draw-Label $g $ergo 0 50 $SW 'You keep what you bought until you die or fail a match.' 21 $GREY
    $txt = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:N0}', $st.credits); $tw = $ergo.Width($txt, 34 * $sc); Draw-Icon $g $img.money (970 - $tw - 54) 26 42; $ergo.Text($g, 970 - $tw, 28, $txt, 34 * $sc, $GOLD, 1, $true)
    $tab = $(if ($st.shop_tab -eq 'guns') { 'guns' } else { 'force' })
    foreach ($t in @(@{ id = 'force'; x = 30; n = 'FORCE' }, @{ id = 'guns'; x = 340; n = 'WEAPONS' })) { $on = $t.id -eq $tab; Draw-Frame $g $t.x 92 300 44 $(if ($on) { $img.big } else { $img.small }) $(if ($on) { $GOLD } else { $BLUE }) $(if ($on) { 2 } else { 1 }) 0.95; Draw-Label $g $hope $t.x 101 300 $t.n 24 $(if ($on) { $GOLD } else { $GREY }) }
    Draw-Frame $g 20 144 960 616 $img.small $BLUE 1 0.6
    if ($tab -eq 'guns') {
        $tiles = @(@{ x = 30; y = 160; n = 'Blaster Pistol'; im = $simg.pistol; own = 'base' })
        for ($i = 0; $i -lt $GUNS.Count; $i++) { $j = $i + 1; $w = $GUNS[$i]; $tiles += @{ x = 30 + ($j % 3) * 316; y = 160 + [Math]::Floor($j / 3) * 128; n = $w.n; im = $simg[$w.i]; own = $(if ($st.buy_w -band (1 -shl $w.b)) { 'buy' } else { 'no' }) } }
        foreach ($t in $tiles) {
            $col = $(switch ($t.own) { 'buy' { $YEL } 'base' { $WHITE } default { $C::FromArgb(110, 120, 170) } })
            Draw-Frame $g $t.x $t.y 300 120 $img.small $col $(if ($t.own -eq 'buy') { 3 } else { 1 }) 0.9
            Draw-Icon $g $t.im ($t.x + 8) ($t.y + 10) 100 $(if ($t.own -eq 'no') { 0.75 } else { 1 })
            $px = 21; while ($px -gt 15 -and $ergo.Width($t.n, $px * $sc) -gt 176) { $px-- }   # long names get a bit smaller
            $ergo.Text($g, $t.x + 116, $t.y + 16, $t.n, $px * $sc, $WHITE, 1, $true)
            if ($t.own -eq 'base') { $ergo.Text($g, $t.x + 116, $t.y + 62, 'Always yours', 19 * $sc, $GREY, 1, $true) }
            else {
                Draw-Icon $g $img.money ($t.x + 116) ($t.y + 60) 30; $ergo.Text($g, $t.x + 152, $t.y + 61, "$GUN_PRICE", 22 * $sc, $GOLD, 1, $true)
                if ($t.own -eq 'buy') { $ergo.Text($g, $t.x + 206, $t.y + 63, 'BOUGHT', 19 * $sc, $YEL, 1, $true) }
            }
        }
        $ergo.Text($g, 30, 778, 'Every weapon comes with full ammo.', 18 * $sc, $GREY, 1, $true)
    } else {
        for ($i = 0; $i -lt $POWERS.Count; $i++) {
            $pw = $POWERS[$i]; $xy = Get-PowerXY $i; $x = $xy[0]; $y = $xy[1]; $lv = Get-Level $pw.p; $bought = Get-Bought $pw.p
            Draw-Frame $g $x $y 464 78 $img.small $(if ($bought) { $YEL } else { $C::FromArgb(110, 120, 170) }) $(if ($bought) { 2 } else { 1 }) 0.9
            Draw-Icon $g $simg[$pw.i] ($x + 8) ($y + 7) 64; $ergo.Text($g, $x + 84, $y + 8, $pw.n, 24 * $sc, $WHITE, 1, $true)
            if ($lv -lt 3) { Draw-Icon $g $img.money ($x + 84) ($y + 44) 26; $ergo.Text($g, $x + 116, $y + 45, "$($FORCE_STEP[$lv + 1])", 20 * $sc, $GOLD, 1, $true) }
            else { $ergo.Text($g, $x + 84, $y + 46, 'FULL', 19 * $sc, $YEL, 1, $true) }
            foreach ($k in 1..3) { Draw-Circle $g $i $k }
        }
        $x = 30; foreach ($a in $ALWAYS) { Draw-Icon $g $simg[$a] $x 772 40; $x += 46 }
        $ergo.Text($g, 176, 780, 'Force Jump, lightsaber attack and defense are always full.', 18 * $sc, $GREY, 1, $true)
    }
    Draw-Frame $g 800 774 170 46 $img.big $GOLD 2 1; Draw-Label $g $hope 800 784 170 'BACK' 26 $GOLD
    $g.Dispose(); $b
}
function Invoke-ShopClick($id) {
    if ($id -match '^tab_(.+)$') { $st.shop_tab = $Matches[1]; $script:btns = Get-ShopButtons; $script:shopBmp = Build-Shop; Save-Stats; return }
    if ($id -match '^w(\d+)$') {
        $bit = 1 -shl $GUNS[[int]$Matches[1]].b
        if ($st.buy_w -band $bit) { $st.buy_w = $st.buy_w -bxor $bit; $st.credits += $GUN_PRICE }
        elseif ($st.credits -lt $GUN_PRICE) { Show-Note @((Line 'NOT ENOUGH CREDITS' 34 $GOLD), (Line "This costs $GUN_PRICE." 22 $WHITE $ergo)) 2; return }
        else { $st.buy_w = $st.buy_w -bor $bit; $st.credits -= $GUN_PRICE }
    } elseif ($id -match '^f(\d+)-(\d)$') {
        $p = $POWERS[[int]$Matches[1]].p; $k = [int]$Matches[2]; $lv = Get-Level $p; if ($k -gt $lv + 1) { return }   # locked: buy the level before it first
        if ($k -le $lv) { $new = $k - 1; for ($l = $lv; $l -gt [Math]::Max($new, $BASE_FORCE[$p]); $l--) { $st.credits += $FORCE_STEP[$l] } }   # click a lit circle: give back down to the one before it
        else { $cost = 0; for ($l = $lv + 1; $l -le $k; $l++) { $cost += $FORCE_STEP[$l] }; if ($st.credits -lt $cost) { Show-Note @((Line 'NOT ENOUGH CREDITS' 34 $GOLD), (Line "This costs $cost." 22 $WHITE $ergo)) 2; return }; $st.credits -= $cost; $new = $k }
        Set-Bought $p $(if ($new -le $BASE_FORCE[$p]) { 0 } else { $new })
    }
    Save-Stats; $script:btns = Get-ShopButtons; $script:hover = $null; $script:shopBmp = Build-Shop
}
# the loadout an arena match gets: what is always yours plus what was bought (kept after a win, lost otherwise: see End-Game)
function Use-Purchases {
    $w = $PISTOL -bor $st.buy_w
    $f = -join (0..17 | ForEach-Object { [Math]::Max($BASE_FORCE[$_], (Get-Bought $_)) })
    Write-Log ("arena loadout weapons={0} force={1} (bought weapons={2} force={3})" -f $w, $f, $st.buy_w, $st.buy_f)
    @($w, $f)
}
# a mission gets only what was bought, as single player console commands (they need the game's cheat switch, helpusobi)
# single player knows the weapons by their item names (ext_data/items.dat); keys are our multiplayer weapon numbers
$SP_GUN = @{ 5 = 'weapon_blaster'; 6 = 'weapon_disruptor'; 7 = 'weapon_bowcaster'; 8 = 'weapon_repeater'; 9 = 'weapon_demp2'; 10 = 'weapon_flechette'; 11 = 'weapon_rocket_launcher'; 12 = 'weapon_thermal'; 13 = 'weapon_trip_mine'; 14 = 'weapon_det_pack'; 15 = 'weapon_concussion_rifle' }
$SP_FORCE = @{ 0 = 'setForceHeal'; 2 = 'setForceSpeed'; 3 = 'setForcePush'; 4 = 'setForcePull'; 5 = 'setMindTrick'; 6 = 'setForceGrip'; 7 = 'setForceLightning'; 8 = 'setForceRage'; 9 = 'setForceProtect'; 10 = 'setForceAbsorb'; 13 = 'setForceDrain'; 14 = 'setForceSight' }
# Force levels are set exactly (see Write-GiveCfg). The game prints each level we ask for
# ("Current forcePush level is 2") into qconsole.log; the menu reads it and writes jm_give.cfg, which the game runs a moment later.
$SP_DESC = @{ 'forceHeal' = 'setForceHeal'; 'forceSpeed' = 'setForceSpeed'; 'forcePush' = 'setForcePush'; 'forcePull' = 'setForcePull'; 'forceMindTrick' = 'setMindTrick'; 'mindTrick' = 'setMindTrick'; 'forceJump' = 'setForceJump'; 'saberOffense' = 'setSaberOffense'; 'saberDefense' = 'setSaberDefense'; 'saberThrow' = 'setSaberThrow'; 'forceGrip' = 'setForceGrip'; 'forceLightning' = 'setForceLightning'; 'forceRage' = 'setForceRage'; 'forceProtect' = 'setForceProtect'; 'forceAbsorb' = 'setForceAbsorb'; 'forceDrain' = 'setForceDrain'; 'forceSight' = 'setForceSight' }
# missions that start you with no weapons (info_player_start NOWEAPON): you keep your lightsaber anyway (Marcin)
$NO_WEAPON_START = @('t2_dpred')
$SP_REPORTS = @('setForceGrip', 'setForceHeal', 'setForceJump', 'setForceLightning', 'setForcePull', 'setForcePush', 'setForceSpeed', 'setMindTrick', 'setSaberDefense', 'setSaberOffense', 'setSaberThrow')   # commands that print "Current ... level is N" when asked (checked in the game program)
# Ania 2026-12-07: the saber given back on those missions is the chosen one (hilt, second saber, colours), not the plain single one.
# The level script is written for each start (the same .IBI format as Tools/ibi_compile.ps1: "IBI\0", 1.57, then [id][count][flags] + members).
function Write-SaberScript {
    $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
    $bw.Write([byte[]](73, 66, 73, 0)); $bw.Write([single]1.57)
    $sets = @(@('SET_WEAPON', 'WP_SABER'), @('SET_SABER1', $st.saber), @('SET_SABER1_COLOR1', $st.saber_color), @('SET_SABER1_COLOR2', $st.saber_color))
    if ($st.saber_type -eq 'dual' -and $st.saber2) { $sets += , @('SET_SABER2', $st.saber2); $sets += , @('SET_SABER2_COLOR1', $st.saber2_color); $sets += , @('SET_SABER2_COLOR2', $st.saber2_color) }
    foreach ($s in $sets) {
        if (-not $s[1]) { continue }
        $bw.Write([int]26); $bw.Write([int]2); $bw.Write([byte]0)   # 26 = set, two text members
        foreach ($v in $s) { $b = [Text.Encoding]::ASCII.GetBytes("$v" + [char]0); $bw.Write([int]4); $bw.Write([int]$b.Length); $bw.Write($b) }
    }
    $bw.Flush(); $gd = Join-Path $GAME 'base\scripts'; New-Item -ItemType Directory -Force -Path $gd | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $gd 'jm_saber.IBI'), $ms.ToArray())
}
# Tutorial: the Force keys at the top middle of the screen (Ania 2026-12-07). A level script prints them every 2 seconds
# (the game's own on-screen text, shown at the upper middle, medium size; it fades after 3 seconds without a new print).
function Write-HintScript {
    $k = { param($id) $a = $ACTIONS | Where-Object { $_.id -eq $id }; $ks = @(Get-Keys $a); if ($ks.Count) { Get-KeyLabel $ks[0] } else { '(none)' } }
    $txt = "!Choose Force Power = $(& $k 'fnext')/$(& $k 'fprev')`nUse Force Power = $(& $k 'force')"   # "!" = show this text as it is
    $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms); $bw.Write([byte[]](73, 66, 73, 0)); $bw.Write([single]1.57)
    $bw.Write([int]27); $bw.Write([int]1); $bw.Write([byte]0); $bw.Write([int]6); $bw.Write([int]4); $bw.Write([single]-1)   # loop forever
    $b = [Text.Encoding]::ASCII.GetBytes($txt + [char]0); $bw.Write([int]29); $bw.Write([int]1); $bw.Write([byte]0); $bw.Write([int]4); $bw.Write([int]$b.Length); $bw.Write($b)   # print
    $bw.Write([int]23); $bw.Write([int]1); $bw.Write([byte]0); $bw.Write([int]6); $bw.Write([int]4); $bw.Write([single]2000)   # wait 2 s
    $bw.Write([int]25); $bw.Write([int]0); $bw.Write([byte]0)   # end of the loop
    $bw.Flush(); $gd = Join-Path $GAME 'base\scripts'; New-Item -ItemType Directory -Force -Path $gd | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $gd 'jm_hint.IBI'), $ms.ToArray())
}
# Ania 2026-12-09: the last mission (kor2) ended with the game's own closing credits and then started again, instead of our
# MISSION CLEARED. Both endings run kor2/theClosingCredits, which starts the credits (SET_CLOSINGCREDITS sets cg_endcredits 1).
# Its private copy first writes "mapname academy" to the log through the video command (there is no video jm_none; the game
# runs the rest, as for the quiet skip) and switches the log's detail back on, then starts the credits; the menu reads either
# line as a won mission and closes the game.
function Write-CreditsScript {
    $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms); $bw.Write([byte[]](73, 66, 73, 0)); $bw.Write([single]1.57)
    foreach ($s in @(@('SET_VIDEO_PLAY', 'jm_none;set developer 1;echo mapname academy'), @('SET_CLOSINGCREDITS', 'true'))) {
        $bw.Write([int]26); $bw.Write([int]2); $bw.Write([byte]0)
        foreach ($v in $s) { $b = [Text.Encoding]::ASCII.GetBytes($v + [char]0); $bw.Write([int]4); $bw.Write([int]$b.Length); $bw.Write($b) }
    }
    $bw.Flush(); $gd = Join-Path $GAME 'base\scripts\kor2'; New-Item -ItemType Directory -Force -Path $gd | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $gd 'theclosingcredits.ibi'), $ms.ToArray())
}
function Use-MissionPurchases($map) {
    $give = @(); $ask = @(); $lv = @{}
    if ($NO_WEAPON_START -contains $map) { $give += 'runscript jm_saber' }   # our level script (Mission\scripts): sets the saber the way the game's own scripts do (picking up the saber item crashed the game)
    # Ania 2026-12-07: the blaster pistol is always yours, in missions too (the game's own weapon screen, which gave it, is skipped)
    $gunCmds = @('give weapon_blaster_pistol'); foreach ($w in $GUNS) { if ($st.buy_w -band (1 -shl $w.b)) { $gunCmds += "give $($SP_GUN[$w.b])" } }   # picks the weapon up, as if found in the level
    if ($gunCmds) { $give += $gunCmds + 'give ammo' }   # every ammo type filled up
    # DESIGN: lightsaber skills and Force Jump always full, every other power level 1 or the bought level (a fresh start has every power at 0)
    # Ania 2026-12-10: no mission bonuses, only what a mission needs plus the shop. The tier levels for push, pull, speed and sight
    # (2 or 3 in later missions) are gone. What the missions need was checked in the game's level files and code (OpenJK
    # wp_saber.cpp, g_mover.cpp, g_trigger.cpp): Force-moved doors and objects (push or pull, in t1_surprise, t3_rift, hoth2, vjun2,
    # taspir1, kor1, kor2, t1_danger) and Force Sight triggers (t3_rift) work at any level; a higher level only reaches further
    # (push/pull 384 units at level 1, 512 at level 3). No level entity needs Speed. So every power starts at level 1 (the shop's base).
    foreach ($k in $SP_FORCE.Keys) { $c = $SP_FORCE[$k]; $lv[$c] = [Math]::Max(1, (Get-Bought $k)); if ($SP_REPORTS -contains $c) { $ask += $c } }   # Ania 2026-12-09: Drain, Protect, Absorb (and Rage) were missing at level 1; a fresh start has every power at 0
    foreach ($k in 'setForceJump', 'setSaberOffense', 'setSaberDefense') { $ask += $k; $lv[$k] = 3 }
    $ask += 'setSaberThrow'; $lv['setSaberThrow'] = [Math]::Max(1, (Get-Bought 17))   # Saber Throw is bought in the shop now (fifth list): exactly the shop level, at least 1 (see Write-GiveCfg)
    Write-Log ("mission loadout: {0}; force {1}" -f ($give -join '; '), (($lv.Keys | ForEach-Object { "$_ $($lv[$_])" }) -join ', '))
    @{ give = $give; ask = $ask; lv = $lv }
}
# jm_give.cfg: the gives plus every Force level, set exactly. Ania 2026-12-10: Heal was 2 in every mission. With Dismemberment on a
# mission loads with cheats on (devmap), and the game then gives the player Heal, Grip, Mind Trick, Speed, Jump and Saber Throw at
# level 2 (OpenJK wp_saber.cpp WP_InitForcePowers; her log: "Current forceHeal level is 2"). Only raising levels kept those, so every
# level is now set to exactly what Use-MissionPurchases chose (the mission's tier level, or the bought level if higher). No mission
# gives the player Force levels by itself when started on its own (CHANGELOG: a fresh start has every power at 0).
function Write-GiveCfg($b, $seen) {
    $c = @($b.give); foreach ($k in $b.lv.Keys) { $c += "$k $($b.lv[$k])" }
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
# Character (Ania 2026-12-06): the game's own two-step character and lightsaber screens with their 3D models, opened in the
# game itself. Private copies of the game's menu files (read from your install, never shipped): the campaign buttons
# are taken out, BACK/Esc go back to our menu, DONE saves the choice to jm_char.cfg and closes the game, and the
# menu reads it from there. More skin colours come first in the colour list (it scrolls), and red joins the lightsaber colours.
$JM_TINTS = @(@('white', 255, 255, 255), @('black', 40, 40, 40), @('red', 255, 40, 40), @('orange', 255, 140, 20), @('yellow', 255, 235, 40),
    @('green', 60, 220, 60), @('cyan', 40, 220, 220), @('blue', 50, 100, 255), @('purple', 170, 60, 255), @('pink', 255, 80, 190))
function Get-MenuItemRange([string]$t, [string]$name) {
    $m = [regex]::Match($t, "(?m)^[ \t]*name[ \t]+`"?$name`"?[ \t]*\r?$"); if (-not $m.Success) { return $null }
    $s = $t.LastIndexOf('itemDef', $m.Index); $d = 0; for ($i = $t.IndexOf('{', $s); $i -lt $t.Length; $i++) { if ($t[$i] -eq '{') { $d++ } elseif ($t[$i] -eq '}') { $d--; if ($d -eq 0) { break } } }
    @($s, ($i + 1 - $s))
}
function Remove-MenuItem([string]$t, [string[]]$names) { foreach ($n in $names) { $r = Get-MenuItemRange $t $n; if ($r) { $t = $t.Remove($r[0], $r[1]) } }; $t }   # not every name is in both screens
function Edit-MenuItem([string]$t, [string]$name, [string]$pattern, [string]$with) {
    $r = Get-MenuItemRange $t $name; if (-not $r) { Write-Log "character menu: no item $name"; return $t }
    $t.Substring(0, $r[0]) + ([regex]::Replace($t.Substring($r[0], $r[1]), $pattern, $with)) + $t.Substring($r[0] + $r[1])
}
function Write-MenuList([string[]]$menus) {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    $list = $l1.GetString([JM]::Raw('ui/menus.txt')); $i = $list.LastIndexOf('}')
    [IO.File]::WriteAllText((Join-Path $ud 'menus.txt'), $list.Substring(0, $i) + (($menus | ForEach-Object { "`tloadMenu { `"ui/$_.menu`" }`r`n" }) -join '') + "}`r`n", $l1)
}
# Esc pressed while a level loads (or mashed on the briefing) makes the game stop loading and open its own main menu (Ania
# 2026-12-08). Our private copy replaces that menu: in missions it is the briefing again (a click starts the level), on the
# Character screen and in the arenas it is a plain screen whose one button closes the game, so our menu comes back.
# Esc does nothing there, so mashing it can't reach the game's quit screen.
function Write-SafeMain([string]$brief) {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path (Join-Path $ud 'jamp') | Out-Null
    $back = { param($n) "{`r`nmenuDef {`r`nname `"$n`" fullScreen 1 rect 0 0 640 480 visible 1 focusColor 1 1 1 1`r`nonESC { }`r`n" +
        "itemDef { name bg style 1 rect 0 0 640 480 backcolor 0 0 0 1 forecolor 1 1 1 1 visible 1 decoration }`r`n" +
        "itemDef { name jm_back_glow style 3 rect 220 224 200 32 background `"gfx/menus/menu_buttonback`" forecolor 1 1 1 1 visible 0 decoration }`r`n" +
        "itemDef { name jm_back text `"BACK TO THE MENU`" type 1 style 1 rect 220 224 200 32 font 2 textscale .8 textstyle 3 textalign 1 textalignx 100 textaligny 2 forecolor 1 .682 0 1 backcolor 0 0 0 0 visible 1 action { play `"sound/interface/button1.wav`" ; uiScript Quit } mouseenter { show jm_back_glow } mouseexit { hide jm_back_glow } }`r`n}`r`n}`r`n" }
    # the game's main menu file also holds the fonts, the cursor and the menu sounds for every menu (assetGlobalDef, Ania: without
    # it no text, buttons or cursor), so that head of the file is kept and only the menu itself is ours
    $keep = { param($file, $menu) $t = $l1.GetString([JM]::Raw($file)); $i = [regex]::Match($t, '\bmenuDef\s*\{').Index; $t.Substring(0, $i) + $menu.Substring($menu.IndexOf('menuDef')) }
    $sp = $(if ($brief) { $brief.Replace('name "jm_brief"', 'name "mainMenu"') } else { & $back 'mainMenu' })
    [IO.File]::WriteAllText((Join-Path $ud 'main.menu'), (& $keep 'ui/main.menu' $sp), $l1)
    [IO.File]::WriteAllText((Join-Path $ud 'jamp\main.menu'), (& $keep 'ui/jamp/main.menu' (& $back 'main')), $l1)
}
function Write-CharMenus {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    $top = 'newbutton_glow', 'newgamebutton', 'loadgamebutton_glow', 'loadgamebutton', 'button_glow', 'controlsbutton_glow', 'controlsbutton', 'setupbutton_glow', 'setupbutton', 'exitgamebutton_glow', 'exitgamebutton'
    # step 1: the character
    $t = $l1.GetString([JM]::Raw('ui/character.menu'))
    $t = $t -replace 'name(\s+)"characterMenu"', 'name$1"jm_char"' -replace '(?s)(onESC\s*\{.*?)close\s+characterMenu\s+open\s+newgameMenu', '$1uiScript Quit'
    $t = Remove-MenuItem $t $top
    $t = Edit-MenuItem $t 'backbutton' 'close\s+all\s*;?\s*open\s+newgameMenu' 'uiScript Quit'
    $t = Edit-MenuItem $t 'next' 'open\s+saberMenu' 'open jm_saber'
    $t = Edit-MenuItem $t 'next' 'setcvar\s+saber_menu\s+0' 'setcvar saber_menu 2 setcvar ui_sabermenu 1'   # 2 = all lightsaber types (single, two sabers, staff), as the campaign allows later on
    [IO.File]::WriteAllText((Join-Path $ud 'jm_char.menu'), $t, $l1)
    # step 2: the lightsaber
    $t = $l1.GetString([JM]::Raw('ui/saber.menu'))
    $t = $t -replace 'name(\s+)"saberMenu"', 'name$1"jm_saber"' -replace 'uiScript\s+closesabermenu', 'close all ; open jm_char'
    $t = Remove-MenuItem $t ($top + 'continue')
    $t = Edit-MenuItem $t 'backbutton' 'open\s+characterMenu' 'open jm_char'
    $t = Edit-MenuItem $t 'backbutton' '(?m)^\s*cvarTest.*\r?\n\s*showCvar.*\r?\n' ''
    $t = Edit-MenuItem $t 'newgame_begin' 'text\s+@MENUS_BEGIN_GAME' 'text "DONE"'
    $t = Edit-MenuItem $t 'newgame_begin' 'descText\s+@\w+' 'descText "Save and go back"'
    $t = Edit-MenuItem $t 'newgame_begin' 'uiScript\s+startgame' 'exec "writeconfig jm_char.cfg; quit"'
    $t = Edit-MenuItem $t 'newgame_begin' '(?m)^\s*cvarTest.*\r?\n\s*showCvar.*\r?\n' ''
    # red joins the lightsaber colours (first); the six icons sit a bit closer together
    foreach ($sfx in '', '2') {
        $r = Get-MenuItemRange $t "blueicon$sfx"; $red = $t.Substring($r[0], $r[1]).Replace('blueicon', 'redicon').Replace('saber_icon_blue', 'saber_icon_red').Replace('"blue"', '"red"')
        $t = $t.Insert($r[0], $red + "`r`n`r`n`t`t")
        $k = 0; foreach ($n in 'red', 'blue', 'green', 'orange', 'purple', 'yellow') { $t = Edit-MenuItem $t "$n`icon$sfx" '(?m)^(\s*rect\s+)\d+(\s+\d+\s+24\s+24)' ('${1}' + (436 + $k * 30) + '$2'); $k++ }
    }
    [IO.File]::WriteAllText((Join-Path $ud 'jm_saber.menu'), $t, $l1)
    Write-MenuList @('jm_char', 'jm_saber')
}
# The game reads each species' colour list into a small fixed space (tested: about 2.6 KB broke the game, 1.5 KB of its own
# list works), so the list is written short: one line per colour, and every swatch is a plain colour shader of ours (jm/c<rgb hex>).
function Write-CharColors {
    $l1 = [Text.Encoding]::GetEncoding(28591); $inv = [Globalization.CultureInfo]::InvariantCulture; $all = @{}; $lists = @{}
    foreach ($s in $SPECIES) {
        $pc = $l1.GetString([JM]::Raw("models/players/$($s.m)/playerchoice.txt")); $cols = @($JM_TINTS | ForEach-Object { , @($_[1], $_[2], $_[3]) })
        foreach ($m in [regex]::Matches($pc, 'ui_char_color_red\s+(\d+)\s+setcvar\s+ui_char_color_green\s+(\d+)\s+setcvar\s+ui_char_color_blue\s+(\d+)')) { $x = @([int]$m.Groups[1].Value, [int]$m.Groups[2].Value, [int]$m.Groups[3].Value); if (-not ($cols | Where-Object { $_[0] -eq $x[0] -and $_[1] -eq $x[1] -and $_[2] -eq $x[2] })) { $cols += , $x } }
        $out = "//colorshadername`t{action block}`r`n"
        foreach ($x in $cols) { $n = 'jm/c' + ('{0:x2}{1:x2}{2:x2}' -f $x[0], $x[1], $x[2]); $all[$n] = $x; $out += "$n { setcvar ui_char_color_red $($x[0]) setcvar ui_char_color_green $($x[1]) setcvar ui_char_color_blue $($x[2]) }`r`n" }
        $pd = Join-Path $GAME "base\models\players\$($s.m)"; New-Item -ItemType Directory -Force -Path $pd | Out-Null
        [IO.File]::WriteAllText((Join-Path $pd 'playerchoice.txt'), $out, $l1); $lists[$s.m] = $out.Length
    }
    $sd = Join-Path $GAME 'base\shaders'; New-Item -ItemType Directory -Force -Path $sd | Out-Null
    $sh = ($all.Keys | Sort-Object | ForEach-Object { $v = ($all[$_] | ForEach-Object { ($_ / 255).ToString('0.###', $inv) }) -join ' '; "$_`r`n{`r`n`tnopicmip`r`n`tnomipmaps`r`n`t{`r`n`t`tmap `$whiteimage`r`n`t`trgbGen const ( $v )`r`n`t}`r`n}`r`n" }) -join ''
    [IO.File]::WriteAllText((Join-Path $sd 'jm_tints.shader'), $sh, $l1)
    Write-Log ("character colours: list sizes " + (($lists.Keys | ForEach-Object { "$_ $($lists[$_])" }) -join ', '))
}
# A Steam copy of the game only starts while Steam runs with an account that owns it (Ania 2026-12-08): say so before starting.
function Test-SteamReady {
    if ($JA -notmatch '(?i)\\steamapps\\') { return $true }   # not a Steam copy (e.g. GOG or CD)
    $up = 0; try { $up = [int](Get-ItemProperty 'HKCU:\Software\Valve\Steam\ActiveProcess' -ErrorAction Stop).ActiveUser } catch { }
    if ((Get-Process steam -ErrorAction SilentlyContinue) -and $up) { return $true }
    Write-Log "Steam not ready (running: $([bool](Get-Process steam -ErrorAction SilentlyContinue)), signed-in user: $up)"
    [void][Windows.Forms.MessageBox]::Show("Jedi Millennium plays on your own copy of Star Wars Jedi Knight: Jedi Academy.`n`nYour copy is from Steam, so Steam must be running and signed in to the account that owns the game.`n`nStart Steam, sign in, then try again.", 'Steam is needed', 'OK', 'Information')
    $false
}
function Start-Character {
    if (-not (Test-SteamReady)) { return }
    $music.Pause()
    Write-CharMenus; Write-CharColors; try { Write-SafeMain } catch { Write-Log "safe main menu: $_" }
    $res = Join-Path $GAME 'base\jm_char.cfg'; if (Test-Path -LiteralPath $res) { Remove-Item -LiteralPath $res -Force }
    $cfg = $DETAIL_CMDS + "set logfile 2`r`nset con_notifytime -1`r`nwait 30`r`nuimenu jm_char`r`n"   # after the game's own main menu has opened (as for the briefing)
    if ($env:JM_TESTCFG) { $cfg += $env:JM_TESTCFG.Replace(';', "`r`n") + "`r`n" }   # automatic tests only
    $p = Start-JA 'jasp.exe' 'jm_start.cfg' $cfg (Get-CharArgs 'char')
    $script:run = @{ p = $p; mode = 'char'; started = (Get-Date) }
    $form.Hide()
}
function Read-CharChoice {
    $res = Join-Path $GAME 'base\jm_char.cfg'; if (-not (Test-Path -LiteralPath $res)) { Write-Log 'character: not changed'; return }
    $keys = @{ g_char_model = 'ch_model'; g_char_skin_head = 'ch_head'; g_char_skin_torso = 'ch_torso'; g_char_skin_legs = 'ch_lower'; g_char_color_red = 'ch_r'; g_char_color_green = 'ch_g'; g_char_color_blue = 'ch_b'
        g_saber = 'saber'; g_saber_color = 'saber_color'; g_saber_type = 'saber_type'; g_saber2 = 'saber2'; g_saber2_color = 'saber2_color' }
    foreach ($m in [regex]::Matches((Get-Content -LiteralPath $res -Raw), '(?m)^seta? (\w+) "([^"]*)"')) { $k = $keys[$m.Groups[1].Value]; if ($k) { $v = $m.Groups[2].Value; if ($k -in 'ch_r', 'ch_g', 'ch_b') { $v = [int]$v }; $st[$k] = $v } }
    Remove-Item -LiteralPath $res -Force; Save-Stats
    Write-Log "character: $($st.ch_model) $($st.ch_head) $($st.ch_torso) $($st.ch_lower) colour $($st.ch_r),$($st.ch_g),$($st.ch_b); saber $($st.saber_type) $($st.saber) $($st.saber_color) $($st.saber2) $($st.saber2_color)"
}# the chosen character as single player settings (Character screen; defaults = Zabrak female, face 2, torso 2, orange single saber, first hilt)
function Get-CharArgs($mode) {
    $sb = $st.saber; $ty = $st.saber_type; $s2 = $st.saber2; if ($mode -eq 'tutorial' -and ($sb -notlike 'single_*' -or $ty -ne 'single')) { $sb = 'single_1'; $ty = 'single'; $s2 = '' }   # DECISIONS: in the Tutorial only, a single saber with the first hilt (your colour)
    $sp = $SPECIES | Where-Object { $_.m -eq $st.ch_model } | Select-Object -First 1
    "+set g_char_model $($st.ch_model) +set g_char_skin_head $($st.ch_head) +set g_char_skin_torso $($st.ch_torso) +set g_char_skin_legs $($st.ch_lower) +set g_char_color_red $($st.ch_r) +set g_char_color_green $($st.ch_g) +set g_char_color_blue $($st.ch_b) +set g_saber $sb +set g_saber_color $($st.saber_color) +set g_saber_type $ty +set g_saber2 `"$s2`" +set g_saber2_color $($st.saber2_color) +set sex $($sp.sex) +set snd $($st.ch_model)"
}
# Boba Fett (t3_bounty) and the sandworm desert (t1_danger) joined the mission list switched off (Marcin, 2026-12-06)
if ($st.pool_v -lt 2) { $st.off_m = (@($st.off_m -split ',' | Where-Object { $_ }) + @('t3_bounty', 't1_danger') | Select-Object -Unique) -join ','; $st.pool_v = 2 }
# ---------------------------------------------------------------- settings (4:3)
$MISSION_NAMES = @{ t1_fatal = 'Bakura - Emergency Assistance'; t1_inter = 'Academy - Kyle''s Lesson'; t1_rail = 'Corellia - Cult Investigation'; t1_sour = 'Tatooine - Mercenary Activity'; t1_surprise = 'Tatooine - Droid Recovery'
    t2_dpred = 'Dosuun - Cult Investigation'; t2_rancor = 'Nar Kreeta - Rescue Mission'; t2_rogue = 'Coruscant - Capture Crime Lord'; t2_wedge = 'Kril''dor - Covert Operation'
    t3_byss = 'Byss - Force Theft'; t3_hevil = 'Yalara - Dismantle Device'; t3_rift = 'Chandrila - Cult Sighting'; t3_stamp = 'Tanaab - Cult Investigation'; t3_bounty = 'Boba Fett - Bounty Hunter'; t1_danger = 'Sandworm desert'
    hoth2 = 'Hoth - Base Under Attack'; hoth3 = 'Hoth - Escape'; vjun1 = 'Vjun - Approach'; vjun2 = 'Vjun - Inside the Base'; vjun3 = 'Vjun - Rosh'; taspir1 = 'Taspir - The Way In'; kor1 = 'Korriban - Valley'; kor2 = 'Korriban - Tomb' }
function Get-Pool($all, $key) { $off = @($st[$key] -split ',' | Where-Object { $_ }); $on = @($all | Where-Object { $off -notcontains $_ }); if ($on) { $on } else { $all } }
# Settings (Ania 2026-12-06): tabs. Game, Graphics, Sound, Controls (rebind keys), Missions, Arenas. Only what a casual
# player cares about; everything else is set to its best value without asking (see Write-GameConfig).
$SET_TABS = @(@{ id = 'game'; t = 'GAME' }, @{ id = 'gfx'; t = 'GRAPHICS' }, @{ id = 'snd'; t = 'SOUND' }, @{ id = 'keys'; t = 'CONTROLS' }, @{ id = 'mis'; t = 'MISSIONS' }, @{ id = 'arena'; t = 'ARENAS' })
# modern screen sizes, only those that fit this screen (the game can use any size; "Your screen" = the desktop's)
$RES_ALL = @('1280x720', '1366x768', '1600x900', '1920x1080', '1920x1200', '2560x1080', '2560x1440', '3440x1440', '3840x2160')
$scrB = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$RES = @('desktop') + @($RES_ALL | Where-Object { $p = $_.Split('x'); [int]$p[0] -le $scrB.Width -and [int]$p[1] -le $scrB.Height -and $_ -ne "$($scrB.Width)x$($scrB.Height)" })
$OPTS = @(
    @{ tab = 'game'; id = 'music'; t = 'Menu music'; ty = 'check'; tip = @('The music in this menu.') }
    @{ tab = 'game'; id = 'realsaber'; t = 'Realistic lightsabers'; ty = 'check'; tip = @('Lightsabers kill in a hit or two, yours and the enemies''.', 'Bosses and big monsters last a bit longer.') }
    @{ tab = 'game'; id = 'limbs'; t = 'Dismemberment'; ty = 'check'; tip = @('Lightsaber hits can cut off arms, hands and legs.') }
    @{ tab = 'game'; id = 'morefu'; t = 'More Force users'; ty = 'check'; tip = @('In missions, half of the enemies use the Force.', 'Enemies the story needs stay as they are.') }
    @{ tab = 'game'; id = 'subs'; t = 'Subtitles'; ty = 'cycle'; v = @(0, 1); n = @('Off', 'On'); tip = @('Text at the bottom of the screen when people talk.') }
    @{ tab = 'game'; id = 'fov'; t = 'Field of view'; ty = 'cycle'; v = @(80, 90, 100, 110); n = @('80 (original)', '90', '100', '110'); tip = @('How wide you see. Bigger shows more around you.') }
    @{ tab = 'gfx'; id = 'windowed'; t = 'Screen'; ty = 'cycle'; v = @(0, 1); n = @('Full screen', 'Window'); tip = @('Window: the game runs in a window on your desktop.') }
    @{ tab = 'gfx'; id = 'res'; t = 'Resolution'; ty = 'cycle'; v = $RES; n = @($RES | ForEach-Object { if ($_ -eq 'desktop') { "Your screen ($($scrB.Width) x $($scrB.Height))" } else { $_.Replace('x', ' x ') } }); tip = @('Smaller sizes run faster on weak computers.') }
    @{ tab = 'gfx'; id = 'dist'; t = 'Draw distance'; ty = 'cycle'; v = @(0, 1, 2); n = @('Original', 'Far (4x)', 'Very far (8x)'); tip = @('How far away people and things are still drawn.') }
    @{ tab = 'gfx'; id = 'gamma'; t = 'Brightness'; ty = 'bar'; min = 5; max = 20; tip = @('Click along the bar. The middle is the original brightness.') }
    @{ tab = 'gfx'; id = 'glow'; t = 'Glow around lightsabers and lights'; ty = 'check'; tip = @('A soft glow, as in the films.') }
    @{ tab = 'gfx'; id = 'shadows'; t = 'Shadows'; ty = 'cycle'; v = @(2, 1, 0); n = @('Detailed', 'Simple', 'Off'); tip = @('Shadows under people and things.') }
    @{ tab = 'gfx'; id = 'vsync'; t = 'V-sync (no tearing)'; ty = 'check'; tip = @('Stops the picture from tearing when you turn fast.') }
    @{ tab = 'gfx'; id = 'fps'; t = 'Frame limit'; ty = 'cycle'; v = @(60, 85, 120, 144); n = @('60', '85 (original)', '120', '144'); tip = @('The most pictures per second the game draws.') }
    @{ tab = 'snd'; id = 'vol'; t = 'Sound effects'; ty = 'bar'; min = 0; max = 10; tip = @('Click along the bar to set the volume.') }
    @{ tab = 'snd'; id = 'mvol'; t = 'Music'; ty = 'bar'; min = 0; max = 10; tip = @('Click along the bar to set the volume.') }
    @{ tab = 'snd'; id = 'vvol'; t = 'Voices'; ty = 'bar'; min = 0; max = 10; tip = @('Click along the bar to set the volume.') }
    @{ tab = 'keys'; id = 'sens'; t = 'Mouse speed'; ty = 'bar'; min = 1; max = 20; tip = @('Click along the bar. Right = faster turning.') }
    @{ tab = 'keys'; id = 'invert'; t = 'Invert mouse (up looks down)'; ty = 'check'; tip = @('For flight-game fans.') })
# keys: one or two per action. sp/mp = the game's command in missions / arenas (they differ a little)
$ACTIONS = @(
    @{ id = 'fwd'; t = 'Forward'; c = '+forward'; d = 'W UPARROW' }, @{ id = 'back'; t = 'Back'; c = '+back'; d = 'S DOWNARROW' },
    @{ id = 'left'; t = 'Left'; c = '+moveleft'; d = 'A LEFTARROW' }, @{ id = 'right'; t = 'Right'; c = '+moveright'; d = 'D RIGHTARROW' },
    @{ id = 'jump'; t = 'Jump / skip cutscene'; sp = '+moveup;+use 250;-use 250'; mp = '+moveup'; d = 'SPACE' }, @{ id = 'crouch'; t = 'Crouch'; c = '+movedown'; d = 'C CTRL' },
    @{ id = 'walk'; t = 'Walk'; c = '+speed'; d = 'SHIFT' }, @{ id = 'attack'; t = 'Attack'; c = '+attack'; d = 'MOUSE1' },
    @{ id = 'alt'; t = 'Second attack'; c = '+altattack'; d = 'MOUSE2' }, @{ id = 'use'; t = 'Use'; c = '+use'; d = 'E R' },
    # V as the second Force key (Ania 2026-12-08); the camera moved to B. (A comment here once hid "Next Force power"; fixed 2026-12-16.)
    @{ id = 'force'; t = 'Use Force power'; c = '+useforce'; d = 'F V' }, @{ id = 'fnext'; t = 'Next Force power'; c = 'forcenext'; d = 'X' },
    @{ id = 'fprev'; t = 'Prev. Force power'; c = 'forceprev'; d = 'Z' }, @{ id = 'push'; t = 'Force Push'; c = 'force_throw'; d = 'Q F1' },
    @{ id = 'pull'; t = 'Force Pull'; c = 'force_pull'; d = 'G F2' }, @{ id = 'speed'; t = 'Force Speed'; c = 'force_speed'; d = 'F3' },
    @{ id = 'sight'; t = 'Force Sight'; sp = 'force_sight'; mp = 'force_seeing'; d = 'F4' }, @{ id = 'wnext'; t = 'Next weapon'; c = 'weapnext'; d = 'MWHEELDOWN' },
    @{ id = 'wprev'; t = 'Prev. weapon'; c = 'weapprev'; d = 'MWHEELUP' }, @{ id = 'style'; t = 'Lightsaber style'; c = 'saberAttackCycle'; d = 'MOUSE3 L' },
    @{ id = 'cam'; t = 'Camera (1st / 3rd person)'; c = 'cg_thirdperson !'; d = 'B' }, @{ id = 'info'; t = 'Objectives / score'; sp = 'datapad'; mp = '+scores'; d = 'TAB' },
    # Ania 2026-12-16: pictures for the Nexus Mods page. The game's own screenshot command (JPG, Game\base\screenshots)
    @{ id = 'shot'; t = 'Screenshot'; c = 'screenshot'; d = 'F12' })
$KEY_NAMES = @{ MOUSE1 = 'Left mouse'; MOUSE2 = 'Right mouse'; MOUSE3 = 'Middle mouse'; MOUSE4 = 'Mouse 4'; MOUSE5 = 'Mouse 5'; MWHEELUP = 'Wheel up'; MWHEELDOWN = 'Wheel down'
    UPARROW = 'Up'; DOWNARROW = 'Down'; LEFTARROW = 'Left'; RIGHTARROW = 'Right'; SPACE = 'Space'; SHIFT = 'Shift'; CTRL = 'Ctrl'; ALT = 'Alt'; TAB = 'Tab'; ENTER = 'Enter'; BACKSPACE = 'Backspace'; CAPSLOCK = 'Caps Lock'; INS = 'Insert'; DEL = 'Delete'; PGUP = 'Page Up'; PGDN = 'Page Down'; HOME = 'Home'; END = 'End' }
function Get-KeyLabel($k) { if ($KEY_NAMES[$k]) { $KEY_NAMES[$k] } elseif ($k -like 'KP_*') { 'Num ' + $k.Substring(3) } else { $k } }
# a key press in the menu -> the game's name for that key
function Get-GameKey($kc) {
    $s = [string]$kc
    if ($s -match '^[A-Z]$') { return $s }; if ($s -match '^D(\d)$') { return $Matches[1] }; if ($s -match '^F(\d+)$') { return $s }
    $m = @{ Space = 'SPACE'; ShiftKey = 'SHIFT'; LShiftKey = 'SHIFT'; RShiftKey = 'SHIFT'; ControlKey = 'CTRL'; LControlKey = 'CTRL'; RControlKey = 'CTRL'; Menu = 'ALT'; LMenu = 'ALT'; RMenu = 'ALT'; Tab = 'TAB'; Return = 'ENTER'; Back = 'BACKSPACE'; Capital = 'CAPSLOCK'
        Up = 'UPARROW'; Down = 'DOWNARROW'; Left = 'LEFTARROW'; Right = 'RIGHTARROW'; Insert = 'INS'; Delete = 'DEL'; Home = 'HOME'; End = 'END'; PageUp = 'PGUP'; Next = 'PGDN'
        OemSemicolon = ';'; Oemcomma = ','; OemPeriod = '.'; OemQuestion = '/'; OemMinus = '-'; Oemplus = '='; OemOpenBrackets = '['; Oem6 = ']'; Oem7 = "'"
        NumPad0 = 'KP_INS'; NumPad1 = 'KP_END'; NumPad2 = 'KP_DOWNARROW'; NumPad3 = 'KP_PGDN'; NumPad4 = 'KP_LEFTARROW'; NumPad5 = 'KP_5'; NumPad6 = 'KP_RIGHTARROW'; NumPad7 = 'KP_HOME'; NumPad8 = 'KP_UPARROW'; NumPad9 = 'KP_PGUP' }
    $m[$s]
}
function Get-Keys($a) { $v = $st["key_$($a.id)"]; if ($null -eq $v) { $v = $a.d }; @(([string]$v).Split(' ') | Where-Object { $_ }) }
function Set-Key($aid, $slot, $key) {
    # a key does one thing: it is taken off any other action first
    foreach ($a in $ACTIONS) { $ks = [Collections.ArrayList]@(Get-Keys $a); if ($ks -contains $key) { $ks.Remove($key); $st["key_$($a.id)"] = $ks -join ' ' } }
    $a = $ACTIONS | Where-Object { $_.id -eq $aid }; $ks = [Collections.ArrayList]@(Get-Keys $a)
    if ($slot -lt $ks.Count) { $ks[$slot] = $key } else { [void]$ks.Add($key) }
    $st["key_$aid"] = $ks -join ' '
}
function Get-SettingsButtons {
    $l = @(); for ($i = 0; $i -lt $SET_TABS.Count; $i++) { $l += @{ id = "tab_$($SET_TABS[$i].id)"; r = @((30 + $i * 158), 92, 150, 40) } }
    $tab = $st.set_tab; $y = 160
    foreach ($o in ($OPTS | Where-Object { $_.tab -eq $tab })) { $l += @{ id = $o.id; r = @(520, $y, 400, 34) }; $y += 50 }
    if ($tab -eq 'keys') {
        for ($i = 0; $i -lt $ACTIONS.Count; $i++) { $x = 30 + [Math]::Floor($i / 12) * 480; $yy = 280 + ($i % 12) * 34; $l += @{ id = "k_$($ACTIONS[$i].id)_0"; r = @(($x + 210), $yy, 120, 30) }, @{ id = "k_$($ACTIONS[$i].id)_1"; r = @(($x + 336), $yy, 120, 30) } }
        $l += @{ id = 'keyreset'; r = @(30, 690, 220, 40) }
    }
    if ($tab -eq 'mis') { for ($i = 0; $i -lt $MISSIONS.Count; $i++) { $l += @{ id = "m$i"; r = @((40 + [Math]::Floor($i / 12) * 470), (196 + ($i % 12) * 38), 440, 30) } }; $l += @{ id = 'mall'; r = @(700, 150, 110, 30) }, @{ id = 'mnone'; r = @(830, 150, 120, 30) } }
    if ($tab -eq 'arena') { for ($i = 0; $i -lt $FFA.Count; $i++) { $l += @{ id = "f$i"; r = @(40, (196 + $i * 40), 440, 32) } }; for ($i = 0; $i -lt $DUEL.Count; $i++) { $l += @{ id = "d$i"; r = @(510, (196 + $i * 40), 440, 32) } } }
    $l += @{ id = 'back'; r = @(800, 690, 170, 46) }
    $l
}
function Get-SetTip($id) {
    $o = $OPTS | Where-Object { $_.id -eq $id } | Select-Object -First 1; if ($o) { return $o.tip }
    if ($id -match '^tab_') { return @() }
    if ($id -match '^k_') { return @('Click a box, then press a key or a mouse button (Esc: cancel,', 'Delete: clear). A key does only one thing.') }
    $fixed = @{ keyreset = @('Put every key back the way it came.'); mall = @('Tick every mission.'); mnone = @('Untick all missions but the first one.'); back = @('Back to the main menu.') }
    if ($fixed[$id]) { return $fixed[$id] }
    if ($id -match '^m(\d+)$') { return @('Ticked: this mission can come up.') }; if ($id -match '^[fd](\d+)$') { return @('Ticked: this arena can come up.') }; $null
}
# main menu tips (Ania: some buttons had none; the main menu had no tips at all)
$MENU_TIP = @{
    reset = @('Erase your kills, wins and credits.')
    diff = @('How tough the enemies are. Click to change.')
    enemy = @('Who you fight. Click to change.', 'Sith is the normal game. Republic Jedi are harder.')
    shop = @('Spend your credits on weapons and Force upgrades.', 'They are yours in missions and arenas.')
    character = @('Choose how you look and your lightsaber.')
    settings = @('Game, picture, sound and key settings.')
    mission = @('Play a random story mission.', 'Winning it pays 1000 credits.')
    ffa = @('Everyone fights everyone. Reach the kill target', 'before you lose all 5 lives.')
    duel = @('Enemy Force users come at you in small waves.', 'Beat 10 or 15 of them before you lose all 3 lives.')
    tutorial = @('Practise your Force powers and lightsaber.')
    credits = @('Who made Jedi Millennium and Jedi Academy.')
    exit = @('Close Jedi Millennium.')
}
function Get-MenuTip($id) {
    if ($id -match '^m_(.+)$') { return Get-SetTip $Matches[1] }
    if ($id -eq 'enemy') { return $(switch ($st.enemy) {   # Ania 2026-12-08: the story behind each side
        'Republic' { @('Alternative timeline: play as a Dark Jedi, fighting', 'both the Sith cults and the last of the Jedi.', 'Click to change.') }   # Ania 2026-12-09: you play a Dark Jedi, not a Sith
        'Sith' { @('Default timeline: the Jedi try to stop a Sith cult', 'from taking back control of the galaxy.', 'Click to change.') }
        default { @('Each match picks Sith or Republic at random.', 'Click to change.') } }) }
    $MENU_TIP[$id]
}
function Draw-Tip($g, $lines, $r) {
    $sc = 16 / $ergo.pt; $w = 24 + ($lines | ForEach-Object { $ergo.Width($_, $sc) } | Measure-Object -Maximum).Maximum; $h = 12 + $lines.Count * 24
    $x = [Math]::Max(6, [Math]::Min($script:VW - $w - 6, $r[0] + $r[2] / 2 - $w / 2)); $y = $r[1] + $r[3] + 8; if ($y + $h -gt $script:VH - 6) { $y = $r[1] - 8 - $h }
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(235, 0, 0, 14))), [float]$x, [float]$y, [float]$w, [float]$h)
    $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(200, $GOLD)), 1), [float]$x, [float]$y, [float]$w, [float]$h)
    $yy = $y + 6; foreach ($tl in $lines) { $ergo.Text($g, $x + 12, $yy, $tl, $sc, $C::FromArgb(255, 235, 200), 1, $true); $yy += 24 }
}
function Draw-Check($g, $x, $y, $on, $text, $px = 15) {
    Draw-Frame $g $x ($y + 2) 18 18 $img.small $GOLD 1 0.95
    if ($on) { $pen = New-Object Drawing.Pen $GOLD, 3; $g.DrawLines($pen, [Drawing.PointF[]]@((New-Object Drawing.PointF ($x + 3), ($y + 11)), (New-Object Drawing.PointF ($x + 8), ($y + 16)), (New-Object Drawing.PointF ($x + 16), ($y + 4)))) }
    if ($text) { $ergo.Text($g, $x + 28, $y + 1, $text, $px / $ergo.pt, $(if ($on) { $WHITE } else { $GREY }), 1, $true) }
}
function Build-Settings {
    $b = New-Object Drawing.Bitmap $SW, $SH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, 0, -125, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(150, 0, 0, 10))), 0, 0, $SW, $SHOP_H)
    $sc = 1 / $ergo.pt
    $hope.Text($g, 30, 22, 'SETTINGS', 46 / $hope.pt, $GOLD, 1, $true)
    $tab = $st.set_tab
    for ($i = 0; $i -lt $SET_TABS.Count; $i++) { $on = $SET_TABS[$i].id -eq $tab; Draw-Frame $g (30 + $i * 158) 92 150 40 $(if ($on) { $img.big } else { $img.small }) $(if ($on) { $GOLD } else { $BLUE }) $(if ($on) { 2 } else { 1 }) 0.95; Draw-Label $g $hope (30 + $i * 158) 102 150 $SET_TABS[$i].t 18 $(if ($on) { $GOLD } else { $GREY }) }
    Draw-Frame $g 20 144 960 616 $img.small $BLUE 1 0.6
    $y = 160
    foreach ($o in ($OPTS | Where-Object { $_.tab -eq $tab })) {
        $ergo.Text($g, 60, $y + 5, $o.t, 21 * $sc, $WHITE, 1, $true); $v = $st[$o.id]
        if ($o.ty -eq 'check') { Draw-Check $g 520 ($y + 4) ([bool]$v) $(if ($v) { 'On' } else { 'Off' }) 20 }
        elseif ($o.ty -eq 'cycle') { $i = [Array]::IndexOf(@($o.v | ForEach-Object { [string]$_ }), [string]$v); if ($i -lt 0) { $i = 0 }; Draw-Frame $g 520 $y 400 34 $img.big $GOLD 1 0.95; Draw-Label $g $ergo 520 ($y + 6) 400 $o.n[$i] 19 $GOLD; $ergo.Text($g, 892, $y + 5, '>', 20 * $sc, $GREY, 1, $true) }
        else { Draw-Frame $g 520 ($y + 6) 400 22 $img.small $GOLD 1 0.95; $f = ([double]$v - $o.min) / ($o.max - $o.min); $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(200, $GOLD))), 522, ($y + 8), [float](396 * $f), 18); $ergo.Text($g, 930, $y + 5, [string]$v, 18 * $sc, $GREY, 1, $true) }
        $y += 50
    }
    if ($tab -eq 'keys') {
        $ergo.Text($g, 40, 252, 'KEYS', 18 * $sc, $YEL, 1, $true); $ergo.Text($g, 120, 254, 'Click a box, then press the key or mouse button you want.', 15 * $sc, $GREY, 1, $true)
        for ($i = 0; $i -lt $ACTIONS.Count; $i++) {
            $a = $ACTIONS[$i]; $x = 30 + [Math]::Floor($i / 12) * 480; $yy = 280 + ($i % 12) * 34; $ks = @(Get-Keys $a)
            $ergo.Text($g, $x + 10, $yy + 5, $a.t, 16 * $sc, $WHITE, 1, $true)
            foreach ($s in 0, 1) {
                $wait = $script:keyWait -and $script:keyWait.a -eq $a.id -and $script:keyWait.s -eq $s
                Draw-Frame $g ($x + 210 + $s * 126) $yy 120 30 $img.small $(if ($wait) { $YEL } else { $BLUE }) 1 0.95
                $kt = $(if ($wait) { 'PRESS A KEY' } elseif ($s -lt $ks.Count) { Get-KeyLabel $ks[$s] } else { '-' })
                Draw-Label $g $ergo ($x + 210 + $s * 126) ($yy + 6) 120 $kt 14 $(if ($wait) { $YEL } elseif ($s -lt $ks.Count) { $GOLD } else { $GREY })
            }
        }
        Draw-Frame $g 30 690 220 40 $img.small $GOLD 1 0.95; Draw-Label $g $hope 30 700 220 'DEFAULT KEYS' 17 $GOLD
    }
    if ($tab -eq 'mis') {
        $ergo.Text($g, 40, 156, 'Ticked = can come up. At least one always stays on.', 16 * $sc, $GREY, 1, $true)
        Draw-Frame $g 700 150 110 30 $img.small $GOLD 1 0.95; Draw-Label $g $hope 700 156 110 'ALL' 16 $GOLD
        Draw-Frame $g 830 150 120 30 $img.small $GOLD 1 0.95; Draw-Label $g $hope 830 156 120 'NONE' 16 $GOLD
        $off = @($st.off_m -split ','); for ($i = 0; $i -lt $MISSIONS.Count; $i++) { $m = $MISSIONS[$i]; Draw-Check $g (40 + [Math]::Floor($i / 12) * 470) (196 + ($i % 12) * 38) ($off -notcontains $m) $MISSION_NAMES[$m] 18 }
    }
    if ($tab -eq 'arena') {
        $ergo.Text($g, 40, 160, 'FREE ARENA', 18 * $sc, $YEL, 1, $true); $ergo.Text($g, 510, 160, 'DUEL ARENA', 18 * $sc, $YEL, 1, $true)
        $off = @($st.off_f -split ','); for ($i = 0; $i -lt $FFA.Count; $i++) { Draw-Check $g 40 (196 + $i * 40) ($off -notcontains $FFA[$i]) (Get-ArenaName $FFA[$i]) 18 }
        $off = @($st.off_d -split ','); for ($i = 0; $i -lt $DUEL.Count; $i++) { Draw-Check $g 510 (196 + $i * 40) ($off -notcontains $DUEL[$i]) (Get-ArenaName $DUEL[$i]) 18 }
    }
    Draw-Frame $g 800 690 170 46 $img.big $GOLD 2 1; Draw-Label $g $hope 800 700 170 'BACK' 26 $GOLD
    $g.Dispose(); $b
}
function Switch-Off($key, $all, $name) {
    $off = [Collections.ArrayList]@($st[$key] -split ',' | Where-Object { $_ })
    if ($off -contains $name) { $off.Remove($name) } elseif ($off.Count -lt $all.Count - 1) { [void]$off.Add($name) } else { Show-Note @((Line 'ONE MUST STAY ON' 30 $GOLD)) 2; return }
    $st[$key] = $off -join ','
}
# bars: Min/Max take 0.0 and 1.0; with whole numbers PowerShell picked the whole-number versions and a bar jumped to an end (Ania: sliders did not work)
function Invoke-SettingsClick($id, $ex) {
    $o = $OPTS | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if ($id -match '^tab_(.+)$') { $st.set_tab = $Matches[1]; $script:keyWait = $null; $script:btns = Get-SettingsButtons }
    elseif ($o -and $o.ty -eq 'check') { $st[$id] = 1 - [int]$st[$id] }
    elseif ($o -and $o.ty -eq 'cycle') { $vs = @($o.v | ForEach-Object { [string]$_ }); $i = [Array]::IndexOf($vs, [string]$st[$id]); $nv = $o.v[($i + 1) % $vs.Count]; $st[$id] = $nv }   # one button: each click goes to the next choice
    elseif ($o -and $o.ty -eq 'bar') { $f = [Math]::Max(0.0, [Math]::Min(1.0, ($ex - 522) / 396.0)); $st[$id] = [int][Math]::Round($o.min + $f * ($o.max - $o.min)) }
    elseif ($id -match '^k_(\w+)_(\d)$') { $script:keyWait = @{ a = $Matches[1]; s = [int]$Matches[2] } }
    elseif ($id -eq 'keyreset') { foreach ($a in $ACTIONS) { $st.Remove("key_$($a.id)") }; $script:keyWait = $null }
    elseif ($id -match '^m(\d+)$') { Switch-Off 'off_m' $MISSIONS $MISSIONS[[int]$Matches[1]] }
    elseif ($id -eq 'mall') { $st.off_m = '' }
    elseif ($id -eq 'mnone') { $st.off_m = ($MISSIONS | Select-Object -Skip 1) -join ',' }
    elseif ($id -match '^f(\d+)$') { Switch-Off 'off_f' $FFA $FFA[[int]$Matches[1]] }
    elseif ($id -match '^d(\d+)$') { Switch-Off 'off_d' $DUEL $DUEL[[int]$Matches[1]] }
    if ($id -eq 'music') { if ($st.music) { $music.Play() } else { $music.Pause() } }
    Save-Stats; $script:setBmp = Build-Settings
}
# a key or mouse button pressed while a key box waits for one
function Set-WaitedKey($key) {
    $w = $script:keyWait; $script:keyWait = $null
    if ($key -eq 'DEL') { $a = $ACTIONS | Where-Object { $_.id -eq $w.a }; $ks = [Collections.ArrayList]@(Get-Keys $a); if ($w.s -lt $ks.Count) { $ks.RemoveAt($w.s) }; $st["key_$($w.a)"] = $ks -join ' ' }
    elseif ($key) { Set-Key $w.a $w.s $key }
    Save-Stats; $script:setBmp = Build-Settings; $form.Invalidate()
}
# What the game reads at start: its own config file (jaconfig.cfg / jampconfig.cfg in the private copy) gets our keys and
# settings before it starts, so even the picture settings that need a restart are right from the first frame.
# Not asked, always best (the game's defaults were made for 2003 computers): full-size, uncompressed textures, 44 kHz sound.
# Ania 2026-12-08: characters were low-poly; her saved game config had low-detail values back (lodbias 2, lodscale 4), so the
# non-restart ones are set again from the start file once the game runs: models always at full detail
$DETAIL_CMDS = "r_lodbias -2`r`nr_lodscale 20`r`nr_lodCurveError 10000`r`nr_dynamiclight 1`r`nr_flares 1`r`ncg_marks 1`r`n"
function Write-GameConfig($which) {
    $file = Join-Path $GAME $(if ($which -eq 'sp') { 'base\jaconfig.cfg' } else { 'base\jampconfig.cfg' })
    $v = [ordered]@{ r_picmip = 0; r_texturebits = 32; r_ext_compress_textures = 0; r_detailtextures = 1; r_textureMode = 'GL_LINEAR_MIPMAP_LINEAR'; r_ext_texture_filter_anisotropic = 16; s_khz = 44
        r_lodbias = -2; r_lodscale = 20; r_lodCurveError = 10000; r_subdivisions = 2; r_dynamiclight = 1; r_flares = 1; cg_marks = 1; r_DynamicGlow = $st.glow; cg_shadows = $st.shadows; r_swapInterval = $st.vsync; com_maxfps = $st.fps
        r_gamma = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.0}', $st.gamma / 10.0)
        # Brightness is done inside the game's own picture, not with the screen-wide colour curve (Ania 2026-12-08: too bright
        # again, windowed and fullscreen; the curve is shared with Windows, the graphics driver and its overlay); 32-bit colour, not 16
        r_ignorehwgamma = 1; r_colorbits = 32
        s_volume = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.0}', $st.vol / 10.0); s_musicvolume = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.0}', $st.mvol / 10.0); s_volumeVoice = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.0}', $st.vvol / 10.0)
        sensitivity = $st.sens; m_pitch = $(if ($st.invert) { '-0.022' } else { '0.022' }); cg_fov = $st.fov; con_notifytime = -1 }   # -1, not 0 (2026-12-16, Ania saw timescale lines top left): with 0 the game still draws a console line on the frame it is printed (OpenJK cl_console.cpp: shown while "time since printed > con_notifytime*1000" is false), so lines flickered there; -1 hides every one
    if ($which -eq 'sp') { $v.g_subtitles = $st.subs }
    $names = @($v.Keys | ForEach-Object { $_.ToLower() })
    $old = @(); if (Test-Path -LiteralPath $file) { $old = @(Get-Content -LiteralPath $file | Where-Object { $_ -notmatch '^\s*(unbindall|bind\s)' -and -not ($_ -match '^\s*seta?\s+(\S+)' -and $names -contains $Matches[1].ToLower()) }) }
    $out = @('unbindall')
    foreach ($a in $ACTIONS) { $cmd = $(if ($a.c) { $a.c } elseif ($which -eq 'sp') { $a.sp } else { $a.mp }); foreach ($k in Get-Keys $a) { $out += "bind $k `"$cmd`"" } }
    foreach ($n in 1..9) { $out += "bind $n `"weapon $n`"" }; $out += 'bind 0 "weapon 0"'   # number keys pick weapons, as in the original game
    foreach ($k in $v.Keys) { $out += "seta $k `"$($v[$k])`"" }
    Set-Content -LiteralPath $file -Value ($out + $old) -Encoding ASCII
    # The game runs its own low.cfg at every start when the graphics card's name contains "GeForce" (game code: an old-card check;
    # found 2026-12-08, Ania's RTX 3050 got low textures, low-poly models and 11 kHz sound). A private low.cfg with full detail
    # takes its place (a loose file in the private copy wins over the game's archive).
    $low = "set r_picmip 0`r`nset r_lodbias -2`r`nset r_lodscale 20`r`nset r_lodcurveError 10000`r`nset r_subdivisions 2`r`nset r_detailtextures 1`r`nset r_dynamiclight 1`r`nset r_flares 1`r`nset cg_marks 1`r`nset cg_shadows $($st.shadows)`r`nset r_texturebits 32`r`nset r_texturebitslm 32`r`nset r_colorbits 32`r`nset r_depthbits 24`r`nset r_surfaceSprites 1`r`nset r_weatherScale 1`r`nset r_noportals 0`r`nset s_khz 44`r`n"
    Set-Content -LiteralPath (Join-Path $GAME 'base\low.cfg') -Value $low -Encoding ASCII -NoNewline
}
# ---------------------------------------------------------------- end screen (4:3, after every match)
# The match's last screenshot, blurred and darkened, behind the result (DECISIONS: dark background with the map's screenshot blurred).
function Build-End($r) {
    $H = $script:VH; $b = New-Object Drawing.Bitmap $SW, $H; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBilinear'; $g.SmoothingMode = 'AntiAlias'
    $shot = $null; if ($r.shot) { try { $shot = [Drawing.Image]::FromFile($r.shot) } catch { Write-Log "no end picture: $_" } }
    if ($shot) {
        # blur: shrink to 1/12, then draw it big again (smooth scaling makes it soft)
        $sm = New-Object Drawing.Bitmap ([int]($SW / 12)), ([int]($H / 12)); $gs = [Drawing.Graphics]::FromImage($sm); $gs.InterpolationMode = 'HighQualityBilinear'
        $k = [Math]::Max($sm.Width / $shot.Width, $sm.Height / $shot.Height); $gs.DrawImage($shot, ($sm.Width - $shot.Width * $k) / 2, ($sm.Height - $shot.Height * $k) / 2, $shot.Width * $k, $shot.Height * $k); $gs.Dispose(); $shot.Dispose()
        $g.DrawImage($sm, -20, -20, $SW + 40, $H + 40); $sm.Dispose()
    } else { $g.DrawImage($img.bg, 0, ($H - 1000) / 2, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55) }
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(165, 0, 0, 8))), 0, 0, $SW, $H)
    $g.Dispose(); $script:endItems = @(Get-EndItems $r); $script:endT0 = [datetime]::Now; $script:endDone = $false; $b
}
# Ania 2026-12-10: the end screen's texts come one by one (title, kills, time, each objective, then its DONE / FAILED, money,
# CONTINUE). Each line is drawn once into a small picture; the window fades and slides them in. A click or key during it shows
# everything at once; the next one continues.
function New-TextPic($f, $text, $px, $col, $tail = $null) {   # $tail: credits after the text, in the credits yellow (Ania 2026-12-10)
    $sc = $px / $f.pt; $tw = $f.Width($text, $sc); $gap = $(if ($tail) { $f.Width('   ', $sc) } else { 0 }); $w = [int][Math]::Ceiling($tw + $gap + $(if ($tail) { $f.Width($tail, $sc) } else { 0 })) + 12; $h = [int][Math]::Ceiling($px * 1.9) + 6
    $b = New-Object Drawing.Bitmap ([Math]::Max(1, $w)), $h; $g = [Drawing.Graphics]::FromImage($b); $f.Text($g, 2, 2, $text, $sc, $col, 1, $true)
    if ($tail) { $f.Text($g, 2 + $tw + $gap, 2, $tail, $sc, $YEL, 1, $true) }; $g.Dispose(); $b
}
function Get-FitPx($f, $text, $px, $maxW, $minPx) { while ($px -gt $minPx -and $f.Width($text, $px / $f.pt) -gt $maxW) { $px -= 1 }; $px }
function Get-EndItems($r) {
    $objs = @($r.rows | Where-Object { $_.obj }); $mis = $objs.Count -gt 0
    $plain = @($r.rows | Where-Object { -not $_.obj -and -not $_.head }).Count
    # where things go: missions with objectives are packed tighter
    $titleY = $(if ($mis) { 100 } else { 156 }); $ruleY = $(if ($mis) { 168 } else { 250 }); $y = $(if ($mis) { 186 } else { 290 })
    $step = $(if ($mis) { 40 } else { 58 });   # many objectives: the other lines move closer
    $rowPx = $(if ($mis) { 26 } else { 30 })
    $objStep = 34; if ($mis) { $free = $script:VH - 122 - $y - $plain * $step - 52; $objStep = [Math]::Max(26, [Math]::Min(34, [Math]::Floor($free / $objs.Count))) }   # 26: text stays 16 px (smaller letters spaced badly, test 2026-12-10)
    $objPx = [Math]::Min(20, [Math]::Floor($objStep * 0.62))
    $t = 0.15; $items = @(); $lastObj = $false
    $px = Get-FitPx $hope $r.title 72 940 30   # long titles get smaller
    $items += @{ k = 'title'; pic = (New-TextPic $hope $r.title $px $r.color); cx = $SW / 2; y = $titleY - $px / 2; t = $t; snd = 'stamp' }; $t += 0.45
    if ($r.sub) { $items += @{ k = 'line'; pic = (New-TextPic $ergo $r.sub 24 $WHITE); cx = $SW / 2; y = $titleY + $px * 0.72; t = $t; snd = 'line' }; $t += 0.4 }   # why it ended (Ania 2026-12-16: "You ran out of 5 lives")
    $items += @{ k = 'rule'; y = $ruleY; c = $r.color; t = $t }; $t += 0.35
    foreach ($row in $r.rows) {   # in their order: kills, time, objectives, bonus, money
        if ($row.head) { $y += 6; $items += @{ k = 'line'; pic = (New-TextPic $hope $row.t 18 $OBJ_BLUE); cx = $SW / 2; y = $y; t = $t; snd = 'line' }; $y += 34; $t += 0.4; continue }
        if ($row.obj) {
            $txt = $row.t; $op = Get-FitPx $ergo $txt $objPx 600 15
            while ($ergo.Width($txt, $op / $ergo.pt) -gt 600 -and $txt.Length -gt 4) { $txt = $txt.Substring(0, $txt.Length - 4).TrimEnd() + '...' }   # still too long: cut
            $q = $row.s -eq '???'
            $items += @{ k = 'line'; pic = (New-TextPic $ergo $txt $op $(if ($q) { $C::FromArgb(130, 130, 140) } else { $OBJ_BLUE })); x = 130; y = $y; t = $t; snd = 'line' }
            if (-not $q) { $sc = $(if ($row.s -eq 'DONE') { $C::FromArgb(120, 220, 120) } else { $RED2 }); $items += @{ k = 'stamp'; pic = (New-TextPic $hope $row.s ([Math]::Max(15, $objPx)) $sc); rx = 870; y = $y - 2; t = $t + 0.35; snd = 'stamp' } }
            $y += $objStep; $t += 0.6; $lastObj = $true; continue
        }
        if ($lastObj) { $y += 12; $lastObj = $false }
        $pic = New-TextPic $ergo $row.t $rowPx $row.c $row.p
        if ($row.money) { $ic = $(if ($rowPx -ge 30) { 38 } else { 32 }); $items += @{ k = 'line'; pic = $pic; cx = $SW / 2 + ($ic + 10) / 2; y = $y; t = $t; icon = $ic; snd = 'line' } }
        else { $items += @{ k = 'line'; pic = $pic; cx = $SW / 2; y = $y; t = $t; snd = 'line' } }
        $y += $step; $t += 0.45
    }
    $bb = New-Object Drawing.Bitmap 212, 68; $g = [Drawing.Graphics]::FromImage($bb); Draw-Frame $g 6 6 200 56 $img.big $GOLD 2 1; Draw-Label $g $hope 6 18 200 'CONTINUE' 30 $GOLD; $g.Dispose()
    $items += @{ k = 'line'; pic = $bb; x = 394; y = $script:VH - 116; t = $t + 0.2; snd = 'line' }
    $items
}
# one frame of the end screen; $all: everything fully shown (used once at the end to bake the final picture)
function Draw-EndItems($g, $all = $false) {
    $now = ([datetime]::Now - $script:endT0).TotalSeconds; $done = $true
    foreach ($it in $script:endItems) {
        $e = $(if ($all) { 1.0 } else { [Math]::Max(0.0, [Math]::Min(1.0, ($now - $it.t) / 0.35)) }); if ($e -lt 1) { $done = $false }; if ($e -le 0) { continue }
        $ez = 1 - [Math]::Pow(1 - $e, 3)
        if ($it.snd -and -not $it.played -and -not $all) { $it.played = $true; $(if ($it.snd -eq 'stamp') { $sndStamp } else { $sndLine }).Fire() }   # a sound as each line comes in (Ania 2026-12-10)
        if ($it.k -eq 'rule') { $hw = 380 * $ez; $g.DrawLine((New-Object Drawing.Pen ($C::FromArgb([int](150 * $e), $it.c)), 2), [float]($SW / 2 - $hw), [float]$it.y, [float]($SW / 2 + $hw), [float]$it.y); continue }
        $p = $it.pic; $k = 1.0; $dy = 0
        if ($it.k -eq 'title') { $k = 1.18 - 0.18 * $ez } elseif ($it.k -eq 'stamp') { $k = 1.7 - 0.7 * $ez } else { $dy = 14 * (1 - $ez) }
        $w = $p.Width * $k; $h = $p.Height * $k
        $x = $(if ($null -ne $it.cx) { $it.cx - $w / 2 } elseif ($null -ne $it.rx) { $it.rx - $p.Width / 2 - $w / 2 } else { $it.x })   # rx: right edge (the stamp grows around its middle)
        $y = $it.y + $dy - ($h - $p.Height) / 2
        if ($it.icon) { Draw-Icon $g $img.money ($x - $it.icon - 10) ($y + 2) $it.icon $e }
        [JM]::Draw($g, $p, $x, $y, $w, $h, $e)
    }
    $done
}
function Skip-EndAnim { $script:endT0 = [datetime]::Now.AddSeconds(-600); foreach ($it in $script:endItems) { $it.played = $true } }   # everything at once, without a burst of sounds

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
    $box = & $R 42 314 320 114   # text straight on the game's grid panel, as on the mission-choice screen
    $lines = $(if ($mode -eq 'ffa') { @('A free-for-all fight against the enemy side''s', 'Force users. Everyone fights everyone.', '', 'Reach the kill target before you run out of', '5 lives. Only your own kills count.') } else { @('The enemy side''s Force users come at you in', 'waves of 1, 2 or 3.', '', 'Defeat 10 or 15 of them before you run out of', '3 lives. The next wave comes 3 s after the last.') })
    $y = $box.Y + 10; foreach ($l in $lines) { $ergo.Text($g, $box.X + 12, $y, $l, 17 / $ergo.pt, $WHITE, 1, $true); $y += 26 }
    $side = $st.enemy; $ic = $(if ($side -eq 'Republic') { $img.rep } elseif ($side -eq 'Sith') { $img.sith } else { $null })
    $pr = & $R 415 312 149 100
    if ($ic) { Draw-Icon $g $ic ($pr.X + $pr.Width / 2 - 60) ($pr.Y + 4) 120 } else { Draw-Icon $g $img.sith ($pr.X + 10) ($pr.Y + 20) 80; Draw-Icon $g $img.rep ($pr.X + $pr.Width - 90) ($pr.Y + 20) 80 }
    Draw-Label $g $ergo $pr.X ($pr.Y + $pr.Height + 8) $pr.Width "ENEMIES: $($side.ToUpper())" 14 $GREY
    $sl = New-Object Drawing.Pen ($C::FromArgb(28, 0, 0, 0)), 1; for ($yy = 0; $yy -lt $SH; $yy += 3) { $g.DrawLine($sl, 0, $yy, $SW, $yy) }   # scanlines, like the game's mission-choice screen
    $pa = & $R 395 440 202 20; Draw-Label $g $hope $pa.X ($pa.Y - 1) $pa.Width 'PRESS ANYWHERE TO CONTINUE' 13 $C::FromArgb(255, 174, 0)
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
    if ($script:view -eq 'end' -and $v -ne 'end') { Stop-EndMusic }
    $script:view = $v; $script:hover = $null; $script:note = $null
    if ($v -eq 'end') { $script:VW = $SW; $script:VH = $(if ($script:result.tall) { $END_H } else { $SH }); $script:btns = @(@{ id = 'continue'; r = @(400, ($script:VH - 110), 200, 56) }); $script:endBmp = Build-End $script:result; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $script:VH, ($wa.Width - 40) / $SW)) }   # missions: taller (END_H)
    elseif ($v -eq 'brief') { $script:VW = $SW; $script:VH = $SH; $script:btns = @(@{ id = 'go'; r = @(0, 0, $SW, $SH) }); $script:briefBmp = Build-ArenaBrief $script:pick.mode $script:pick.map; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'set') { $script:VW = $SW; $script:VH = $SH; $script:btns = Get-SettingsButtons; $script:setBmp = Build-Settings; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SH, ($wa.Width - 40) / $SW)) }
    elseif ($v -eq 'cred') { $script:VW = $LW; $script:VH = $LH; $script:btns = @(@{ id = 'back'; r = @(185, 920, 230, 50) }); if (-not $script:credLines) { $script:credLines = Get-CreditLayout }; if (-not $script:credBmp) { $script:credBmp = Build-CreditsBg }; $script:credY = -40; $script:Z = [Math]::Min(1.0, ($wa.Height - 60) / $LH) }
    elseif ($v -eq 'shop') { $script:VW = $SW; $script:VH = $SHOP_H; $script:btns = Get-ShopButtons; $script:shopBmp = Build-Shop; $script:Z = [Math]::Min(1.0, [Math]::Min(($wa.Height - 60) / $SHOP_H, ($wa.Width - 40) / $SW)) }
    else { $script:VW = $LW; $script:VH = $LH; $script:btns = $buttons; $script:menuBmp = Build-Menu; $script:Z = [Math]::Min(1.0, ($wa.Height - 60) / $LH) }
    $form.ClientSize = New-Object Drawing.Size ([int]($script:VW * $script:Z)), ([int]($script:VH * $script:Z))
    $form.Location = New-Object Drawing.Point ([int]($wa.X + ($wa.Width - $form.Width) / 2)), ([int]($wa.Y + ($wa.Height - $form.Height) / 2))
    $form.Invalidate()
}
$form = New-Object JMForm
$form.Text = 'Jedi Millennium'; $form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object Drawing.Size ([int]($LW * $script:Z)), ([int]($LH * $script:Z)); $form.BackColor = 'Black'
# started hidden (no console): Windows hides the first window too, so show it again
$form.Add_Shown({ [void][JM]::ShowWindow($form.Handle, 5); $form.Activate() })
try { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon((Join-Path $GAME 'jasp.exe')) } catch {}
# what the mouse is over: highlight and tip
function Draw-HoverLayer($g) {
    if ($script:view -eq 'set' -and $script:hover) { $tip = Get-SetTip $script:hover.id; if ($tip) { $yy = 690; foreach ($tl in $tip) { $ergo.Text($g, 268, $yy, $tl, 15 / $ergo.pt, $C::FromArgb(255, 235, 200), 1, $true); $yy += 24 } } }
    if ($script:view -eq 'shop' -and $script:hover -and $script:hover.id -match '^f(\d+)-(\d)$') { Draw-Circle $g ([int]$Matches[1]) ([int]$Matches[2]) $true }   # level circles: the game's own button glow (Ania)
    elseif ($script:hover -and ($script:view -ne 'end' -or $script:endDone)) { $r = $script:hover.r; $g.DrawRectangle((New-Object Drawing.Pen ($C::FromArgb(200, 255, 255, 255)), 2), $r[0] - 2, $r[1] - 2, $r[2] + 4, $r[3] + 4) }
    if ($script:view -eq 'menu' -and $script:hover) { $tip = Get-MenuTip $script:hover.id; if ($tip) { Draw-Tip $g $tip $script:hover.r } }   # main menu: a small box under the button (Ania: tips were missing there)
}
$form.Add_Paint({
        $g = $_.Graphics; $g.ScaleTransform($script:Z, $script:Z); $g.InterpolationMode = 'Bilinear'
        $g.DrawImageUnscaled($(switch ($script:view) { 'shop' { $script:shopBmp } 'set' { $script:setBmp } 'end' { $script:endBmp } 'brief' { $script:briefBmp } 'cred' { $script:credBmp } default { $script:menuBmp } }), 0, 0)
        $kx = $script:VW / $LW; $ky = $script:VH / $LH
        $t = [Environment]::TickCount / 1000.0
        foreach ($p in $parts) {
            $a = 0.55 + 0.45 * [Math]::Sin($t * 2 + $p.p); $col = $(if ($p.gold) { $GOLD } else { $C::FromArgb(140, 190, 255) })
            foreach ($k in 4, 2, 1) { $g.FillEllipse((New-Object Drawing.SolidBrush ($C::FromArgb([int](60 / $k * $a), $col))), [float]($p.x * $kx - $p.r * $k), [float]($p.y * $ky - $p.r * $k), [float]($p.r * $k * 2), [float]($p.r * $k * 2)) }
        }
        if ($script:view -eq 'cred') { Draw-Credits $g }
        if ($script:view -eq 'end' -and -not $script:endDone) {
            if (Draw-EndItems $g) { $gb = [Drawing.Graphics]::FromImage($script:endBmp); $gb.InterpolationMode = 'HighQualityBilinear'; [void](Draw-EndItems $gb $true); $gb.Dispose(); $script:endDone = $true }   # all shown: keep the final picture
        }
        Draw-HoverLayer $g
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

# ---------------------------------------------------------------- credits
# Credits (Ania 2026-12-09): Jedi Millennium first, a gold spacer under Marcin Tomala, then Jedi Academy's own closing credits.
# The game's credits are read from the player's own install (strings/english/credits.str, text RAVEN: the same text the game
# scrolls at its end), never copied into our files. Its marks: (#CARD) and (#DOTENTRY) lines are "job;name;name", the line after
# (#TITLE) is a heading, (#LINE) lines are plain. Line breaks in it are written as the two characters \n.
function CL($t, $px, $c, $f, $gap = 4) { @{ t = $t; px = $px; c = $c; f = $f; gap = $gap } }   # $f = $null: empty space, 'rule': the gold spacer
function Get-CreditLines {
    CL 'JEDI MILLENNIUM' 40 $GOLD $hope 14
    CL 'by Marcin "Durago" Tomala' 20 $WHITE $ergo 40
    CL '' 2 $GOLD 'rule' 40
    CL 'STAR WARS' 30 $GOLD $hope 6
    CL 'JEDI KNIGHT: JEDI ACADEMY' 26 $GOLD $hope 34
    $txt = $null
    try {
        $raw = [Text.Encoding]::GetEncoding(1252).GetString([JM]::Raw('strings/english/credits.str'))
        if ($raw -match 'REFERENCE\s+RAVEN\s*\r?\n(?:[^\r\n]*\r?\n)*?\s*LANG_ENGLISH\s+"([^\r\n]*)"') { $txt = $Matches[1] }
    } catch { Write-Log "credits: $_" }
    if (-not $txt) { CL 'by Raven Software, LucasArts and Activision' 18 $GREY $ergo; return }
    $mode = ''
    foreach ($s in ($txt -replace '&amp;', '&').Split([string[]]@('\n'), [StringSplitOptions]::None)) {
        $s = $s.Trim(); if (-not $s) { continue }
        if ($s -match '^\(#(\w+)\)$') { $mode = $Matches[1].ToUpper(); continue }
        if ($mode -eq 'TITLE') { CL '' 0 $GOLD $null 26; CL $s.ToUpper() 24 $GOLD $hope 18 }
        elseif ($mode -in 'CARD', 'DOTENTRY') {
            $p = @($s.Split(';') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
            CL $p[0] 15 $YEL $ergo 6
            for ($i = 1; $i -lt $p.Count; $i++) { CL $p[$i] 18 $WHITE $ergo $(if ($i -eq $p.Count - 1) { 20 } else { 3 }) }
            if ($p.Count -eq 1) { CL '' 0 $GOLD $null 14 }
        }
        else { CL $s 18 $WHITE $ergo 4 }
    }
    CL '' 0 $GOLD $null 60
}
function Get-CreditLayout {   # each line gets its place from the top of the list; credMax: how far the list can scroll
    $y = 0; $out = foreach ($e in @(Get-CreditLines)) { $e.y = $y; $y += $e.px + $e.gap; $e }
    $script:credMax = [Math]::Max(0, $y - 420); @($out)
}
$CRED_TOP = 30; $CRED_BOTTOM = 900   # the list scrolls between these; BACK sits below
function Build-CreditsBg {
    $b = New-Object Drawing.Bitmap $LW, $LH; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'
    $g.DrawImage($img.bg, -200, 0, 1000, 1000); [JM]::Draw($g, $img.stars, 0, 0, 2000, 1000, 0.55)
    $g.FillRectangle((New-Object Drawing.SolidBrush ($C::FromArgb(170, 0, 0, 10))), 0, 0, $LW, $LH)
    Draw-Frame $g 185 920 230 50 $img.small $BLUE 1 0.85; Draw-Label $g $hope 185 932 230 'BACK' 22 $GREY
    $g.Dispose(); $b
}
function Draw-Credits($g) {
    $g.SetClip((New-Object Drawing.RectangleF 0, $CRED_TOP, $LW, ($CRED_BOTTOM - $CRED_TOP)))
    foreach ($e in $script:credLines) {
        $yy = $CRED_TOP + 20 + $e.y - $script:credY
        if ($yy -lt $CRED_TOP - 60 -or $yy -gt $CRED_BOTTOM) { continue }
        if ($e.f -eq 'rule') { $g.DrawLine((New-Object Drawing.Pen $GOLD, 2), 170, [float]$yy, 430, [float]$yy); continue }
        if (-not $e.f -or -not $e.t) { continue }
        $sc = $e.px / $e.f.pt; $w = $e.f.Width($e.t, $sc); if ($w -gt $LW - 40) { $sc *= ($LW - 40) / $w; $w = $LW - 40 }   # long lines get smaller, not cut
        $e.f.Text($g, ($LW - $w) / 2, [float]$yy, $e.t, $sc, $e.c, 1, $true)
    }
    $g.ResetClip()
}

# ---------------------------------------------------------------- starting the game
function Get-ScreenSize {   # Settings: Resolution (your screen or a modern size); a window as big as the screen becomes 80% of it
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $w = $b.Width; $h = $b.Height; if ($st.res -match '^(\d+)x(\d+)$') { $w = [int]$Matches[1]; $h = [int]$Matches[2] }
    if ($st.windowed -and ($w -ge $b.Width -or $h -ge $b.Height)) { $w = [int]($b.Width * 0.8); $h = [int]($w * $b.Height / $b.Width) }
    @($w, $h)
}
# Keys: Settings > Controls, written by Write-GameConfig. Tested 2026-12-06: the game skips a cutscene only with the Use key (Jump,
# Attack and Forward did not), so Jump is bound as Jump + a tap of Use (skips a cutscene, jumps otherwise). Enter no longer uses things
# (it skipped cutscenes by accident). Esc can't be given a job: the game keeps it for its own menu.
# Round crosshair (Ania 2026-12-09): the game draws its screen pictures for a 4:3 screen and stretches them sideways on a wider
# one, so the crosshair came out oval. A private shader file draws the game's own crosshair pictures narrower by the same
# amount (texture squeezed around its middle), so they look round again. Nothing changes on a 4:3 screen.
function Write-CrosshairShader($s) {
    $p = Join-Path $GAME 'base\shaders\jm_crosshair.shader'; $k = ($s[0] / $s[1]) / (4.0 / 3.0)
    if ($k -lt 1.02) { if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }; return }
    $ci = [Globalization.CultureInfo]::InvariantCulture; $ks = $k.ToString('0.####', $ci); $t0 = (-($k - 1) / 2).ToString('0.####', $ci)
    $txt = foreach ($c in 'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j') { "gfx/2d/crosshair$c`r`n{`r`n	nopicmip`r`n	nomipmaps`r`n	{`r`n		clampmap gfx/2d/crosshair$c`r`n		blendFunc GL_SRC_ALPHA GL_ONE_MINUS_SRC_ALPHA`r`n		rgbGen vertex`r`n		alphaGen vertex`r`n		tcMod transform $ks 0 0 1 $t0 0`r`n	}`r`n}`r`n" }
    New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null; [IO.File]::WriteAllText($p, ($txt -join ''), [Text.Encoding]::ASCII)
}
# Game files (Jedi Academy's own exes/DLLs, ours or the install's) that Windows' Smart App Control or another
# App Control policy blocked since $since: Code Integrity events 3077 (blocked) and 3033 (signing level). Empty if
# none, or if this Windows user may not read that log. (Security review 2026-12-16: SAC blocked uix86.dll on 15 Dec.)
function Get-BlockedGameFiles([datetime]$since) {
    $keys = @($GAME, $JA) | Where-Object { $_ } | ForEach-Object { $_.Substring(2).ToLower() }   # events show \Device\HarddiskVolumeN\..., so drop "C:"
    try {
        @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; Id = 3077, 3033; StartTime = $since.AddSeconds(-2) } -ErrorAction Stop | ForEach-Object {
            $n = (([xml]$_.ToXml()).Event.EventData.Data | Where-Object { $_.Name -eq 'File Name' }).'#text'
            if ($n) { foreach ($k in $keys) { if ($n.ToLower().Contains($k)) { Split-Path -Leaf $n; break } } }
        } | Select-Object -Unique)
    } catch { @() }
}
function Get-BlockedNote { @((Line 'WINDOWS BLOCKED THE GAME' 34 $RED2), (Line "Smart App Control stopped Jedi Academy's own files." 20 $WHITE $ergo), (Line 'See README.txt.' 20 $WHITE $ergo)) }
# Pictures the game itself lacks (Ania 2026-12-16, Korriban: a Force crystal's pickup icon was a black square with a white
# frame). The game's item list (ext_data/items.dat) names gfx/hud/forcegem_icon2 for the Force crystal, a picture no file of the
# game has (the game's own bug; its log says "Couldn't find image for shader gfx/hud/forcegem_icon2"). A private shader of that
# name shows the game's own green crystal icon (from the Korriban siege map) instead. Checked by Tools/test_mission_items.ps1.
$FIX_SHADERS = @"
gfx/hud/forcegem_icon2
{
	nopicmip
	nomipmaps
	{
		clampmap gfx/mp/siegeicons/korriban/green_crystal
		blendFunc GL_SRC_ALPHA GL_ONE_MINUS_SRC_ALPHA
		rgbGen vertex
		alphaGen vertex
	}
}
"@
function Write-FixShaders { $p = Join-Path $GAME 'base\shaders\jm_fixes.shader'; New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null; [IO.File]::WriteAllText($p, ($FIX_SHADERS -replace "`r?`n", "`r`n") + "`r`n", [Text.Encoding]::ASCII) }
function Start-JA($exe, $cfgName, $cfgText, $extra) {
    $open = @(Get-OpenGame); if ($open.Count) { try { [JM]::BringBack($open[0].MainWindowHandle) } catch { }; throw 'JM_GAME_OPEN' }   # a game left open (by an earlier menu) holds the log files
    $s = Get-ScreenSize
    try { Write-GameConfig $(if ($exe -eq 'jasp.exe') { 'sp' } else { 'mp' }) } catch { Write-Log "game settings: $_" }
    try { Write-CrosshairShader $s } catch { Write-Log "crosshair: $_" }
    try { Write-FixShaders } catch { Write-Log "fix shaders: $_" }
    # The original game reads only a short command line (tested 2026-12-06: 948 characters were dropped whole, so the game
    # opened its own main menu; it broke when the folder sat one level deeper). Only the folders go on the command line;
    # every other setting goes first into the start file, which runs before the level loads.
    $sets = @([regex]::Matches([string]$extra, '\+set (\S+) ("[^"]*"|\S+)') | ForEach-Object { "set $($_.Groups[1].Value) $($_.Groups[2].Value)" })
    Set-Content -LiteralPath (Join-Path $GAME "base\$cfgName") -Value ((($sets | ForEach-Object { "$_`r`n" }) -join '') + $cfgText) -Encoding ASCII
    foreach ($f in 'base\qconsole.log', 'base\games.log') { $p = Join-Path $GAME $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p } }
    $home2 = ''; if ($exe -eq 'jamp.exe') { $home2 = '+set fs_homepath "' + $GAME + '" ' }
    $args = "+set fs_cdpath `"$JA`" +set fs_basepath `"$GAME`" $home2$(if ($exe -eq 'jasp.exe') { "+set r_mode -1 +set r_customwidth $($s[0]) +set r_customheight $($s[1]) +set r_fullscreen $(1 - $st.windowed)" } else { '+set r_mode 4 +set r_fullscreen 0' }) +exec $cfgName"
    try { [JM]::SaveGamma() } catch { }
    Write-Log "start $exe $args"
    $env:__COMPAT_LAYER = 'HighDpiAware'
    $t0 = [datetime]::Now
    try { $p = Start-Process -FilePath (Join-Path $GAME $exe) -WorkingDirectory $GAME -ArgumentList $args -PassThru -ErrorAction Stop }
    catch {
        $env:__COMPAT_LAYER = $null; Write-Log "start error: $_"
        $code = 0; $e = $_.Exception; while ($e) { if ($e -is [ComponentModel.Win32Exception]) { $code = $e.NativeErrorCode }; $e = $e.InnerException }
        # 1260 blocked by policy, 4551 App Control, 4580-4583 Smart App Control (malicious, unwanted, dangerous file type, offline)
        $blk = @(Get-BlockedGameFiles $t0); if ($blk.Count) { Write-Log ("Windows blocked: " + ($blk -join ', ')) }
        if ($code -in 1260, 4551, 4580, 4581, 4582, 4583 -or $blk.Count) { throw 'JM_BLOCKED' }
        throw
    }
    $env:__COMPAT_LAYER = $null
    $p
}
# ---------------------------------------------------------------- mission levels
# The menu writes a private copy of the mission's level file (Game\base\maps\<level>.bsp, read before the
# game's own files) with a new list of who is where. Everything a mission needs (names, scripts, keys,
# bosses, allies) stays as it was; only the enemy types change, and every enemy reports its death.
# Cutscene swap (Enemies: Republic): the good guys of a mission are shown as Sith side people (Marcin's picks).
$SWAP_PICK = @{ kyle = 'kyle'; luke = 'luke'; rosh_penin = 'rosh_penin'; rosh_penin_noforce = 'rosh_penin'; jedi = 'desann'; jedi2 = 'desann'; prisoner = 'imperial'; protocol = $null; chewie = 'trandoshan' }   # Ania 2026-12-07: the Sith side's people (cultists) all look like Desann; the protocol droid becomes the game's own Imperial one (protocol_imp)
$SWAP_NAME = @{ kyle = 'jmky'; luke = 'jmlu'; rosh_penin = 'jm_rosh_pn'; rosh_penin_noforce = 'jm_rosh_nf'; jedi = 'jmje'; jedi2 = 'jmje2'; prisoner = 'jm_priso'; protocol = 'protocol_imp'; chewie = 'jm_chewie' }   # Chewbacca: a Trandoshan, who growls too (Ania 2026-12-07)
# Random enemies (DECISIONS 2026-12-05): every swappable enemy becomes a soldier of the chosen side, then
# 22-32% of them (rounded up) become Force users, never more than 2 in one group (Ania 2026-12-10, was 15-25%). In kor1/kor2 all of them are Force users.
# (human_merc_cnc is left out: his exploding blue shots were too much - Ania 2026-12-07)
# (RebornAcrobat, RebornFencer and RebornForceUser are left out: their looks are missing from the game, they showed grey with white stripes - Ania 2026-12-07)
# Ania 2026-12-14 (enemy looks picker, Tools/make_looks_picker.ps1): the looks of the four groups. New looks without an enemy of
# the right kind in the game are our own characters (MADE_LOOKS): a game enemy's fighting with another look.
$RAND = @{
    Sith     = @{ soldier = @('StormTrooper', 'StormTrooper', 'StormTrooper', 'StormTrooper2', 'StormTrooper2', 'StormTrooper2', 'STOfficer', 'STCommander', 'ImpOfficer', 'ImpCommander', 'SwampTrooper', 'SwampTrooper2')
                  force = @('Reborn', 'RebornChiss', 'RebornRodian', 'RebornTrandoshan', 'RebornWeequay', 'reborn_new2', 'reborn_dual2', 'reborn_staff2', 'cultist_saber', 'cultist_saber_med', 'cultist_saber_strong', 'jms_cultist', 'jms_desann')   # jms_desann: one of the Desann versions below
                  caster = @('cultist_grip', 'cultist_lightning', 'cultist_drain')   # Force users without a lightsaber: 1 in 4 (Ania, fifth list)
                  elite = @('RebornMaster', 'ShadowTrooper') }
    Republic = @{ soldier = @('human_merc', 'human_merc', 'human_merc_bow', 'human_merc_rep', 'human_merc_flc', 'Rodian', 'Rodian2', 'Weequay', 'Trandoshan', 'GranShooter', 'Gran', 'saboteur', 'saboteurpistol', 'saboteursniper', 'jmr_bespin', 'jmr_bespin2', 'jmr_elder', 'jmr_elder2', 'jmr_rebel', 'jmr_rebel2')
                  force = @('jmr_Jedi', 'jmr_Jedi2', 'jmr_JediF', 'jmr_jedi_hf1', 'jmr_jedi_hf2', 'jmr_jedi_hm1', 'jmr_jedi_hm2', 'jmr_jedi_kdm1', 'jmr_jedi_kdm2', 'jmr_jedi_rm1', 'jmr_jedi_rm2', 'jmr_jedi_tf1', 'jmr_jedi_tf2', 'jmr_jedi_zf1', 'jmr_jedi_zf2')
                  elite = @('jmr_JediMaster', 'jmr_JediTrainer') }
}
# our characters with a picked look: from = the game enemy whose fighting they use; model/skin = the look; wp = another gun
$MADE_LOOKS = @{
    jmr_bespin = @{ from = 'human_merc'; model = 'bespin_cop'; wp = 'WP_BLASTER_PISTOL' }; jmr_bespin2 = @{ from = 'human_merc_rep'; model = 'bespin_cop' }
    jmr_elder = @{ from = 'human_merc'; model = 'prisoner'; skin = 'elder2' }; jmr_elder2 = @{ from = 'human_merc_bow'; model = 'prisoner'; skin = 'elder2' }
    jmr_rebel = @{ from = 'human_merc'; model = 'rebel' }; jmr_rebel2 = @{ from = 'human_merc_flc'; model = 'rebel' }
    jms_cultist = @{ from = 'cultist_saber'; model = 'cultist' }   # the plain cultist look with a lightsaber (the game's plain cultists fire blasters)
}
# Ania 2026-12-15: Desann in the Sith Force users, one version per lightsaber style, all with red lightsabers. The game's own
# Desann (his look, voice, Force powers and his boss fighting) with 200 health like the Reborn masters (his own 500 is for the
# final boss fight) and the top aggression our other lightsaber users get. Styles: 1 fast, 2 medium, 3 strong, 4 Desann's,
# 5 Tavion's with his own lightsaber; 6 two of his lightsabers; 7 a staff (the Reborn staff hilt; his own hilt is single).
$DESANN_STYLES = 1..7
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
        $fp = [regex]::IsMatch($b, '(?im)^\s*FP_(PUSH|PULL|GRIP|LIGHTNING|DRAIN|RAGE|HEAL|SPEED|PROTECT|ABSORB|TELEPATHY|SEE)\s+[1-9]')   # a Force power other than jump and the lightsaber skills
        $wp = @([regex]::Matches($b, '(?im)^\s*weapon\s+(\S+)') | ForEach-Object { $_.Groups[1].Value.ToUpper() })   # some have more than one (Boba Fett)
        $script:npc[$m.Groups[1].Value.ToLower()] = @{ cls = (& $g 'class'); team = (& $g 'playerTeam'); wp = $wp; model = "$(& $g 'playerModel')".ToLower(); fp = $fp }
    }
}
# Ania 2026-12-11: an enemy is a Force user by how it fights, not by its look. Lightsaber (or Tavion's scepter) = Force user;
# no weapon but Force powers (the casters, the Kothos twins) = Force user; any gun = soldier. Droids by their kind.
function Get-NpcRole($type) {
    $n = $script:npc[([string]$type).ToLower()]; if (-not $n) { return $null }
    if ($n.cls -in $DROID_CLASSES) { return 'droid' }
    if (@($n.wp | Where-Object { $_ -in 'WP_SABER', 'WP_SCEPTER' }).Count) { return 'force' }
    $guns = @($n.wp | Where-Object { $_ -notin 'WP_NONE', 'WP_MELEE' })
    if (-not $guns.Count -and ($n.fp -or ($n.cls -in $FORCE_CLASSES))) { return 'force' }
    'soldier'
}
# our extra characters: the cutscene look-alikes and the Jedi that fight you (Enemies: Republic)
function Write-OurNpcs($rep) {
    $nd = Join-Path $GAME 'base\ext_data\npcs'; New-Item -ItemType Directory -Force -Path $nd | Out-Null
    $p = Join-Path $nd 'jm_swap.npc'; $ver = '// Jedi Millennium characters v14'   # written fresh every time: the game's own files depend on Enemies and Realistic lightsabers
    Get-NpcTable; $out = "$ver`r`n"
    $block = { param($name) $m = [regex]::Match($script:npcText, "(?ims)^\s*$name\s*\{([^{}]*)\}"); if ($m.Success) { $m.Groups[1].Value } }
    foreach ($k in $SWAP_NAME.Keys) { if (-not $SWAP_PICK[$k]) { continue }; $b = & $block $k; if (-not $b) { continue }; $b = $b -replace '(?im)^\s*customSkin\s+\S+\s*$', '' -replace '(?im)^(\s*playerModel\s+)\S+', "`${1}$($SWAP_PICK[$k])" -replace '(?im)^\s*saber2?Color\d?\s+\S+\s*$', ''; if ($k -eq 'luke') { $b += "`r`n`tcustomSkin`tjmdark`r`n" }; if ($k -in 'kyle', 'rosh_penin', 'rosh_penin_noforce') { $b += "`r`n`tcustomSkin`tred`r`n" }; if ($k -eq 'kyle') { $b += "`r`n`tsaberColor`tred`r`n`tsaberColor2`tred`r`n" }   # Ania 2026-12-09: Kyle's look-alike keeps his own single saber (its lock, parry and disarm bonuses and his three styles), in red
        elseif ($b -match '(?im)^\s*saber\s') { $b += "`r`n`tsaberColor`tred`r`n`tsaberColor2`tred`r`n`tsaber2Color`tred`r`n" }; $out += "$($SWAP_NAME[$k])`r`n{" + $b + "}`r`n`r`n" }
    foreach ($j in $MADE_LOOKS.Keys) {   # picked looks (Ania 2026-12-14): a game enemy's block with another look (and gun)
        $ml = $MADE_LOOKS[$j]; $b = & $block $ml.from; if (-not $b) { continue }
        $b = $b -replace '(?im)^\s*(customSkin|customRGBA)\s+.*$', '' -replace '(?im)^(\s*playerModel\s+)\S+', "`${1}$($ml.model)"
        if ($ml.skin) { $b += "`r`n`tcustomSkin`t$($ml.skin)`r`n" }
        if ($ml.wp) { $b = ($b -replace '(?im)^\s*weapon\s+.*$', '') + "`r`n`tweapon`t$($ml.wp)`r`n" }
        if ($b -match '(?im)^\s*weapon\s+WP_SABER') { $b = ($b -replace '(?im)^\s*aggression\s+.*$', '') + "`r`n`taggression`t5`r`n" }
        $out += "$j`r`n{" + $b + "}`r`n`r`n"
        $script:npc[$j.ToLower()] = $script:npc[$ml.from.ToLower()]   # same fighting, so the same kind (Force user or soldier)
    }
    if (-not $rep) {   # Desann versions (Sith side only; the character files share one fixed space)
        $b0 = & $block 'desann'
        if ($b0) {
            $b0 = ($b0 -replace '(?im)^\s*(saber|saber2|saberStyle|saber2?Color\d?|health|aggression|dismemberProb\w*)\s+.*$', '') + "`r`n`thealth`t200`r`n`taggression`t5"   # Claude: his "can't lose a limb" is taken out, as for any enemy
            foreach ($s in $DESANN_STYLES) {
                $sb = $b0 + $(switch ($s) { 6 { "`r`n`tsaber`tdesann`r`n`tsaber2`tdesann" } 7 { "`r`n`tsaber`tdual_1" } default { "`r`n`tsaber`tdesann" } })
                $out += "jms_desann_$s`r`n{" + $sb + "`r`n`tsaberStyle`t$s`r`n`tsaberColor`tred`r`n`tsaberColor2`tred`r`n`tsaber2Color`tred`r`n}`r`n`r`n"
                $script:npc["jms_desann_$s"] = $script:npc['desann']   # same fighting, so the same kind (Force user)
            }
        }
    }
    foreach ($j in $RAND.Republic.force + $RAND.Republic.elite) {
        if ($MADE_LOOKS.ContainsKey($j)) { continue }
        $b = & $block ($j.Substring(4)); if (-not $b) { continue }
        $b = $b -replace '(?im)^(\s*playerTeam\s+)\S+', '${1}TEAM_ENEMY' -replace '(?im)^(\s*enemyTeam\s+)\S+', '${1}TEAM_PLAYER'
        if ($b -notmatch '(?im)^\s*playerTeam') { $b += "`r`n`tplayerTeam`tTEAM_ENEMY`r`n`tenemyTeam`tTEAM_PLAYER`r`n" }
        $b = ($b -replace '(?im)^\s*aggression\s+.*$', '') + "`r`n`taggression`t5`r`n"   # Ania 2026-12-08: saber users on both sides often stood and stared; top aggression makes them attack
        $out += "$j`r`n{" + $b + "}`r`n`r`n"
    }
    if ($rep) {   # the Korriban speaker (Build-MissionLevel): the game's Jedi2 with a random high-ranking cultist's look and a red lightsaber
        $b = & $block 'jedi2'
        if ($b) { $sk = @('brown', 'blue', 'red', $null)[(Get-Random -Maximum 4)]; $b = $b -replace '(?im)^\s*(customSkin|saber2?Color\d?)\s+.*$', '' -replace '(?im)^(\s*playerModel\s+)\S+', '${1}cultist'
            $out += "jm_kor1_speaker`r`n{" + $b + $(if ($sk) { "`r`n`tcustomSkin`t$sk" }) + "`r`n`tsaberColor`tred`r`n}`r`n`r`n" }
    }
    foreach ($k in 'jedi', 'jedimaster') {   # two kinds only (students; trainers and masters), to keep the file small
        $b0 = & $block $k; if (-not $b0) { continue }
        $b0 = ($b0 -replace '(?im)^\s*(customSkin|customRGBA|saber2?Color\d?|sex|snd|sndcombat|sndjedi|aggression)\s+.*$', '') + "`r`n`taggression`t5" -replace '(?im)^(\s*playerModel\s+)\S+', '${1}jedi_tf'
        $kinds = @('single', 'single', 'single', 'dual', 'dual', 'staff', 'staff', 'staff') | Get-Random -Count 8   # Ania: the usual random lightsaber type (one, two or staff), one per version
        $hs = @($SITH_HEADS_ONE | Get-Random -Count 4) + @($SITH_HEADS_ONE | Get-Random); $hi = 0
        for ($h = 1; $h -le 8; $h++) {
            $head = if ($kinds[$h - 1] -eq 'staff') { 'head_b4' } else { $hs[$hi]; $hi++ }
            $sb = $b0 -replace '(?im)^\s*(saber|saber2|saberStyle)\s+.*$', ''
            $sb += $(switch ($kinds[$h - 1]) { 'single' { "`r`n`tsaber`tsingle_$(Get-Random -Minimum 1 -Maximum 10)`r`n`tsaberStyle`t1`r`n`tsaberStyle`t2`r`n`tsaberStyle`t3" } 'dual' { "`r`n`tsaber`tsingle_$(Get-Random -Minimum 1 -Maximum 10)`r`n`tsaber2`tsingle_$(Get-Random -Minimum 1 -Maximum 10)`r`n`tsaberStyle`t6" } default { "`r`n`tsaber`tdual_$(Get-Random -Minimum 1 -Maximum 6)`r`n`tsaberStyle`t7" } })
            $out += "jmsj_${k}_$h`r`n{" + $sb + "`r`n`tcustomSkin`t$head|torso_f1|lower_c1`r`n`tcustomRGBA`t255 255 255 255`r`n`tsaberColor`tred`r`n`tsaberColor2`tred`r`n`tsaber2Color`tred`r`n`tsex`tfemale`r`n`tsnd`tfemale_jedi2`r`n`tsndcombat`tfemale_jedi2`r`n`tsndjedi`tfemale_jedi2`r`n}`r`n`r`n" }
    }
    # The game reads all character files into one fixed space ("make the .npc files smaller", Ania 2026-12-08 on Korriban). So our
    # file is written without comments or extra spaces, and the game's own files get compact private copies under the same names
    # (same characters, only comments and spacing taken out; a loose file in the private copy wins over the game's archive).
    $l1 = [Text.Encoding]::GetEncoding(28591)
    # Luke's dark look (Ania 2026-12-09): his own model with the red outfit the game ships for him (model_red.skin) and his
    # normal face (model_default.skin), as a private skin file made from those two; his lightsaber is red like the other look-alikes.
    $sd = Join-Path $GAME 'base\models\players\luke'; New-Item -ItemType Directory -Force -Path $sd | Out-Null
    $head = @($l1.GetString([JM]::Raw('models/players/luke/model_default.skin')) -split '\r?\n' | Where-Object { $_ -match '^head' })
    $body = @($l1.GetString([JM]::Raw('models/players/luke/model_red.skin')) -split '\r?\n' | Where-Object { $_ -match '\S' -and $_ -notmatch '^head' })
    [IO.File]::WriteAllText((Join-Path $sd 'model_jmdark.skin'), (($body + $head) -join "`r`n") + "`r`n", $l1)
    # Enemies: Republic bosses (Ania 2026-12-08, boss picker) are changed inside these copies, under their own names: the game
    # gives a boss its powers by name (Tavion's scepter beam and its effects, boss toughness, the Kothos twins healing, Kyle's
    # boss fight), so renamed copies lost them (Ania: Tavion's beam fired nothing; the boss Kyle kept his own look).
    # Realistic lightsabers: bosses and big monsters get 1.5x health here too (DECISIONS 2026-12-05).
    foreach ($f in [JM]::Entries('ext_data/npcs/')) {
        if ($f -notmatch '\.npc$') { continue }
        $txt = [regex]::Replace((Compress-NpcText ($l1.GetString([JM]::Raw($f)))), '(?m)^(\w+)\n\{\n([^{}]*)\}', { param($m)
            $name = $m.Groups[1].Value; $b = $m.Groups[2].Value; $key = $name.ToLower()
            if ($st.realsaber -and $BIG_ONES -contains $name) { $b = [regex]::Replace($b, '(?im)^health (\d+)', { param($h) 'health ' + [string]([int]([int]$h.Groups[1].Value * 1.5)) }) }
            if ($rep -and $REP_BOSS.ContainsKey($key)) { $r = $REP_BOSS[$key]
                if ($r.model) { $b = $b -replace '(?im)^(customSkin|customRGBA) .*\n', '' -replace '(?im)^playerModel \S+', "playerModel $($r.model)"; if ($r.skin) { $b += "customSkin $($r.skin)`n" }; if ($r.rgba) { $b += "customRGBA $($r.rgba)`n" } }
                if ($r.staff) { $b = $b -replace '(?im)^(saber2?|saberStyle) .*\n', ''; $b += "saber dual_1`nsaberStyle 7`n" }
                if ($r.saber) { $b = $b -replace '(?im)^saber2?Color\d? .*\n', ''; $b += "saberColor $($r.saber)`nsaberColor2 $($r.saber)`nsaber2Color $($r.saber)`n" } }
            if ($UNUSED_NPCS -contains $key) { return '' }
            "$name`n{`n$(Remove-NpcDefaults $name $b)}" })
        [IO.File]::WriteAllText((Join-Path $nd ($f -split '/')[-1]), $txt, $l1)
    }
    $txt = [regex]::Replace((Compress-NpcText $out), '(?m)^(\w+)\n\{\n([^{}]*)\}', { param($m) "$($m.Groups[1].Value)`n{`n$(Remove-NpcDefaults $m.Groups[1].Value $m.Groups[2].Value)}" })
    [IO.File]::WriteAllText($p, "$ver`n" + $txt, $l1)
    $all = (Get-ChildItem -LiteralPath $nd -Filter *.npc | Measure-Object Length -Sum).Sum
    Write-Log ("character files: ours {0} bytes, all {1} bytes (the game stops at {2})" -f (Get-Item -LiteralPath $p).Length, $all, $NPC_SPACE)
    if ($all -gt $NPC_SPACE - 4096) { Write-Log "WARNING: character files are close to the game's limit; the mission may stop with 'make the .npc files smaller'" }
}
function Compress-NpcText([string]$s) { (([regex]::Replace($s, '(?s)/\*.*?\*/', '') -split "`n" | ForEach-Object { ($_ -replace '//.*$', '').Trim() -replace '\s+', ' ' } | Where-Object { $_ }) -join "`n") + "`n" }
# The game reads ALL character files (ours and its own) into one space of about 128 KB (measured from where it stopped; "NPC_LoadParms: ran out of space before
# reading wampa.npc", Ania 2026-12-16 on Corellia, Sith side: 134 KB). Lines that set a value to what the game already uses
# before it reads a character change nothing (OpenJK code/game/NPC_stats.cpp NPC_ParseParms: aggression/aim/evasion/
# intelligence/move/reactions 3, earshot 1024, yawSpeed 90, walkSpeed 90, runSpeed 300, dismemberProb* 100, customRGBA
# 255 255 255 255, sex male; a new character starts with no Force powers, NPC_spawn.cpp zeroed gi.Malloc, so "FP_x 0" changes
# nothing). They are left out, only when the setting appears once in that character. The player's and the mouse droid's
# entries are read onto the player, so they are kept whole.
$NPC_SPACE = 131072
$UNUSED_NPCS = @('cultist_saber_all_throw2', 'cultist_saber_all2', 'cultist_saber_throw2', 'rockettrooper_ver1', 'swoop_silver', 'swoop_red', 'swoop_black', 'swoop_gold', 'swoop_purple', 'swoop_green', 'swoop_blue')   # named nowhere: no level, script, game program, menu or our files (Claude 2026-12-16, Tools/test_npc_files.ps1)
function Remove-NpcDefaults([string]$name, [string]$b) {
    if ($name -in 'player', 'mouse') { return $b }
    $lines = @($b -split "`n" | Where-Object { $_ }); $cnt = @{}
    foreach ($l in $lines) { $k = ($l -split ' ')[0].ToLower(); $cnt[$k] = 1 + [int]$cnt[$k] }
    $keep = foreach ($l in $lines) {
        $k = ($l -split ' ')[0].ToLower()
        if ($cnt[$k] -eq 1 -and $l -match '(?i)^((aggression|aim|evasion|intelligence|move|reactions) 3|earshot 1024|(yawSpeed|walkSpeed) 90|runSpeed 300|dismemberProb(Head|Arms|Hands|Waist|Legs) 100|customRGBA 255 255 255 255|sex male|FP_\w+ 0)$') { continue }
        $l
    }
    if ($keep) { ($keep -join "`n") + "`n" } else { '' }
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
# Quiet cutscene skip (Ania 2026-12-07): the game's own skip (Space) freezes the picture, shows "Skipping..." and stops the
# voices, but only when the game's "developer" switch is off. We keep it on in single player, because the enemy death and
# mission-failed notes only reach the log file with it. So private copies of every script that switches the camera on and off
# turn it off when the camera goes on and back on when it goes off.
# Scripts can't type game commands; the way out is the video command ("inGameCinematic jm_none;..."): there is no video jm_none,
# so the game only notes that in its log and runs the rest. (Third list: the menu command used first froze Nar Kreeta when its
# skip ended the cutscene before the command ran: outside a cutscene that command opens a menu and pauses the game.)
# Videos (Ania, fourth list): none are played. The private script copies leave out every video command (Edit-QuietSkip).
function Edit-QuietSkip([byte[]]$b) {    $blk = { param($id, $strs) $o = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter($o); $w.Write([int]$id); $w.Write([int]$strs.Count); $w.Write([byte]0); foreach ($s in $strs) { $sb = [Text.Encoding]::ASCII.GetBytes($s + [char]0); $w.Write([int]4); $w.Write([int]$sb.Length); $w.Write($sb) }; $w.Flush(); , $o.ToArray() }
    $off = & $blk 26 @('SET_VIDEO_PLAY', 'jm_none;set developer 0')
    $on = & $blk 26 @('SET_VIDEO_PLAY', 'jm_none;set developer 1')
    $bl = @(); $p = 8
    while ($p -lt $b.Length) {
        $start = $p; $id = [BitConverter]::ToInt32($b, $p); $n = [BitConverter]::ToInt32($b, $p + 4); $p += 9; $f0 = $null; $s0 = $null; $s1 = $null
        for ($i = 0; $i -lt $n; $i++) {
            $ty = [BitConverter]::ToInt32($b, $p); $sz = [BitConverter]::ToInt32($b, $p + 4); $p += 8
            if ($ty -eq 6 -and $i -eq 0) { $f0 = [BitConverter]::ToSingle($b, $p) }
            if ($ty -eq 4 -and $i -lt 2) { $sv = [Text.Encoding]::ASCII.GetString($b, $p, $sz).TrimEnd([char]0); if ($i -eq 0) { $s0 = $sv } else { $s1 = $sv } }
            $p += $sz
        }
        $bl += , @($id, $f0, $s0, $s1, $start, ($p - $start))
    }
    # Ania (fourth list): no pre-rendered videos at all, so every video the scripts start is left out.
    $ms = New-Object IO.MemoryStream; $ms.Write($b, 0, 8); $hit = $false
    foreach ($k in $bl) {
        if ($k[0] -eq 26 -and $k[2] -eq 'SET_VIDEO_PLAY') { $hit = $true; continue }   # a video: left out
        if ($k[0] -eq 35 -and $k[1] -eq 63) { $ms.Write($on, 0, $on.Length); $hit = $true }   # camera off
        $ms.Write($b, $k[4], $k[5])
        if ($k[0] -eq 35 -and $k[1] -eq 62) { $ms.Write($off, 0, $off.Length); $hit = $true }   # camera on
    }
    if ($hit) { , $ms.ToArray() } else { $null }
}
function Set-QuietSkip {
    $cd = Join-Path $DATA 'Cache\quietskip'; $list = Join-Path $cd 'list_v7.txt'
    if (-not (Test-Path -LiteralPath $list)) {
        if (Test-Path -LiteralPath $cd) { Remove-Item -LiteralPath $cd -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $cd | Out-Null; $names = @()
        foreach ($e in [JM]::Entries('scripts/')) {
            if ($e -notmatch '\.ibi$') { continue }; $nb = Edit-QuietSkip ([JM]::Raw($e)); if (-not $nb) { continue }
            $dst = Join-Path $cd $e.Replace('/', '\'); New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllBytes($dst, $nb); $names += $e
        }
        Set-Content -LiteralPath $list -Value $names -Encoding ASCII; Write-Log "quiet skip: $($names.Count) cutscene scripts prepared"
    }
    $names = @(Get-Content -LiteralPath $list)
    foreach ($e in $names) { $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\')); New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; Copy-Item -LiteralPath (Join-Path $cd $e.Replace('/', '\')) -Destination $dst -Force }
    $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    [IO.File]::WriteAllText((Join-Path $ud 'jm_dev.menu'), "{`r`nmenuDef`r`n{`r`nname `"jm_dev`"`r`nfullScreen 0`r`nrect 0 0 640 480`r`nvisible 1`r`nonOpen { uiScript closeingame }`r`n}`r`n}`r`n", [Text.Encoding]::ASCII)
    $names
}
# Enemies: Republic follows the dark side ending (Ania 2026-12-07). The Korriban levels choose light or dark by the
# light-side objective (failed = dark, as the game's own taspir2/setdark script sets it). Private copies of the scripts that
# check it first set it failed, the way setdark does; with Enemies: Sith the copies are taken away again.
# Run after Set-SkipCutscenes: a script that is also a skip copy gets the line on top of that copy.
$DARK_SCRIPTS = @('scripts/kor1/intro.ibi', 'scripts/kor1/memad.ibi', 'scripts/kor1/spawn_ambush1.ibi', 'scripts/kor1/spawn_npc13.ibi', 'scripts/kor1/spawn_npc14.ibi', 'scripts/kor1/spawn_npc6.ibi',
    'scripts/kor2/encounter1.ibi', 'scripts/kor2/master.ibi', 'scripts/kor2/start.ibi', 'scripts/kor2/stormtroopers.ibi')
function Set-DarkPath($on, $skipList) {
    foreach ($e in $DARK_SCRIPTS) {
        $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        if (-not $on) { if ((Test-Path -LiteralPath $dst) -and $skipList -notcontains $e) { Remove-Item -LiteralPath $dst -Force }; continue }
        $b = $(if ($skipList -contains $e -and (Test-Path -LiteralPath $dst)) { [IO.File]::ReadAllBytes($dst) } else { [JM]::Raw($e) })
        $ms = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter($ms); $w.Write($b, 0, 8)
        $w.Write([int]26); $w.Write([int]2); $w.Write([byte]0)   # set SET_OBJECTIVE_FAILED "LIGHTSIDE_OBJ"
        foreach ($s in 'SET_OBJECTIVE_FAILED', 'LIGHTSIDE_OBJ') { $sb = [Text.Encoding]::ASCII.GetBytes($s + [char]0); $w.Write([int]4); $w.Write([int]$sb.Length); $w.Write($sb) }
        $w.Write($b, 8, $b.Length - 8); $w.Flush()
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllBytes($dst, $ms.ToArray())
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
    # bosses and big monsters get 1.5x health: done in Write-OurNpcs, which writes all character file copies
}
$BIG_ONES = @('Tavion', 'Tavion_new', 'Tavion_scepter', 'Tavion_sith_sword', 'alora', 'alora_dual', 'DKothos', 'VKothos', 'rosh_dark', 'Ragnos', 'boba_fett', 'Desann', 'Galak_Mech', 'Kyle_boss', 'rancor', 'mutant_rancor', 'wampa', 'atst', 'mark1', 'mark2')
# Who an ally entity is (the class names its type unless NPC_type does); $null if we leave it alone
function Get-AllyType($e) {
    $ty = $e['NPC_type']; $sf = [int]$e['spawnflags']
    switch ($e['classname']) {
        'NPC_Kyle' { if (-not ($sf -band 1)) { return 'kyle' }; return $null }
        'NPC_Luke' { return 'luke' }
        'NPC_Rosh_Penin' { if ($sf -band 1) { return $null }; if ($sf -band 2) { return 'rosh_penin_noforce' }; return 'rosh_penin' }
        'NPC_Jedi' { if ($ty) { return $ty }; if ($sf -band 1) { return 'jeditrainer' }; if ($sf -band 2) { return 'jedimaster' }; return @('jedi', 'jedi2') | Get-Random }   # 1 trainer, 2 master, 4 random Jedi (game code)
        'NPC_Droid_Protocol' { return 'protocol' }
        'NPC_Chewbacca' { return 'chewie' }
        'NPC_Prisoner' { if ($ty) { return $ty }; if ($sf -band 1) { return $null }; return 'prisoner' }
    }
    $ty
}
$REP_BOSS = @{
    tavion_new = @{ saber = 'purple' }; tavion_scepter = @{ saber = 'purple' }; tavion_sith_sword = @{ saber = 'purple' }
    alora = @{ model = 'jedi_tf'; skin = 'head_b3|torso_b1|lower_a1'; rgba = '255 40 40 255'; saber = 'yellow' }; alora_dual = @{ model = 'jedi_tf'; skin = 'head_b3|torso_b1|lower_a1'; rgba = '255 40 40 255'; saber = 'yellow' }
    kyle_boss = @{ model = $SWAP_PICK.kyle; skin = 'red'; saber = 'red' }   # the boss Kyle (Korriban, dark side ending) gets his look-alike's look; his own saber, in red (Ania 2026-12-09)
    vkothos = @{ model = 'jedi_kdm'; skin = 'head_b1|torso_e1|lower_d1'; rgba = '255 255 255 255' }; dkothos = @{ model = 'jedi_kdm'; skin = 'head_b1|torso_e1|lower_d1'; rgba = '255 255 255 255' }
}
# Enemies: Republic (Ania 2026-12-08): the Jedi on your side (Korriban, the Academy) become Sith: a white Twi'lek with a random
# head, the last torso, the third legs and red lightsabers. Each Jedi kind keeps its own fighting; 8 versions, one per head.
$SITH_JEDI = @('jedi', 'jedi2', 'jeditrainer', 'jedimaster')
$SITH_HEADS = @('head_a1', 'head_a2', 'head_a3', 'head_a4', 'head_b1', 'head_b2', 'head_b3', 'head_b4')
# Ania 2026-12-09: all white; heads 2, 3, 4, 7 and 8 only; the staff users always head 8 (b4), the others 2, 3, 4 or 7
$SITH_HEADS_ONE = @('head_a2', 'head_a3', 'head_a4', 'head_b3')
# Show allies as their look-alikes (only the ones named in $keys)
function Set-LookAlikes($ents, $keys) {
    foreach ($e in $ents) {
        $c = $e['classname']; if (-not $c -or -not $c.StartsWith('NPC_')) { continue }
        $ty = Get-AllyType $e; if (-not $ty) { continue }; $k = $ty.ToLower()
        if ($SITH_JEDI -contains $k) { $e['NPC_type'] = "jmsj_$(if ($k -in 'jeditrainer', 'jedimaster') { 'jedimaster' } else { 'jedi' })_" + (Get-Random -Minimum 1 -Maximum 9); if ($c -ne 'NPC_spawner') { $e['classname'] = 'NPC_spawner'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15) }; continue }
        if ($keys -contains $k -and $SWAP_NAME[$k]) { $e['NPC_type'] = $SWAP_NAME[$k]; if ($c -ne 'NPC_spawner') { $e['classname'] = 'NPC_spawner'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15) } }
    }
}
# what an entity is: $null (not a fighting enemy) or @{ type; cat = force/soldier/droid; swap = can be randomized }
function Get-EnemyKind($e) {
    $c = $e['classname']; if (-not $c -or -not $c.StartsWith('NPC_')) { return $null }
    $type = $e['NPC_type']
    if (($c -eq 'NPC_Kyle' -and ([int]$e['spawnflags'] -band 1)) -or $type -ieq 'kyle_boss') { return @{ type = 'kyle_boss'; cat = 'force'; swap = $false; rk = $false } }   # the boss Kyle (kor2, dark side ending) is on your side in the game's files, but you fight him: his death counts as a Force user (Ania 2026-12-09)
    if (-not $type) {
        if ($c -like 'NPC_Monster_*' -or $c -eq 'NPC_MineMonster') { return @{ type = $c; cat = 'soldier'; swap = $false } }
        if ($c -like 'NPC_Droid_*') { if ($c -in 'NPC_Droid_Gonk', 'NPC_Droid_Mouse', 'NPC_Droid_R2D2', 'NPC_Droid_R5D2', 'NPC_Droid_Protocol') { return $null }; return @{ type = $c; cat = 'droid'; swap = $false } }
        $type = $CLASS_TYPE[$c]; if (-not $type) { return $null }
        if ($c -eq 'NPC_Stormtrooper' -and ([int]$e['spawnflags'] -band 8)) { $type = 'RocketTrooper' }
    }
    if ($type -like 'jmb_*') { $type = $type.Substring(4) }   # our Republic boss versions count as the game's boss
    $n = $script:npc[$type.ToLower()]; if (-not $n -or $n.team -ne 'ENEMY') { return $null }
    $cat = Get-NpcRole $type   # by how it fights (Ania 2026-12-11: gun-firing cultists were counted as Force users)
    $fs = ($n.cls -in $FORCE_CLASSES)   # a Force user's kind of spot (they leap down and hang from ceilings), whatever it carries
    $swap = ($type.ToLower() -notin $KEEP_TYPES) -and ($n.cls -in 'STORMTROOPER', 'SWAMPTROOPER', 'IMPERIAL', 'IMPWORKER', 'RODIAN', 'WEEQUAY', 'TRANDOSHAN', 'GRAN', 'SABOTEUR', 'REBORN', 'SHADOWTROOPER')   # heavy troopers stay where the level is built for them -and -not ([int]$e['spawnflags'] -band 32)   # 32 = cutscene-only character
    # Key carriers (the level's "message" key, e.g. the officers with a security key in t1_fatal, t2_dpred, t3_byss, taspir1) stay as
    # the game made them (2026-12-16 check): the key hangs on the officer's arm, a key surface only his own look has, and the game picks
    # his death so the key stays in view. Another look would hide where the key is.
    # Ania 2026-12-16: with Enemies: Republic they become the Elder instead (Build-MissionLevel). The key still works: the game gives it
    # when you touch the body (OpenJK NPC_reactions.cpp NPC_Touch, no class or look check); only the arm sleeve (Imperials only) is gone.
    if ($e['message']) { $swap = $false }
    $rk = $type.ToLower() -like 'rockettrooper*'   # Ania 2026-12-08: the flying troopers become Force users too (unless over a deadly fall)
    @{ type = $type; cat = $cat; swap = ($swap -or $rk); rk = $rk; fs = $fs; key = [bool]$e['message'] -and ($type.ToLower() -notin $KEEP_TYPES -or $type -ieq 'human_merc_key') }
}
function Read-Ents($txt) {
    $l = New-Object Collections.ArrayList
    foreach ($m in [regex]::Matches($txt, '\{([^{}]*)\}')) { $e = New-Object Collections.Specialized.OrderedDictionary ([StringComparer]::OrdinalIgnoreCase); foreach ($p in [regex]::Matches($m.Groups[1].Value, '"([^"]*)"\s+"([^"]*)"')) { $e[$p.Groups[1].Value] = $p.Groups[2].Value }; [void]$l.Add($e) }
    , $l
}
function Write-Ents($l) { $sb = New-Object Text.StringBuilder; foreach ($e in $l) { [void]$sb.Append("{`n"); foreach ($k in $e.Keys) { [void]$sb.Append("`"$k`" `"$($e[$k])`"`n") }; [void]$sb.Append("}`n") }; [void]$sb.Append([char]0); $sb.ToString() }
# YOU FAILED (DECISIONS): the game ends a failed mission (an ally died, ...) exactly like a player death, so private copies of the
# game's scripts that fail a mission (SET_MISSIONFAILED) first print an invisible line the menu reads ("^7^8^1")
function Set-FailReports {
    $mark = [Text.Encoding]::ASCII.GetBytes("!^7^8^1`0"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $pb = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($pb); $bw.Write([int]29); $bw.Write([int]1); $bw.Write([byte]0); $bw.Write([int]4); $bw.Write([int]$mark.Length); $bw.Write($mark); $bw.Flush(); $print = $pb.ToArray()   # an ICARUS print block
    foreach ($e in [JM]::Entries('scripts/')) {
        if ($e -notmatch '\.ibi$') { continue }; $b = [JM]::Raw($e); if ($l1.GetString($b).IndexOf("SET_MISSIONFAILED`0") -lt 0) { continue }
        $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        if (Test-Path -LiteralPath $dst) { $b = [IO.File]::ReadAllBytes($dst) }   # e.g. a skip-cutscenes copy
        $s = $l1.GetString($b); if ($s.Contains('!^7^8^1')) { continue }   # already done
        $ms = [regex]::Matches($s, "SET_MISSIONFAILED`0"); $out = New-Object Collections.Generic.List[byte]; $last = 0
        foreach ($m in $ms) { $p = $m.Index - 17; if ([BitConverter]::ToInt32($b, $p) -ne 26) { continue }; $out.AddRange([byte[]]$b[$last..($p - 1)]); $out.AddRange($print); $last = $p }   # before each "set" block (id 26)
        if ($last -eq 0) { continue }; $out.AddRange([byte[]]$b[$last..($b.Length - 1)])
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllBytes($dst, $out.ToArray())
    }
}
# Objectives for the end screen (Ania 2026-12-10): private copies of the level's scripts print an invisible line just before the
# game marks an objective done or failed (like Set-FailReports): "^7^5^<3 done / 4 failed>^<number in OBJ_IDS, two digits>".
# Only the scripts of the level being played. Lines printed while a cutscene runs don't reach the log (developer is off then,
# see Set-QuietSkip), so End-Game also fills gaps: an objective before one that was done counts as done.
function Set-ObjectiveReports($map) {
    $l1 = [Text.Encoding]::GetEncoding(28591); $folder = $(if ($OBJ_FOLDER[$map]) { $OBJ_FOLDER[$map] } else { $map }); $n = 0
    foreach ($e in [JM]::Entries("scripts/$folder/")) {
        if ($e -notmatch '\.ibi$') { continue }
        $dst = Join-Path $GAME ('base\' + $e.Replace('/', '\'))
        $b = $(if (Test-Path -LiteralPath $dst) { [IO.File]::ReadAllBytes($dst) } else { [JM]::Raw($e) })   # e.g. a quiet-skip or fail-report copy
        $s = $l1.GetString($b); if ($s.IndexOf("SET_OBJECTIVE_") -lt 0 -or $s.Contains('!^7^5^')) { continue }   # nothing to do, or already done
        $out = New-Object Collections.Generic.List[byte]; $last = 0; $hits = 0
        foreach ($m in [regex]::Matches($s, "SET_OBJECTIVE_(SUCCEEDED|FAILED)`0")) {
            $p = $m.Index - 17; if ($p -lt 8 -or [BitConverter]::ToInt32($b, $p) -ne 26) { continue }   # a "set" block (id 26): id, count, flag, then the command as its first string
            $q = $m.Index + $m.Length; if ($q + 8 -gt $b.Length -or [BitConverter]::ToInt32($b, $q) -ne 4) { continue }
            $sz = [BitConverter]::ToInt32($b, $q + 4); $name = $l1.GetString($b, $q + 8, $sz - 1); $id = [Array]::IndexOf($OBJ_IDS, $name); if ($id -lt 0) { continue }
            $k = $(if ($m.Groups[1].Value -eq 'SUCCEEDED') { 3 } else { 4 })
            $mark = [Text.Encoding]::ASCII.GetBytes("!^7^5^$k^$([Math]::Floor($id / 10))^$($id % 10)`0")
            $pb = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($pb); $bw.Write([int]29); $bw.Write([int]1); $bw.Write([byte]0); $bw.Write([int]4); $bw.Write([int]$mark.Length); $bw.Write($mark); $bw.Flush()   # an ICARUS print block
            $out.AddRange([byte[]]$b[$last..($p - 1)]); $out.AddRange($pb.ToArray()); $last = $p; $hits++
        }
        if (-not $hits) { continue }; $out.AddRange([byte[]]$b[$last..($b.Length - 1)]); $n += $hits
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null; [IO.File]::WriteAllBytes($dst, $out.ToArray())
    }
    Write-Log "objective notes: $n in $folder"
}
# the objective texts, as the TAB screen shows them (from the player's install)
function Get-ObjectiveTexts {
    if (-not $script:objText) {
        $script:objText = @{}
        try { $t = [Text.Encoding]::GetEncoding(28591).GetString([JM]::Raw('strings/english/objectives.str'))
            foreach ($m in [regex]::Matches($t, 'REFERENCE\s+(\w+)\s+LANG_ENGLISH\s+"([^"]*)"')) { $script:objText[$m.Groups[1].Value] = (($m.Groups[2].Value -replace '\\n', ' ') -replace '\s+', ' ').Trim() } }
        catch { Write-Log "objective texts: $_" }
    }
    $script:objText
}
function Remove-LevelCopies { $md = Join-Path $GAME 'base\maps'; foreach ($m in $MISSIONS + @('yavin1', 'yavin1b', 'academy1', 'yavin2')) { $p = Join-Path $md "$m.bsp"; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } } }   # only ever our copies
# Write a private copy of a level whose "end of level" goes to another level (nothing else changes)
function Set-LevelEnd($map, $next, $swap = $false) {
    $md = Join-Path $GAME 'base\maps'; New-Item -ItemType Directory -Force -Path $md | Out-Null
    $bytes = [JM]::Raw("maps/$map.bsp"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $ents = Read-Ents ($l1.GetString($bytes, [BitConverter]::ToInt32($bytes, 8), [BitConverter]::ToInt32($bytes, 12)))
    if ($next) { foreach ($e in $ents) { if ($e['classname'] -eq 'target_level_change') { $e['mapname'] = $next } } }
    if ($swap) { Set-LookAlikes $ents @($SWAP_NAME.Keys) }
    Save-Level $map $bytes $ents
}
# Settings > Draw distance (Ania: "at least 4x"): the level's own cut-off distance for drawing ("distancecull" in its first
# entry; when a level has none the game uses its default, taken here as 6000 units) times 4 or 8, in our private copy.
function Set-DrawDistance($ents) {
    if (-not $st.dist) { return }; $w = $ents[0]; if ($w['classname'] -ne 'worldspawn') { return }
    $k = $(foreach ($key in @($w.Keys)) { if ($key -ieq 'distancecull') { $key } }) | Select-Object -First 1
    $d = 6000.0; if ($k) { $d = [double]$w[$k]; $w.Remove($k) }
    $w['distancecull'] = [string][int]($d * @(1, 4, 8)[$st.dist])
}
# writes our private copy of a level: the game's file with a new list of who and what is where (appended; the header points to it)
function Save-Level($map, $bytes, $ents) {
    Set-DrawDistance $ents
    # no checkpoints (Ania): the game's checkpoint saves and their popups come from target_autosave; there is no loading anyway
    for ($i = $ents.Count - 1; $i -ge 0; $i--) { if ($ents[$i]['classname'] -eq 'target_autosave') { $ents.RemoveAt($i) } }
    $p = Join-Path $GAME "base\maps\$map.bsp"; New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null
    $l1 = [Text.Encoding]::GetEncoding(28591); $nb = $l1.GetBytes((Write-Ents $ents)); $pad = (4 - $bytes.Length % 4) % 4
    $out = New-Object byte[] ($bytes.Length + $pad + $nb.Length); [Array]::Copy($bytes, $out, $bytes.Length); [Array]::Copy($nb, 0, $out, $bytes.Length + $pad, $nb.Length)
    [Array]::Copy([BitConverter]::GetBytes([int]($bytes.Length + $pad)), 0, $out, 8, 4); [Array]::Copy([BitConverter]::GetBytes([int]$nb.Length), 0, $out, 12, 4)
    [IO.File]::WriteAllBytes($p, $out)
}
# arenas: a private copy only for the draw distance (multiplayer reads it from the same place); none with Original
function Write-ArenaLevel($map) {
    Get-ChildItem -LiteralPath (Join-Path $GAME 'base\maps\mp') -Filter *.bsp -ErrorAction SilentlyContinue | Remove-Item -Force
    if (-not $st.dist) { return }
    $bytes = [JM]::Raw("maps/$map.bsp"); $l1 = [Text.Encoding]::GetEncoding(28591)
    Save-Level $map $bytes (Read-Ents ($l1.GetString($bytes, [BitConverter]::ToInt32($bytes, 8), [BitConverter]::ToInt32($bytes, 12))))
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
$SPEAKER_REP = @{ kyle = @('kyle', 'red'); luke = @('luke', 'jmdark'); wedge = @('imperial', 'officer'); prot = @('protocol', 'imp') }
function Write-Briefing($map, $mode, $swap, $after, $map0 = 'map') {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    $q = { param($s) '"' + ($s -replace '"', "'") + '"' }
    $title = $(if ($mode -eq 'tutorial') { 'TUTORIAL - FORCE TRAINING' } elseif ($MISSION_NAMES[$map]) { $MISSION_NAMES[$map].ToUpper() } else { $map.ToUpper() })
    $text = $(if ($mode -eq 'tutorial') { '@BRIEFINGS_YAVIN2' } elseif ($map -eq 't1_inter') { & $q 'Kyle wants to see what you have learned so far. Meet him at the Academy and show him your skills.' } else { '@BRIEFINGS_' + $map.ToUpper() })
    $b = $(if ($BRIEF[$map]) { $BRIEF[$map].Split('|') } else { @('', '', '') })
    $pic = $(if ($b[0]) { "gfx/menus/planets/$($b[0])" } else { $null })
    $shot = $(if ($mode -eq 'tutorial') { 'levelshots/yavin2' } else { "levelshots/$map" })
    $items = @()
    $items += "itemDef { name bg style WINDOW_STYLE_SHADER rect 0 0 640 480 background `"gfx/menus/mission_back`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name grid style WINDOW_STYLE_SHADER rect 17 309 357 153 background `"gfx/menus/mission_bottomleft_grid`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name botlf style WINDOW_STYLE_SHADER rect 0 300 80 180 background `"gfx/menus/mission_bottom_left`" forecolor 1 1 1 1 visible 1 decoration }"
    $items += "itemDef { name stars style WINDOW_STYLE_FILLED rect 20 20 600 256 background `"gfx/menus/star_field_zoom`" backcolor 1 1 1 1 visible 1 decoration }"
    if ($pic) { $items += "itemDef { name planet style WINDOW_STYLE_FILLED rect 192 20 256 256 background `"$pic`" backcolor 1 1 1 1 visible 1 decoration }" }
    else { $items += "itemDef { name shot style WINDOW_STYLE_FILLED rect 176 44 288 216 background `"$shot`" backcolor 1 1 1 1 border 1 bordercolor 0 0 .8 1 visible 1 decoration }" }
    $items += "itemDef { name title type ITEM_TYPE_TEXT rect 20 22 600 20 text $(& $q $title) font 2 forecolor .549 .854 1 1 textscale 1 textalign ITEM_ALIGN_CENTER textalignx 300 textaligny -1 visible 1 decoration }"
   # no box of our own: the text sits on the game's grid panel, as on the mission-choice screen
    $items += "itemDef { name brief type ITEM_TYPE_TEXTSCROLL rect 46 316 312 116 text $text font 4 forecolor 1 1 1 1 textscale .7 textalign ITEM_ALIGN_LEFT textalignx 0 textaligny -1 lineHeight 14 visible 1 autowrapped decoration }"
    $voice = $null
    if ($b[1]) {
        $sp = $SPEAKER[$b[1]]; $mdl = $sp[0]; $skin = $sp[1]
        if ($swap -and $SPEAKER_REP[$b[1]]) { $mdl = $SPEAKER_REP[$b[1]][0]; $skin = $SPEAKER_REP[$b[1]][1] }
        $items += "itemDef { name speaker type ITEM_TYPE_MODEL rect $($sp[2]) model_g2anim `"BOTH_STAND1_TALK2`" model_g2skin `"models/players/$mdl/model_$skin.skin`" asset_model `"models/players/$mdl/model.glm`" model_angle 180 model_g2mins $($sp[3]) model_g2maxs $($sp[4]) model_rotation 0 model_fovx 10 model_fovy 10 isCharacter 1 visible 1 decoration }"
        $voice = "sound/chars/$($b[2]).mp3"
    }
    $items += "itemDef { name scan style WINDOW_STYLE_SHADER rect 0 0 640 640 background `"gfx/menus/scanlines`" forecolor 1 1 1 1 visible 1 decoration }"   # scrolling scanlines, as on the mission-choice screen
    $items += "itemDef { name press type ITEM_TYPE_TEXT rect 395 440 202 20 text `"PRESS ANYWHERE TO CONTINUE`" font 2 forecolor 1 .682 0 1 textscale .7 textalign ITEM_ALIGN_CENTER textalignx 101 textaligny -1 visible 1 decoration }"
    $go = $(if ($map0 -eq 'devmap') { "play `"sound/interface/button1.wav`" exec `"devmap $map;exec $after`"" } else { "play `"sound/interface/button1.wav`" uiScript startmap `"$map;exec $after`"" })
    $items += "itemDef { name go type ITEM_TYPE_BUTTON rect 0 0 640 480 visible 1 action { $go } }"
    $open = $(if ($voice) { "stopVoice playVoice `"$voice`"" } else { 'stopVoice' })
    $menu = "{`r`nmenuDef {`r`nname `"jm_brief`" fullScreen 1 rect 0 0 640 480 visible 1 focusColor 1 1 1 1`r`nonOpen { $open }`r`nonESC { $go }`r`nonAccept { $go }`r`n" + ($items -join "`r`n") + "`r`n}`r`n}`r`n"
    [IO.File]::WriteAllText((Join-Path $ud 'jm_brief.menu'), $menu, $l1)
    Write-SafeMain $menu   # Esc during loading opens the briefing again, not the game's own main menu
    Write-MenuList @('jm_brief', 'jm_dev')
}
# The game's own death / mission failed screen shows Load buttons for a moment before the menu closes the game (Ania): a
# private copy of that screen (from your install) keeps only its title and the reason.
function Write-FailMenu {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path $ud | Out-Null
    $t = $l1.GetString([JM]::Raw('ui/missionfailed.menu'))
    foreach ($n in 'button_glow', 'restartauto', 'loadsave', 'instantload', 'missionselect') { while ($r = Get-MenuItemRange $t $n) { $t = $t.Remove($r[0], $r[1]) } }
    [IO.File]::WriteAllText((Join-Path $ud 'missionfailed.menu'), $t, $l1)
}
# Esc during a mission or an arena (Ania 2026-12-07, as in UT Millenium): the game's pause screen keeps RESUME and gets MAIN MENU, which
# closes the game so our menu comes back. Save, Load, Controls and Setup are taken out (our menu sets those up each start).
# Single player: a private copy of ui/ingame.menu; multiplayer: the top bar of ui/jamp/ingame.menu with just the two buttons.
function Write-PauseMenus {
    $l1 = [Text.Encoding]::GetEncoding(28591); $ud = Join-Path $GAME 'base\ui'; New-Item -ItemType Directory -Force -Path (Join-Path $ud 'jamp') | Out-Null
    $t = $l1.GetString([JM]::Raw('ui/ingame.menu'))
    $t = Remove-MenuItem $t @('savegamebutton_glow', 'savegamebutton', 'loadgamebutton_glow', 'loadgamebutton', 'controlsbutton_glow', 'controlsbutton', 'setupbutton_glow', 'setupbutton')
    $t = Edit-MenuItem $t 'exitgamebutton' '(?m)^(\s*)text(\s+)@MENUS_EXIT\s*$' "`$1text`$2`"MAIN MENU`"`r"
    $t = Edit-MenuItem $t 'exitgamebutton' 'descText\s+@\w+' 'descText "Back to the Jedi Millennium menu"'
    $t = Edit-MenuItem $t 'exitgamebutton' 'open\s+ingamequitMenu' 'uiScript Quit'
    [IO.File]::WriteAllText((Join-Path $ud 'ingame.menu'), $t, $l1)
    $m = $l1.GetString([JM]::Raw('ui/jamp/ingame.menu')); $r = Get-MenuItemRange $m 'background_pic'
    $btn = { param($id, $x, $txt, $act) "itemDef { name ${id}_glow style 3 rect $x 0 110 32 background `"gfx/menus/menu_buttonback`" forecolor 1 1 1 1 visible 0 decoration }`r`n" +
        "itemDef { name $id text `"$txt`" type 1 style 1 rect $x 0 110 32 font 2 textscale .8 textstyle 3 textalign 1 textalignx 55 textaligny 2 forecolor 1 .682 0 1 backcolor 0 0 0 0 visible 1 action { play `"sound/interface/button1.wav`" ; $act } mouseenter { show ${id}_glow } mouseexit { hide ${id}_glow } }`r`n" }
    $m = $m.Substring(0, $r[0] + $r[1]) + "`r`n" + (& $btn 'jm_resume' 200 'RESUME' 'uiScript closeingame') + (& $btn 'jm_quit' 330 'MAIN MENU' 'uiScript Quit') + "}`r`n}`r`n"
    [IO.File]::WriteAllText((Join-Path $ud 'jamp\ingame.menu'), $m, $l1)
}
function Build-Tutorial($swap) { Remove-LevelCopies; Get-NpcTable; Write-OurNpcs $swap; Set-LevelEnd 'yavin2' 'academy2' $swap }   # Enemies: Republic: the same look-alikes as in missions (Ania 2026-12-07)   # the Tutorial is Kyle's Force training (yavin2) only (Ania: it opened the crash-landing level before it)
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
# Mid-air spawn points (Ania, fourth list: a soldier fell to its death from one): some Force users jump down from where they
# appear. The level's solid blocks are read from the level file; if nothing solid lies within 384 units under a spawn point, only a
# Force user may appear there. (Curved floors are not blocks, so a spot over one also counts as mid-air: only a few more Force users.)
function Get-BspSolid($bytes) {
    $L = { param($i) @([BitConverter]::ToInt32($bytes, 8 + $i * 8), [BitConverter]::ToInt32($bytes, 12 + $i * 8)) }
    @{ b = $bytes; sh = & $L 1; pl = & $L 2; nd = & $L 3; lf = & $L 4; lb = & $L 6; br = & $L 8; bs = & $L 9 }
}
function Test-Solid($s, $x, $y, $z) {
    $b = $s.b; $n = 0
    while ($n -ge 0) {
        $q = $s.nd[0] + $n * 36; $pp = $s.pl[0] + [BitConverter]::ToInt32($b, $q) * 16
        $d = [BitConverter]::ToSingle($b, $pp) * $x + [BitConverter]::ToSingle($b, $pp + 4) * $y + [BitConverter]::ToSingle($b, $pp + 8) * $z - [BitConverter]::ToSingle($b, $pp + 12)
        $n = [BitConverter]::ToInt32($b, $q + $(if ($d -ge 0) { 4 } else { 8 }))
    }
    $q = $s.lf[0] + (-1 - $n) * 48; $fb = [BitConverter]::ToInt32($b, $q + 40); $nb = [BitConverter]::ToInt32($b, $q + 44)
    for ($i = 0; $i -lt $nb; $i++) {
        $bi = [BitConverter]::ToInt32($b, $s.lb[0] + ($fb + $i) * 4); $bq = $s.br[0] + $bi * 12
        $con = [BitConverter]::ToInt32($b, $s.sh[0] + [BitConverter]::ToInt32($b, $bq + 8) * 72 + 68); if (-not ($con -band 0x11)) { continue }   # solid or player clip
        $in = $true; $f = [BitConverter]::ToInt32($b, $bq); $c = [BitConverter]::ToInt32($b, $bq + 4)
        for ($j = 0; $j -lt $c -and $in; $j++) { $pp = $s.pl[0] + [BitConverter]::ToInt32($b, $s.bs[0] + ($f + $j) * 12) * 16; if ([BitConverter]::ToSingle($b, $pp) * $x + [BitConverter]::ToSingle($b, $pp + 4) * $y + [BitConverter]::ToSingle($b, $pp + 8) * $z - [BitConverter]::ToSingle($b, $pp + 12) -gt 0) { $in = $false } }
        if ($in) { return $true }
    }
    $false
}
function Test-MidAir($s, $e) {
    $o = @(($e['origin'] -split '\s+') | ForEach-Object { [double]$_ }); if ($o.Count -lt 3) { return $false }
    for ($dz = 8; $dz -le 384; $dz += 16) { if (Test-Solid $s $o[0] $o[1] ($o[2] - $dz)) { return $false } }
    $true
}
# Allies whose death fails the mission (Ania 2026-12-08: "harder to fail because these idiots got killed"): an NPC whose death
# script fails the mission gets 4 times its health. The level's own "health" key wins over the character file (game code,
# NPC_Begin), so the level copy carries it.
function Set-AllyHealth($ents) {
    $l1 = [Text.Encoding]::GetEncoding(28591); $done = @()
    if (-not $script:failScripts) { $script:failScripts = @([JM]::Entries('scripts/') | Where-Object { $_ -match '\.ibi$' -and $l1.GetString([JM]::Raw($_)).IndexOf("SET_MISSIONFAILED`0") -ge 0 } | ForEach-Object { $_.Substring(8, $_.Length - 12).ToLower() }) }
    # what fails the mission: those scripts, the level's script runners that start one, and scripts that name either (3 steps deep)
    $marks = @($script:failScripts) + @($ents | Where-Object { $_['targetname'] -and $_['usescript'] -and $script:failScripts -contains $_['usescript'].Replace('\', '/').ToLower() } | ForEach-Object { $_['targetname'].ToLower() })
    $memo = @{}
    $fails = { param($name, $depth) $n = $name.Replace('\', '/').ToLower(); if ($script:failScripts -contains $n) { return $true }; if ($depth -gt 3 -or $memo.ContainsKey($n)) { return [bool]$memo[$n] }; $memo[$n] = $false
        $sp = "scripts/$n.ibi"; if (-not [JM]::Has($sp)) { return $false }; $txt = $l1.GetString([JM]::Raw($sp)).ToLower()
        foreach ($m in $marks) { if ($txt.Contains("$m`0")) { $memo[$n] = $true; return $true } }
        foreach ($r in [regex]::Matches($txt, '([a-z0-9_]+/[a-z0-9_/]+)\x00')) { if (& $fails $r.Groups[1].Value ($depth + 1)) { $memo[$n] = $true; return $true } }
        $false }
    $alias = @{ NPC_Chewbacca = 'chewie'; NPC_Rosh_Penin = 'rosh_penin'; NPC_Droid_R5D2 = 'r5d2'; NPC_Prisoner = 'prisoner' }
    foreach ($e in $ents) {
        $c = $e['classname']; if (-not $c -or -not $c.StartsWith('NPC_')) { continue }
        $hit = ($e['deathscript'] -and ($c -eq 'NPC_Prisoner' -or (& $fails $e['deathscript'] 0)))   # prisoners with a death script: the rescue mission counts their deaths and fails after too many (t2_rancor)
        if (-not $hit) { foreach ($k in 'NPC_target', 'deathtarget') { if ($e[$k] -and $marks -contains $e[$k].ToLower()) { $hit = $true } } }
        if (-not $hit) { continue }
        $type = $e['NPC_type']; if (-not $type) { $type = $CLASS_TYPE[$c] }; if (-not $type) { $type = $alias[$c] }; if (-not $type) { $type = $c.Substring(4) }
        $hp = [int]$e['health']
        if ($hp -le 0) { $m = [regex]::Match($script:npcText, "(?ims)^\s*$([regex]::Escape($type))\s*\{[^{}]*?^\s*health\s+(\d+)"); if ($m.Success) { $hp = [int]$m.Groups[1].Value } }
        if ($hp -le 0) { $hp = 100 }
        $e['health'] = [string]($hp * 4); $done += "$type $($hp * 4)"
    }
    if ($done) { Write-Log ("allies that fail the mission when they die, health x4: " + ($done -join ', ')) }
}
# Jumping enemies (Ania 2026-12-10, Chandrila: a stormtrooper appeared in the air, fell and died). Some of the game's Force users
# are made to leap down from a ledge by a level script (behaviour BS_JUMP, e.g. t3_rift/jumpgoon2, the second enemy of that mission).
# A soldier put on that spot makes the same leap and falls to his death. Those spots stay Force users, like mid-air spots.
# Found with the game's files: t1_rail 1, t3_rift 2, t3_stamp 3 (kor1/kor2 have only Force users anyway).
function Set-JumpMarks($ents, $map) {   # marks those spots with jm_jump (taken out again before the level is saved)
    $l1 = [Text.Encoding]::GetEncoding(28591)
    if (-not $script:jumpScripts) { $script:jumpScripts = @{}; foreach ($p in [JM]::Entries('scripts/')) { if ($p -notmatch '\.ibi$') { continue }; $t = $l1.GetString([JM]::Raw($p)); if ($t.IndexOf("BS_JUMP`0") -ge 0) { $script:jumpScripts[$p.Substring(8, $p.Length - 12).ToLower()] = $t.ToLower() } } }
    $vals = @{}; foreach ($e in $ents) { foreach ($v in $e.Values) { $vals[([string]$v).Replace('\', '/').ToLower()] = 1 } }
    $used = @($script:jumpScripts.Keys | Where-Object { $_.StartsWith("$map/") -or $vals.ContainsKey($_) })
    foreach ($e in $ents) {
        $nm = ([string]$e['NPC_targetname']).ToLower(); $ss = ([string]$e['spawnscript']).Replace('\', '/').ToLower()
        foreach ($u in $used) { if (($ss -and $ss -eq $u) -or ($nm -and $script:jumpScripts[$u].Contains("$nm`0"))) { $e['jm_jump'] = $u } }
    }
}
# Spots a level script hands a gun (Ania 2026-12-11: a Force user fired a gun). Some scripts give the enemy on a spot a gun
# (SET_WEAPON), e.g. t3_rift/merc_rocket (a rocket launcher), t2_wedge/ambush2 (repeaters for two flying troopers). A Force user
# put there would get that gun, so those spots only ever get soldiers. Marked with jm_gun (taken out before the level is saved).
function Set-GunMarks($ents, $map) {
    $l1 = [Text.Encoding]::GetEncoding(28591)
    if (-not $script:gunScripts) { $script:gunScripts = @{}; foreach ($p in [JM]::Entries('scripts/')) { if ($p -notmatch '\.ibi$') { continue }; $t = $l1.GetString([JM]::Raw($p))
            if (@([regex]::Matches($t, "SET_WEAPON`0.{8}([^`0]+)") | Where-Object { $_.Groups[1].Value -notin 'WP_SABER', 'WP_NONE', 'WP_MELEE', 'drop' }).Count) { $script:gunScripts[$p.Substring(8, $p.Length - 12).ToLower()] = $t.ToLower() } } }
    $vals = @{}; foreach ($e in $ents) { foreach ($v in $e.Values) { $vals[([string]$v).Replace('\', '/').ToLower()] = 1 } }
    $used = @($script:gunScripts.Keys | Where-Object { $_.StartsWith("$map/") -or $vals.ContainsKey($_) })
    foreach ($e in $ents) {
        $nm = ([string]$e['NPC_targetname']).ToLower(); $ss = ([string]$e['spawnscript']).Replace('\', '/').ToLower()
        foreach ($u in $used) { if (($ss -and $ss -eq $u) -or ($nm -and $script:gunScripts[$u].Contains("$nm`0"))) { $e['jm_gun'] = $u } }
    }
}
$HOLD_SCRIPTS = @('common/guard', 'common/cultist_reborn_no_react', 'kor1/no_react', 'kor2/no_react', 't1_rail/no_react', 't1_fatal/defendingguy', 't1_fatal/defendingguy2', 't1_sour/stay_here', 't1_sour/stay_put', 't1_surprise/new_tuskin_ambush_1', 't1_surprise/new_tuskin_ambush_2', 't1_surprise/new_tuskin_ambush_3', 't1_surprise/new_tuskin_ambush_4', 't1_surprise/new_tuskin_ambush_5', 't2_dpredicament/spawnhangartrooper', 't2_dpredicament/crouchinghangartrooper')   # the game's scripts that only hold an enemy in place
function Build-MissionLevel($map, $side, $swapCutscenes) {
    $md = Join-Path $GAME 'base\maps'; New-Item -ItemType Directory -Force -Path $md | Out-Null
    Remove-LevelCopies
    Get-NpcTable; Write-OurNpcs $swapCutscenes
    foreach ($old in 'base\ext_data\npcs\jm_secret.npc', 'base\scripts\jm_secretwin.IBI') { $op = Join-Path $GAME $old; if (Test-Path -LiteralPath $op) { Remove-Item -LiteralPath $op } }   # the secret mission was scrapped (Marcin)
    $bytes = [JM]::Raw("maps/$map.bsp"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $ofs = [BitConverter]::ToInt32($bytes, 8); $len = [BitConverter]::ToInt32($bytes, 12)
    $ents = Read-Ents ($l1.GetString($bytes, $ofs, $len))
    try { Set-AllyHealth $ents } catch { Write-Log "ally health: $_" }
    if ($swapCutscenes) { Set-LookAlikes $ents @($SWAP_NAME.Keys) }
    # Korriban, Valley (Ania 2026-12-13): with Enemies: Republic the Jedi who speaks at the start (npc_jedi1; on this side he stops
    # you and fights you) is a cultist, not a Sith Twi'lek: his voice is a man's. He keeps the Jedi's fighting; his death counts as a Force user.
    if ($swapCutscenes -and $map -eq 'kor1') { foreach ($e in $ents) { if ($e['NPC_targetname'] -ieq 'npc_jedi1') { $e['NPC_type'] = 'jm_kor1_speaker'; if ($e['classname'] -ne 'NPC_spawner') { $e['classname'] = 'NPC_spawner'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 15) }; if (-not $e['deathscript']) { $e['deathscript'] = 'jm_kforce' } } } }
    # who can be randomized, and their groups (spawned together = same name; else close together)
    $cand = @(); $hooked = @{ force = 0; soldier = 0; droid = 0; none = 0 }; $drops = Get-KillZones $bytes $ents; $solid = Get-BspSolid $bytes; Set-JumpMarks $ents $map; Set-GunMarks $ents $map
    foreach ($e in $ents) {
        $k = Get-EnemyKind $e; if (-not $k) { continue }
        $e['jm_cat'] = $k.cat
        if ($k.key -and $side -eq 'Republic') {   # key carriers: the Elder look with a mercenary's gun (Ania 2026-12-16); the key name ("message") and every other key stay
            $e['classname'] = 'NPC_spawner'; $e['NPC_type'] = 'jmr_elder'; $e['spawnflags'] = [string]([int]$e['spawnflags'] -band -bnot 271); $e['jm_cat'] = 'soldier'; continue }   # 271 = type flags 1-8 and SHY 256, as for other swapped enemies
        if ($k.swap) {
            $grp = $e['targetname']; if (-not $grp) { $o = @(($e['origin'] -split '\s+') | ForEach-Object { [double]$_ }); if ($o.Count -ge 3) { $grp = 'at ' + [Math]::Floor($o[0] / 1024) + ' ' + [Math]::Floor($o[1] / 1024) + ' ' + [Math]::Floor($o[2] / 512) } }
            $cliff = Test-NearDrop $e $drops; if ($k.rk -and ($cliff -or $e['jm_gun'])) { $e['jm_cat'] = 'soldier'; continue }   # a flying trooper over a deadly fall (or one a script gives a gun) stays as it is
            $jmp = ($k.fs -and [bool]$e['jm_jump'])
            $ng = [bool]$e['jm_gun']; $cand += @{ e = $e; g = $grp; cliff = $cliff; ng = $ng; rk = $k.rk; air = (-not $ng) -and ($jmp -or ($k.fs -and (Test-MidAir $solid $e))); jmp = $jmp; t = $k.type }   # a jumping spot counts as a mid-air spot   # only the game's own Force users' spots are checked: they are the ones that jump in
        }
    }
    $r = $RAND[$side]; if (-not $r) { $cand = @() }; $allForce = $map -in $ALL_FORCE
    $nF = $(if ($allForce) { $cand.Count } elseif ($st.morefu) { [Math]::Ceiling($cand.Count * 0.5) } else { [Math]::Ceiling($cand.Count * (Get-Random -Minimum 22 -Maximum 33) / 100.0) })   # without More Force users: 22-32% (Ania 2026-12-10: +7, was 15-25%; 2026-12-07: was 10-20%, +5)
    $grpMax = $(if ($st.morefu) { 99 } else { 2 })   # Settings > More Force users (Ania 2026-12-07): half of the swappable enemies, any number in a group (cliff edges still kept free)
    # The order you meet enemies in, estimated by their distance from where you start (a level file has no play order). Ania 2026-12-10:
    # no Force users for half of a mission, and two casters in one room.
    $st0 = @($ents | Where-Object { $_['classname'] -eq 'info_player_start' } | Select-Object -First 1); $p0 = @(0, 0, 0)
    if ($st0.Count -and $st0[0]['origin']) { $p0 = @(($st0[0]['origin'] -split '\s+') | ForEach-Object { [double]$_ }) }
    foreach ($c in $cand) { $o = @(($c.e['origin'] -split '\s+') | ForEach-Object { [double]$_ }); $c.d = $(if ($o.Count -ge 3) { [Math]::Sqrt([Math]::Pow($o[0] - $p0[0], 2) + [Math]::Pow($o[1] - $p0[1], 2) + [Math]::Pow($o[2] - $p0[2], 2)) } else { 1e9 }) }
    $cand = @($cand | Sort-Object { $_.d }); for ($i = 0; $i -lt $cand.Count; $i++) { $cand[$i].n = $i }
    # 1) who becomes a Force user: mid-air spots and flying troopers always, then a random share (at most 2 per group, never by a cliff)
    $inGrp = @{}; $made = @{ force = 0; soldier = 0; extra = 0 }
    $made.air = @($cand | Where-Object { $_.air }).Count; $made.jmp = @($cand | Where-Object { $_.jmp }).Count; $made.rk = @($cand | Where-Object { $_.rk }).Count
    foreach ($c in $cand) { if ($c.air -or $c.rk) { $c.f = $true; $inGrp[[string]$c.g] = [int]$inGrp[[string]$c.g] + 1; $made.force++ } }
    if ($cand.Count) { foreach ($c in @($cand | Where-Object { -not $_.f } | Get-Random -Count $cand.Count)) { $g = [string]$c.g; if ($made.force -lt $nF -and -not $c.ng -and ($allForce -or ([int]$inGrp[$g] -lt $grpMax -and -not $c.cliff))) { $c.f = $true; $inGrp[$g] = [int]$inGrp[$g] + 1; $made.force++ } } }   # a level with no swappable enemies has none (Ania: a mission did not start)
    # 2) Ania 2026-12-10: at least one Force user in the first 30 enemies, and never 30 in a row without one, on top of the share
    # (never by a cliff edge)
    $last = -1
    for ($i = 0; $i -lt $cand.Count; $i++) {
        if ($cand[$i].f) { $last = $i; continue }
        if ($i - $last -lt 30) { continue }
        $ok = @($cand[($last + 1)..$i] | Where-Object { -not $_.cliff -and -not $_.ng }); if (-not $ok.Count) { continue }
        $c = $ok | Get-Random; $c.f = $true; $made.force++; $made.extra++; $last = $c.n
    }
    # 3) what each one is: 1 in 10 an elite, 1 in 4 a caster (no lightsaber), the rest lightsaber fighters. Ania 2026-12-10: two casters
    # must be at least 6 enemies apart in that order, and never in the same group.
    $lastCaster = -99; $casterGrp = @{}; $castAt = @()
    # casters the game itself put on spots we keep (Sith, mid-air or jumping spots) count too, wherever they are in the order
    $fixedCast = @($cand | Where-Object { $_.f -and $_.air -and $side -eq 'Sith' -and $r.caster -contains $_.e['NPC_type'] }); foreach ($c in $fixedCast) { $casterGrp[[string]$c.g] = 1 }
    foreach ($c in $cand) {
        $e = $c.e; $g = [string]$c.g
        # With Sith the game's own Force user stays on a mid-air spot, as the game made it, unless it carries a gun (the game's plain
        # cultists fire blasters; Ania 2026-12-11: cultists always fight with the Force): then a Sith Force user takes the spot.
        if ($c.f -and $c.air -and $side -eq 'Sith' -and (Get-NpcRole $c.t) -eq 'force') { $e['jm_cat'] = 'force'; continue }
        if ($c.f) {
            $n0 = $c.n; $canCast = $r.caster -and ($n0 - $lastCaster -ge 6) -and -not $casterGrp[$g] -and -not @($fixedCast | Where-Object { [Math]::Abs($_.n - $n0) -lt 6 }).Count
            $ty = $(if ((Get-Random -Maximum 10) -eq 0) { $r.elite | Get-Random } elseif ($canCast -and (Get-Random -Maximum 4) -eq 0) { $lastCaster = $c.n; $casterGrp[$g] = 1; $castAt += $c.n + 1; $r.caster | Get-Random } else { $r.force | Get-Random }); $e['jm_cat'] = 'force'
            if ($ty -eq 'jms_desann') { $ty = "jms_desann_$($DESANN_STYLES | Get-Random)" }   # one entry in the list, a random style
        }
        else { $ty = $r.soldier | Get-Random; $made.soldier++; $e['jm_cat'] = 'soldier' }
        $sf = [int]$e['spawnflags'] -band -bnot 15   # low flags only chose the type
        # Flag 16 means "drop to the floor" for soldiers but "hang from the ceiling until you're seen" for Force users (game code,
        # NPC_spawn: JSF_AMBUSH). Ania (fifth list): Force users floated on soldiers' spots until they saw her. Only a spot that
        # was a Force user's own hiding place keeps it.
        if ($e['jm_cat'] -eq 'force' -and -not $c.air) { $sf = $sf -band -bnot 16 }
        $sf = $sf -band -bnot 256   # SHY (Ania 2026-12-08: on Hoth a shooter crouched in place until she came close)
        $e['classname'] = 'NPC_spawner'; $e['NPC_type'] = $ty; $e['spawnflags'] = [string]$sf
        # Ania 2026-12-09 (Korriban): two Force users stood still until she came close. The level gave those spots a script that only says
        # "don't chase" (or "don't look"); a Force user put there now fights like the others.
        if ($e['jm_cat'] -eq 'force' -and $e['spawnscript'] -and $HOLD_SCRIPTS -contains $e['spawnscript'].ToLower()) { $e.Remove('spawnscript') }
    }
    $fOrder = @($cand | Where-Object { $_.f } | ForEach-Object { $_.n }); $firstF = $(if ($fOrder.Count) { $fOrder[0] + 1 } else { '-' })
    # every enemy reports its death' (a script prints an invisible line the menu reads): its death script, or else the thing it fires when it dies
    $runners = @{}
    foreach ($e in $ents) {
        foreach ($hk in 'jm_jump', 'jm_gun') { if ($e.Contains($hk)) { $e.Remove($hk) } }
        $cat = $e['jm_cat']; if (-not $cat) { continue }; $e.Remove('jm_cat')
        $setsDeath = $false; if ($e['spawnscript']) { try { $setsDeath = [Text.Encoding]::ASCII.GetString([JM]::Raw("scripts/$($e['spawnscript'].ToLower()).ibi")).Contains('SET_DEATHSCRIPT') } catch { } }   # a spawn script that sets its own death script would replace ours (the boss Kyle's does)
        if (-not $e['deathscript'] -and -not $setsDeath) { $e['deathscript'] = "jm_k$cat"; $hooked[$cat]++ }
        elseif (-not $e['NPC_target']) { $e['NPC_target'] = "jm_k$cat"; $runners[$cat] = 1; $hooked[$cat]++ }
        else { $hooked.none++ }
    }
    foreach ($cat in $runners.Keys) { $x = New-Object Collections.Specialized.OrderedDictionary; $x['classname'] = 'target_scriptrunner'; $x['targetname'] = "jm_k$cat"; $x['usescript'] = "jm_k$cat"; $x['count'] = '-1'; $x['spawnflags'] = '1'; $x['origin'] = '0 0 0';   # 1: the script runs on the one who died, so it can ask who killed it (Ania 2026-12-13)
    [void]$ents.Add($x) }
    # Mission won (Ania, fourth list: the game's story screen and its own mission choice came up instead of ours): the level's end
    # opens the game's mission choice ("+ingameMissionSelect"); the copy loads the Academy instead, which the menu sees and ends the game.
    $ends = 0; foreach ($e in $ents) { if ($e['classname'] -eq 'target_level_change' -and $e['mapname'] -like '+*') { $e['mapname'] = 'academy2'; $e.Remove('tier_storyinfo'); $ends++ } }
    # the new list goes at the end of the file; the header points to it
    Save-Level $map $bytes $ents
    Write-Log ("level ends sent to the Academy: $ends")
    Write-Log ("mission level {0} ({1}): {2} enemies changed ({3} soldiers, {4} Force users, {10} of them on mid-air spots ({14} where the level makes them jump), {11} in place of flying troopers); death reports: {5} Force, {6} soldiers, {7} droids, {8} not counted{9}; {12} Force users added so no 30 enemies in a row are without one; first Force user is enemy {13} from the start; casters at enemy {15}" -f $map, $side, $cand.Count, $made.soldier, $made.force, $hooked.force, $hooked.soldier, $hooked.droid, $hooked.none, $(if ($swapCutscenes) { '; cutscene swap on' }), $made.air, $made.rk, $made.extra, $firstF, $made.jmp, $(if ($castAt) { $castAt -join ' ' } else { '-' }))
}
# the secret duel's Sith Rosh and his two High Cultists: the game's bot list (from your install) plus our entries, as a private copy
$FFA_SIZE = @{ 'mp/ffa1' = 0; 'mp/ffa2' = 1; 'mp/ffa3' = 1; 'mp/ffa4' = 1; 'mp/ffa5' = 2 }   # map size from the level's bounds (Vjun Sentinel small ... Taspir 2 large)
$SECRET_DUEL_MAPS = @('mp/duel3', 'mp/duel4', 'mp/duel10', 'mp/duel2')   # Imperial Shaft, Imperial Control Room, Vjun Fuel Processing, Generator Room
function Write-BotList($side) {
    $d = Join-Path $GAME 'base\botfiles'; New-Item -ItemType Directory -Force -Path $d | Out-Null
    $l1 = [Text.Encoding]::GetEncoding(28591); $txt = $l1.GetString([JM]::Raw('botfiles/bots.txt'))
    $txt += "`r`n{`r`nname`t`t`"Sith Rosh`"`r`nmodel`t`trosh_penin/red`r`ncolor1`t`t0`r`ncolor2`t`t0`r`nsaber1`t`t`"single_9`"`r`nsaber2`t`t`"none`"`r`npersonality`t/botfiles/Tavion.jkb`r`n}`r`n"   # Rosh's looks, red saber, Tavion's fighting style (the rules keep him on the Strong style)
    # High Cultist (Ania 2026-12-10): the game's own Cultist bot (its look, lightsaber and fighting) with a red blade; the rules give
    # him full lightsaber skill and the top bot skill. Falls back to the cultist model if the game's entry is not found.
    $cu = [regex]::Match($txt, '\{[^{}]*\bname\s+"Cultist"[^{}]*\}', 'IgnoreCase')
    $cm = 'cultist'; $cs = ''; $cp = '/botfiles/Reborn.jkb'
    if ($cu.Success) { $b = $cu.Value
        if ($b -match '\bmodel\s+"?([^"\r\n]+?)"?\s*\r?\n') { $cm = $Matches[1] }
        if ($b -match '\bsaber1\s+"?([^"\r\n]+?)"?\s*\r?\n') { $cs = $Matches[1] }
        if ($b -match '\bpersonality\s+"?([^"\r\n]+?)"?\s*\r?\n') { $cp = $Matches[1] } }
    if (-not $cs -or $cs -eq 'none') { $cs = 'single_1' }
    $txt += "`r`n{`r`nname`t`t`"High Cultist`"`r`nmodel`t`t$cm`r`ncolor1`t`t0`r`ncolor2`t`t0`r`nsaber1`t`t`"$cs`"`r`nsaber2`t`t`"none`"`r`npersonality`t$cp`r`n}`r`n"
    # Baron Durago (Ania 2026-12-07): human male, last head, last torso, first legs; orange (Enemies: Republic) or red (Enemies: Sith).
    # Third list: a staff lightsaber (the first staff hilt) and the ordinary Jedi bot's fighting (Kyle's reacts faster and turns quicker in a fight).
    $bc = $(if ($side -eq 'Sith') { @(255, 40, 40, 0) } else { @(255, 140, 20, 1) })   # colour (the Character screen's red / orange) and lightsaber colour number
    $txt += "`r`n{`r`nname`t`t`"Baron Durago`"`r`nmodel`t`tjedi_hm/head_c1|torso_f1|lower_a1`r`nchar_color_red`t$($bc[0])`r`nchar_color_green`t$($bc[1])`r`nchar_color_blue`t$($bc[2])`r`ncolor1`t`t$($bc[3])`r`ncolor2`t`t$($bc[3])`r`nsaber1`t`t`"dual_1`"`r`nsaber2`t`t`"none`"`r`npersonality`t/botfiles/Jedi.jkb`r`n}`r`n"
    # Snepek (Ania 2026-12-16): her own Character screen choice - Twi'lek woman (jedi_tf), 4th head, torso f, first legs, colour
    # 180/150/255, the 4th staff hilt (dual_4) with yellow blades (colour 2). Same look on both sides; Durago's ordinary Jedi fighting.
    $txt += "`r`n{`r`nname`t`t`"Snepek`"`r`nmodel`t`tjedi_tf/head_a4|torso_f1|lower_a1`r`nchar_color_red`t180`r`nchar_color_green`t150`r`nchar_color_blue`t255`r`ncolor1`t`t2`r`ncolor2`t`t2`r`nsaber1`t`t`"dual_4`"`r`nsaber2`t`t`"none`"`r`npersonality`t/botfiles/Jedi.jkb`r`n}`r`n"
    [IO.File]::WriteAllText((Join-Path $d 'bots.txt'), $txt, $l1)
}
function Start-Mode($mode) {
    if (-not (Test-SteamReady)) { return }
    $secret = $false
    $side = $st.enemy; if ($side -eq 'Random') { $side = @('Sith', 'Republic') | Get-Random; Write-Log "enemies: random -> $side" }   # Enemies: Random picks a side for each match
    try { Set-RealisticSabers ([bool]$st.realsaber) } catch { Write-Log "realistic lightsabers: $_" }
    $music.Pause()
    $diff = $st.diff; $map = $null
    if ($mode -in 'mission', 'tutorial') {
        $map = $(if ($mode -eq 'tutorial') { 'yavin2' } else { Get-Pool $MISSIONS 'off_m' | Get-Random })
        $char = Get-CharArgs $mode
        if ($env:JM_TESTMAP -and $mode -eq 'mission') { $map = $env:JM_TESTMAP }   # automatic tests only
        Set-SkipCutscenes $false   # the Skip cutscenes setting is gone (Ania 2026-12-07: Space skips one); this takes away old copies
        $sl = @(); try { $sl = @(Set-QuietSkip) } catch { Write-Log "quiet skip: $_" }
        try { Set-DarkPath ($mode -eq 'mission' -and $side -eq 'Republic') $sl } catch { Write-Log "dark side ending: $_" }
        try { Set-FailReports } catch { Write-Log "fail reports: $_" }
        if ($mode -eq 'mission') { try { Set-ObjectiveReports $map } catch { Write-Log "objective notes: $_" } }   # after the other script copies: it adds to them
        try { Write-FailMenu } catch { Write-Log "fail screen: $_" }
        try { Write-PauseMenus } catch { Write-Log "pause screen: $_" }
        if ($mode -eq 'mission') { Build-MissionLevel $map $side ($side -eq 'Republic') } else { Build-Tutorial ($side -eq 'Republic') }
        # our level scripts (Mod\scripts\*.IBI) into the private copy
        $sd = Join-Path $DATA 'Mod\scripts'; if (Test-Path -LiteralPath $sd) { $gd = Join-Path $GAME 'base\scripts'; New-Item -ItemType Directory -Force -Path $gd | Out-Null; Copy-Item -Path (Join-Path $sd '*.IBI') -Destination $gd -Force }
        try { Write-SaberScript } catch { Write-Log "saber script: $_" }
        try { Write-CreditsScript } catch { Write-Log "closing credits: $_" }
        $buy = $null; if ($mode -eq 'mission') { $buy = Use-MissionPurchases $map }   # the training keeps the purchases for later
        $cfg = "set logfile 2`r`nset developer 1`r`nset con_notifytime -1`r`nset com_maxfps $($st.fps)`r`nset g_dismemberment $(if ($st.limbs) { 2 } else { 0 })`r`n$(if ($st.limbs) { "set helpusobi 1`r`nset g_saberMoreRealistic 2`r`n" })"   # Settings > Lightsabers cut off limbs: the game's own limb switches. Level 2 = arms, hands and legs; level 3 also heads and waists, but on the custom-look characters (Twi'leks, Zabraks...) a cut-off head stays on the body too, the game's own flaw (Ania 2026-12-09), so we stop at 2 (realistic 2: every lightsaber hit can cut, as 1 cut almost never - Ania 2026-12-07) (g_saberMoreRealistic can only be set before the level loads)   # developer 1 writes what the menu reads to the log; con_notifytime -1 keeps those lines off the screen (0 still flashed each new line for a frame)   # a fixed frame rate (jumps and physics depend on it in this engine); dismemberment on (DESIGN)
        # Ania 2026-12-08: at mission start she could not move until the pistol came. The game's "wait" holds every command after it,
        # key presses too, so this file now waits as little as it can (about 1 s in all, was up to 9 s) and its lines stay off the screen.
        $after = "cl_noprint 1`r`nwait 20`r`nhelpusobi 1`r`n" + $DETAIL_CMDS + $(if ($st.limbs) { "g_saberRealisticCombat 1`r`n" } else { '' })   # what runs once the level is up (jm_after.cfg); with limbs on, also the cheat Ania found (Steam cheat guide: g_saberrealisticcombat, more gore with higher values; in single player it is a command the game takes only with cheats on)
        # Lightsabers cut off limbs: the game's switch (g_saberMoreRealistic) holds only while cheats are on (tested: turning them
        # off sets it back to 0), so with this setting the level loads as a "dev" level and cheats stay on; $map0 is the load command
        $map0 = $(if ($st.limbs) { 'devmap' } else { 'map' }); $cheatsOff = $(if ($st.limbs) { '' } else { "helpusobi 0`r`n" })
        # a single lightsaber gets all three fighting styles (Ania, third list): single player knows only the style picked when the game's own character was made
        if ($st.saber_type -eq 'single' -or $mode -eq 'tutorial') { $after += "addsaberstyle SS_FAST`r`naddsaberstyle SS_MEDIUM`r`naddsaberstyle SS_STRONG`r`n" }
        if ($buy -and ($buy.give -or $buy.ask)) {
            # after the level is up (loading a level switches cheats off): ask the levels, then run jm_give.cfg (the menu rewrites it once it read the answers), then cheats off
            [void](Write-GiveCfg $buy @{})
            $after += (($buy.ask | ForEach-Object { "$_`r`n" }) -join '') + "wait 60`r`nexec jm_give.cfg`r`nwait 5`r`n"   # 60 frames: time for the menu to read the answers and rewrite jm_give.cfg (it looks every 50 ms)
        }
        if ($mode -eq 'tutorial') { Write-HintScript; $after += "runscript jm_hint`r`nwait 5`r`n" }   # the Force keys on screen (runscript needs cheats on for a moment)
        $after += $cheatsOff + "cl_noprint 0`r`n"
        if ($env:JM_TESTCFG) { $after += $env:JM_TESTCFG.Replace(';', "`r`n") + "`r`n" }   # automatic tests only
        Set-Content -LiteralPath (Join-Path $GAME 'base\jm_after.cfg') -Value $after -Encoding ASCII
        # the briefing screen starts the level when the player clicks (automatic tests can skip it with JM_NOBRIEF)
        if ($env:JM_NOBRIEF) { $cfg += "$map0 $map`r`nexec jm_after.cfg`r`n" } else { Write-Briefing $map $mode ($side -eq 'Republic') 'jm_after.cfg' $map0; $cfg += "wait 30`r`nuimenu jm_brief`r`n" }   # the game opens its own main menu a few frames after start (tested: at once it lost, after 5 frames ours stayed)
        $p = Start-JA 'jasp.exe' 'jm_start.cfg' $cfg "+set g_spskill $diff $char"
    } else {
        if (-not $script:pick -or $script:pick.mode -ne $mode) { $script:pick = Get-ArenaPick $mode }; $map = $script:pick.map; $skill = $diff + 2   # bot skill 2-5 from Difficulty
        $sz = Get-ScreenSize
        foreach ($u in 'menus.txt', 'jm_brief.menu', 'jm_char.menu', 'jm_saber.menu', 'jm_dev.menu') { $up = Join-Path $GAME "base\ui\$u"; if (Test-Path -LiteralPath $up) { Remove-Item -LiteralPath $up -Force } }   # the mission briefing's private menu files are single player only
        # our multiplayer rules (Mod\jm_rules.pk3, built from Rules/): owned weapons and powers, kill target, lives, Duel Arena waves
        $pk = Join-Path $DATA 'Mod\jm_rules.pk3'; $useRules = Test-Path -LiteralPath $pk
        if ($useRules) {
            Copy-Item -LiteralPath $pk -Destination (Join-Path $GAME 'base\jm_rules.pk3') -Force
            $lo = Use-Purchases   # what is always yours + what was bought; the shop is emptied
            # our HUD (vm/cgame.qvm) only if this rules file has one; the game's own menus as vm/ui.qvm (Windows blocked uix86.dll, 2026-12-15)
            $z = [IO.Compression.ZipFile]::OpenRead($pk); $hasHud = [bool]($z.Entries | Where-Object { $_.FullName.Replace('\', '/') -eq 'vm/cgame.qvm' }); $hasUi = [bool]($z.Entries | Where-Object { $_.FullName.Replace('\', '/') -eq 'vm/ui.qvm' }); $z.Dispose()
            $rules = "+set vm_game 1 +set vm_cgame $([int]$hasHud) +set vm_ui $([int]$hasUi) +set sv_pure 0 +set jm_weapons $($lo[0]) +set jm_force $($lo[1]) +set jm_skill $skill +set jm_money $($st.credits) +set jm_pool `"$(if ($env:JM_TESTPOOL) { $env:JM_TESTPOOL } else { $BOTS[$side] -join '|' })`""   # weapon bits; 18 digits, one level 0-3 per force power
            if ($mode -eq 'ffa') {
                # Free Arena: 5 to 7 bots fight everyone; the player needs 15-30 kills and has 5 lives
                $gt = 0; $team = 'free'; $sz3 = $FFA_SIZE[$map]; if ($null -eq $sz3) { $sz3 = 1 }; $n = 7   # Ania 2026-12-07: the most bots on every map (7, as on the large ones); 10, 15 or 20 kills
                $lives = 5; $rules += " +set jm_mode 1 +set jm_target $(@(10, 15, 20) | Get-Random) +set jm_lives $lives +set fraglimit 0"
            } else {
                # Duel Arena: the rules send waves of 1-3 enemies (all on the red team, so they don't fight each other); 10 or 15 kills, 3 lives
                $gt = 6; $team = 'blue'; $n = 0; $target = @(10, 15) | Get-Random; if ($env:JM_TESTTARGET) { $target = [int]$env:JM_TESTTARGET }   # automatic tests only
                # secret duel (DECISIONS): after 10 won Duel Arenas, rarely Sith Rosh and two High Cultists come as the last wave, on an Empire map
                if ($script:pick.secret) { $secret = $true; $target += 3; $rules += ' +set jm_boss "Sith Rosh" +set jm_escort "High Cultist"'; Write-Log 'secret duel' }
                $lives = 3; $rules += " +set jm_mode 2 +set jm_target $target +set jm_lives $lives +set fraglimit 0 +set g_teamForceBalance 0"
            }
        } else {
            # without our rules file: plain Free For All / Duel
            $gt = $(if ($mode -eq 'ffa') { 0 } else { 3 }); $team = 'free'; $n = $(if ($mode -eq 'ffa') { Get-Random -Minimum 5 -Maximum 8 } else { 3 })
            $rules = $(if ($mode -eq 'ffa') { '+set fraglimit 20' } else { '+set fraglimit 1 +set duel_fraglimit 10' })
        }
        Write-BotList $side
        try { Write-PauseMenus } catch { Write-Log "pause screen: $_" }
        try { Write-SafeMain } catch { Write-Log "safe main menu: $_" }
        try { Write-ArenaLevel $map } catch { Write-Log "arena draw distance: $_" }
        $botCmds = ''
        if ($n) { $pool = @($BOTS[$side] | Get-Random -Count 99); while ($pool.Count -lt $n) { $pool += $BOTS[$side] | Get-Random }; $botCmds = ($pool[0..($n - 1)] | ForEach-Object { "addbot `"$_`" $skill" }) -join "`r`n" }
        # multiplayer crashes if it starts in a custom (widescreen) mode, so it starts small and switches after the map is up (tested)
        # Dismemberment as in missions (Ania 2026-12-16): only when the setting is on, and arms, hands and legs only. cg_dismember 2 also showed
        # heads and waists coming off (the missions' level 3, dropped 2026-12-09); 1 skips them (OpenJK 2013 cg_ents.c, the code our cgame is built from)
        # the player's own Force levels (2026-12-16 rules check): the game starts from its default profile (jamp.exe "7-1-032330000000001333":
        # Speed 2, Push 3, Pull 3, Sight 1, Saber Throw 3), and our rules only raise levels, so those came free. Now the profile is
        # exactly our loadout (DESIGN: Jump and saber skills full, the rest level 1 or bought); the rules still add dark side powers after the game's side check
        $fpCfg = $(if ($useRules) { "set forcepowers `"7-1-$($lo[1])`"`r`n" } else { '' })
        $cfg = $DETAIL_CMDS + $fpCfg + "set logfile 2`r`nset g_log games.log`r`nset g_logSync 1`r`nset con_notifytime -1`r`nset com_maxfps $($st.fps)`r`nset g_dismember $(if ($st.limbs) { 100 } else { 0 })`r`nset cg_dismember $(if ($st.limbs) { 1 } else { 0 })`r`nmap $map`r`nwait 200`r`n$botCmds`r`nset r_mode -1`r`nset r_customwidth $($sz[0])`r`nset r_customheight $($sz[1])`r`nset r_fullscreen $(1 - $st.windowed)`r`nvid_restart`r`nwait 100`r`nteam $team`r`n"
        # Ania 2026-12-07: the multiplayer join screen picks its own model (Desann); the look from our Character screen is set again after it, once before and once after joining
        $look = $(if ($st.ch_head -and $st.ch_torso -and $st.ch_lower) { "$($st.ch_model)/$($st.ch_head)|$($st.ch_torso)|$($st.ch_lower)" } else { "$($st.ch_model)" })
        $lookCmd = "set ui_selectedModelIndex -1`r`nset model `"$look`"`r`nset char_color_red $($st.ch_r)`r`nset char_color_green $($st.ch_g)`r`nset char_color_blue $($st.ch_b)`r`n"
        $cfg = $cfg.Replace("wait 100`r`nteam $team`r`n", "wait 100`r`n$lookCmd" + "team $team`r`nwait 50`r`n$lookCmd")
        if ($env:JM_TESTCFG) { $cfg += $env:JM_TESTCFG.Replace(';', "`r`n") + "`r`n" }   # automatic tests only: extra game commands
        $p = Start-JA 'jamp.exe' 'jm_start.cfg' $cfg "+set g_gametype $gt +set timelimit 0 +set g_doWarmup 0 +set g_weaponDisable 524279 +set g_duelWeaponDisable 524279 +set g_spskill $skill +set g_forcerespawn 3 +set name Player +set model $($st.ch_model) +set char_color_red $($st.ch_r) +set char_color_green $($st.ch_g) +set char_color_blue $($st.ch_b) +set saber1 $($st.saber) +set color1 $([array]::IndexOf(@($SABER_COLORS | ForEach-Object { $_.n }), $st.saber_color)) +set saber2 $(if ($st.saber_type -eq 'dual' -and $st.saber2) { $st.saber2 } else { 'none' }) +set color2 $([Math]::Max(0, [array]::IndexOf(@($SABER_COLORS | ForEach-Object { $_.n }), $st.saber2_color))) $rules"   # back in 3 s after a death
    }    $script:run = @{ p = $p; mode = $mode; map = $map; seen = 0; done = $false; kills = 0; earned = 0; won = $false; died = $false; started = (Get-Date); endAt = $null; rules = ($mode -in 'ffa', 'duel' -and $useRules); lives = $(if ($mode -in 'ffa', 'duel' -and $useRules) { $lives }); secret = [bool]$secret; buy = $buy; lvSeen = @{}; gave = $false; kf = 0; ks = 0; kd = 0 }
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
# only whole lines are taken (Ania 2026-12-09, kill counts): a line the game was still writing waits for the next look, so a kill line cut in two is not lost
function Read-New($file) { if (-not (Test-Path -LiteralPath $file)) { return '' }; $fs = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite'); try { if ($fs.Length -le $script:run.seen) { return '' }; $fs.Position = $script:run.seen; $buf = New-Object byte[] ($fs.Length - $script:run.seen); $n = $fs.Read($buf, 0, $buf.Length); $end = [Array]::LastIndexOf($buf, [byte]10, $n - 1); if ($end -lt 0) { return '' }; $script:run.seen += $end + 1; [Text.Encoding]::GetEncoding(28591).GetString($buf, 0, $end + 1) } finally { $fs.Close() } }
# Ania (fourth list): the NVIDIA overlay's "press Alt+Z" popup, shown as a game starts, knocks the game out (it lost focus or
# dropped to the taskbar until she pressed Alt+Tab, Esc and clicked). For the first minute the menu checks twice a second: if the
# game is minimized, or the NVIDIA overlay is the window in front, the game is put back in front.
function Keep-GameFront($gm) {
    if (([datetime]::Now - $gm.started).TotalSeconds -gt 60) { return }
    $gm.tick = [int]$gm.tick + 1; if ($gm.tick % 10) { return }
    try {
        if ($gm.p.HasExited) { return }; $gm.p.Refresh(); $h = $gm.p.MainWindowHandle; if ($h -eq [IntPtr]::Zero) { return }
        $fp = [JM]::ForegroundPid(); if ($fp -eq $gm.p.Id) { return }
        $nv = $false; if ($fp) { $fg = Get-Process -Id $fp -ErrorAction SilentlyContinue; $nv = $fg -and $fg.ProcessName -like 'NVIDIA*' }
        if ($nv) { [JM]::BringBack($h); Write-Log 'game window put back in front (NVIDIA overlay in front)' }   # only then: Alt+Tab out of the game must work (Ania 2026-12-08)
    } catch { Write-Log "keep game in front: $_" }
}
function Watch-Game {
    $gm = $script:run; if (-not $gm) { return }
    Keep-GameFront $gm
    if (-not $gm.rampLog -and ([datetime]::Now - $gm.started).TotalSeconds -gt 15) { $gm.rampLog = $true; try { Write-Log "screen colour curve 15 s into the game: $([JM]::Ramp()) (normal 32896)" } catch { } }   # brightness diagnosis
    if ($gm.mode -eq 'char') { if ($gm.p.HasExited) { $script:run = $null; try { [JM]::RestoreGamma() } catch { }; Read-CharChoice; Set-View 'menu'; $form.Show(); [void][JM]::ShowWindow($form.Handle, 5); $form.Activate(); if ($st.music) { $music.Play() } }; return }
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
        if (-not $gm.endAt -and $gm.mode -eq 'mission' -and $t -match '(?m)(mapname|Server:)\s*academy|cg_endcredits 1') {   # cg_endcredits 1: the last mission's ending starts the game's closing credits (Ania 2026-12-09: they rolled and the mission began again)
            $gm.won = $true; $gm.endAt = [datetime]::Now.AddSeconds(1) }
        if (-not $gm.endAt -and $gm.mode -eq 'tutorial' -and $t -match '(?m)^Server:\s*academy2') { $gm.won = $true; $gm.endAt = [datetime]::Now; Write-Log 'tutorial finished' }
        if ($gm.mode -eq 'mission') {
            # deaths our level copy reports (invisible center lines), and the player's own death (the game switches to its "death" music)
            if (-not $gm.obj) { $gm.obj = @{} }
            foreach ($m in [regex]::Matches($t, 'cp "\^7\^5\^([34])\^(\d)\^(\d)')) { $i = 10 * [int]$m.Groups[2].Value + [int]$m.Groups[3].Value; if ($i -lt $OBJ_IDS.Count) { $o = $OBJ_IDS[$i]; if ($gm.obj[$o] -ne 'failed') { $gm.obj[$o] = $(if ($m.Groups[1].Value -eq '3') { 'done' } else { 'failed' }) }; Write-Log "objective $o $($gm.obj[$o])" } }   # Set-ObjectiveReports
            if (-not $gm.mapAt -and $t -match "(?m)^Server:\s*$([regex]::Escape($gm.map))\s*$") { $gm.mapAt = [datetime]::Now }   # the level is loading: the mission time starts
            foreach ($m in [regex]::Matches($t, 'cp "\^(\d)\^(\d)\^\d"')) { switch ($m.Groups[1].Value + $m.Groups[2].Value) { '12' { $gm.kf++ } '23' { $gm.ks++ } '34' { $gm.kd++ } '78' { $gm.failed = $true; Write-Log 'mission failed (objective)' } } }
            if (-not $gm.endAt -and -not $gm.won -and $t -match 'cs \d+ "death"') { $gm.died = $true; $gm.endAt = [datetime]::Now.AddSeconds(3); Write-Log 'player died (one life)' }
            if (-not $gm.endAt -and -not $gm.won -and $gm.failed) { $gm.endAt = [datetime]::Now.AddSeconds(4) }   # a failed mission always ends, even if the game's "death" music line never comes (our fail screen has no buttons)
        }
        if ($gm.mode -eq 'tutorial' -and -not $gm.endAt -and -not $gm.won) {
            # Ania 2026-12-16: killing Rosh in the Tutorial left the game's fail screen up with no buttons (Write-FailMenu takes them out,
            # and only missions were closed by the menu). The Tutorial now ends the same way: a failed lesson or the player's death.
            if ($t -match 'cp "\^7\^8\^1"') { $gm.failed = $true; Write-Log 'tutorial failed' }
            if ($t -match 'cs \d+ "death"') { $gm.died = $true; Write-Log 'player died (tutorial)' }
            if ($gm.failed -or $gm.died) { $gm.endAt = [datetime]::Now.AddSeconds(3) }
        }
        if ($gm.buy -and $gm.buy.ask) {
            foreach ($m in [regex]::Matches($t, 'Current (\w+) level is (\d+)')) { $k = $SP_DESC[$m.Groups[1].Value]; if ($k) { $gm.lvSeen[$k] = [int]$m.Groups[2].Value } }
            if ($gm.lvSeen.Count -ge $gm.buy.ask.Count -and -not $gm.gave) { $gm.gave = $true; $c = Write-GiveCfg $gm.buy $gm.lvSeen; Write-Log ("mission levels before: {0}; giving: {1}" -f (($gm.lvSeen.Keys | ForEach-Object { "$_ $($gm.lvSeen[$_])" }) -join ', '), ($c -join '; ')) }
        }
    }
    if (($gm.endAt -or $gm.p.HasExited) -and -not $gm.stopAt) { $gm.stopAt = [datetime]::Now }   # the mission time ends
    if ($gm.endAt -and [datetime]::Now -gt $gm.endAt -and -not $gm.p.HasExited) { if ($gm.mode -eq 'mission') { Save-ScreenShot }; $gm.p.Kill() }
    if ($gm.p.HasExited) { End-Game }
}
function End-Game {
    $gm = $script:run; $script:run = $null; try { [JM]::RestoreGamma() } catch { }
    # the game closed within a minute: did Windows block one of its files (e.g. a DLL)? Then say so instead of an end screen.
    if ($gm.started -and ([datetime]::Now - $gm.started).TotalSeconds -lt 60) {
        $blk = @(Get-BlockedGameFiles $gm.started)
        if ($blk.Count) { Write-Log ("Windows blocked: " + ($blk -join ', ')); Set-View 'menu'; $form.Show(); [void][JM]::ShowWindow($form.Handle, 5); $form.Activate(); if ($st.music) { $music.Play() }; Show-Note (Get-BlockedNote) 6; return }
    }
    $earn = 0; $rows = @(); $title = 'GAME OVER'; $tc = $WHITE; $sub = $null
    if ($gm.mode -in 'ffa', 'duel') {
        if ($gm.rules) { $earn += $gm.earned }   # our rules rolled the money (it was shown in the game)
        else { $earn += 15 * $gm.kills; if ($gm.won) { $earn += $(if ($gm.mode -eq 'ffa') { 300 } else { 200 }) } }
        $st.k_force += $gm.kills
        if ($gm.won) { $st.w_arena++; if ($gm.mode -eq 'duel') { $st.w_duel++ }; $title = $(if ($gm.secretWon) { 'SECRET SITH LORD DEFEATED' } else { 'ARENA CLEARED' }); $tc = $GOLD } elseif ($gm.died) { $title = 'YOU DIED'; $tc = $RED2; if ($gm.lives) { $sub = "You ran out of $($gm.lives) lives" } } else { $title = 'MATCH OVER'; $tc = $WHITE }   # Ania 2026-12-16: the subtitle says why the arena was lost
        $rows += @{ t = ("Kills: {0}" -f $gm.kills); c = $WHITE }
    } elseif ($gm.mode -eq 'mission') {
        # money for kills (Ania 2026-12-10: Force user 10, soldier 5, droid 2; was 10-15, 3-6, 2-4) and 1000 for the mission (was 1200)
        $earn += 10 * $gm.kf + 5 * $gm.ks + 2 * $gm.kd
        $st.k_force += $gm.kf; $st.k_soldier += $gm.ks; $st.k_droid += $gm.kd; $gm.kills = $gm.kf + $gm.ks + $gm.kd
        if ($gm.won) { $earn += 1000; $st.w_mission++; $title = 'MISSION CLEARED'; $tc = $GOLD } elseif ($gm.failed) { $title = 'YOU FAILED'; $tc = $RED2 } elseif ($gm.died) { $title = 'YOU DIED'; $tc = $RED2 } else { $title = 'MISSION OVER'; $tc = $WHITE }
        # Ania 2026-12-10: each kind on its own line with the credits it earned
        # Ania 2026-12-10: each kind on its own line with the credits it earned, droids counted with soldiers (Ania, later the same day); credits in yellow
        $rows += @{ t = ("Force users: {0}" -f $gm.kf); p = ("+{0}" -f (10 * $gm.kf)); c = $WHITE }, @{ t = ("Soldiers: {0}" -f ($gm.ks + $gm.kd)); p = ("+{0}" -f (5 * $gm.ks + 2 * $gm.kd)); c = $WHITE }
        # Ania 2026-12-10: mission time and the objectives, one by one on the end screen
        $from = $(if ($gm.mapAt) { $gm.mapAt } else { $gm.started }); $to = $(if ($gm.stopAt) { $gm.stopAt } else { [datetime]::Now }); $sec = [int][Math]::Max(0, ($to - $from).TotalSeconds)
        $rows += @{ t = $(if ($sec -ge 3600) { 'Mission time {0}:{1:00}:{2:00}' -f [Math]::Floor($sec / 3600), [Math]::Floor($sec / 60 % 60), ($sec % 60) } else { 'Mission time {0}:{1:00}' -f [Math]::Floor($sec / 60), ($sec % 60) }); c = $WHITE }
        $ol = @(Get-EndObjectives $gm); if ($ol.Count) { $rows += @{ head = $true; t = 'OBJECTIVES'; c = $GREY }; $rows += $ol }
        if ($gm.won) { $rows += @{ t = 'Mission cleared:'; p = '+1000'; c = $WHITE } }
    } elseif ($gm.mode -eq 'tutorial') {
        if ($gm.won) { $title = 'TRAINING COMPLETE'; $tc = $GOLD } elseif ($gm.failed) { $title = 'YOU FAILED'; $tc = $RED2 } elseif ($gm.died) { $title = 'YOU DIED'; $tc = $RED2 } else { $title = 'TRAINING OVER'; $tc = $WHITE }
    }
    # Ania 2026-12-08: a win in a mission or an arena pays 50 more per difficulty level (Padawan 50 ... Jedi Master 200)
    if ($gm.won -and $gm.mode -in 'mission', 'ffa', 'duel') { $bonus = 50 * ($st.diff + 1); $earn += $bonus; $rows += @{ t = ("Difficulty bonus ({0}):" -f $DIFFS[$st.diff]); p = "+$bonus"; c = $WHITE } }
    $st.credits += $earn
    # Ania (third list): what you bought is lost only when you die or fail (a mission or an arena); a win or quitting keeps it (the Tutorial uses none)
    if ($gm.mode -ne 'tutorial' -and -not $gm.won -and ($gm.died -or $gm.failed)) { $st.buy_w = 0; $st.buy_f = '' }
    $rows += @{ t = ("+{0}" -f $earn); c = $YEL; money = $true }
    $rows += @{ t = [string]::Format([Globalization.CultureInfo]::InvariantCulture, 'Total {0:N0}', $st.credits); c = $GOLD; money = $true }
    # the match's last screenshot (our rules take one when the arena ends)
    $shot = Get-ChildItem -LiteralPath (Join-Path $GAME 'base\screenshots') -Filter *.jpg -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $gm.started } | Sort-Object LastWriteTime | Select-Object -Last 1
    $script:result = @{ title = $title; sub = $sub; color = $tc; rows = $rows; shot = $(if ($shot) { $shot.FullName }); won = [bool]$gm.won; lost = [bool]($gm.died -or $gm.failed); tall = ($gm.mode -eq 'mission') }
    Save-Stats; Write-Log ("game over mode={0} map={1} kills={2} won={3} earned={4}" -f $gm.mode, $gm.map, $gm.kills, $gm.won, $earn)
    $script:menuBmp = Build-Menu
    Set-View 'end'
    $form.Show(); [void][JM]::ShowWindow($form.Handle, 5); $form.Activate(); Start-EndMusic $script:result
}
# Objectives for the end screen, in the mission's story order: DONE, FAILED, or ??? (not reached yet).
# A win: everything is DONE. Otherwise: what the game marked done is DONE, and so is anything before it (the notes of objectives
# done during a cutscene don't reach the log); the first objective that isn't done is FAILED, and everything after it is ???.
# Done and failed come from the hidden notes (Set-ObjectiveReports). Several missions never mark some objectives done at all.
function Get-EndObjectives($gm) {
    $names = $(if ($OBJ_LIST[$gm.map]) { $OBJ_LIST[$gm.map].Split(',') } else { @() }); if (-not $names) { return }
    $tx = Get-ObjectiveTexts; $ev = $(if ($gm.obj) { $gm.obj } else { @{} })
    $lastDone = -1; for ($i = 0; $i -lt $names.Count; $i++) { if ($ev[$names[$i]] -eq 'done') { $lastDone = $i } }
    $stop = $false
    for ($i = 0; $i -lt $names.Count; $i++) {
        $n = $names[$i]; $t = $tx[$n]; if (-not $t) { continue }   # no text in this install: left out rather than an empty line
        if ($gm.won) { $s = $(if ($ev[$n] -eq 'failed') { 'FAILED' } else { 'DONE' }) }
        elseif ($ev[$n] -eq 'failed') { $s = 'FAILED'; $stop = $true }
        elseif ($ev[$n] -eq 'done' -or $i -lt $lastDone) { $s = 'DONE' }
        elseif (-not $stop) { $s = 'FAILED'; $stop = $true }
        else { $s = '???' }
        @{ obj = $true; t = $(if ($s -eq '???') { '???' } else { $t }); s = $s }
    }
}

# arena map (and secret duel) are picked before the briefing, so the briefing shows the right place
function Get-ArenaPick($mode) {
    $secret = $false
    if ($mode -eq 'ffa') { $map = Get-Pool $FFA 'off_f' | Get-Random }
    else {
        $map = Get-Pool $DUEL 'off_d' | Get-Random
        # secret duel (DECISIONS): after 10 won Duel Arenas, 1 Duel Arena start in 100 (Ania 2026-12-10, was 1 in 4), on an Empire map
        if ($st.w_duel -ge 10 -and ((Get-Random -Maximum 100) -eq 0 -or $env:JM_TESTSECRET)) { $secret = $true; $map = $SECRET_DUEL_MAPS | Get-Random }
    }
    @{ mode = $mode; map = $map; secret = $secret }
}
function Start-Brief { $m = $script:pick.mode; Set-View 'menu'; try { Start-Mode $m } catch { $script:pick = $null; Write-Log ("start failed: $_ at " + $_.InvocationInfo.PositionMessage); $form.Show(); if ($st.music) { $music.Play() }; Show-Note $(if ("$_" -eq 'JM_BLOCKED') { Get-BlockedNote } elseif ("$_" -eq 'JM_GAME_OPEN') { @((Line 'THE GAME IS STILL OPEN' 34 $RED2), (Line 'Close it first, then try again.' 20 $WHITE $ergo)) } else { @((Line 'COULD NOT START' 34 $RED2), (Line 'Details are in launcher.log.' 20 $WHITE $ergo)) }) 4 } }
$form.Add_MouseClick({
        $ev = $_
        if ($script:keyWait) { $mb = @{ Left = 'MOUSE1'; Right = 'MOUSE2'; Middle = 'MOUSE3'; XButton1 = 'MOUSE4'; XButton2 = 'MOUSE5' }[[string]$ev.Button]; $sndClick.Fire(); Set-WaitedKey $mb; return }   # Settings: a key box waits for a key or mouse button
        if ($script:view -eq 'end' -and -not $script:endDone) { Skip-EndAnim; return }   # a click while the end screen is still coming shows it all
        $b = Find-Button $ev; if (-not $b) { return }; $sndClick.Fire()
        if ($script:view -eq 'end') { Set-View 'menu'; return }
        if ($script:view -eq 'brief') { Start-Brief; return }
        if ($script:view -eq 'cred') { Set-View 'menu'; return }
        if ($script:view -eq 'shop') { if ($b.id -eq 'back') { Set-View 'menu' } else { Invoke-ShopClick $b.id }; return }
        if ($script:view -eq 'set') { if ($b.id -eq 'back') { $script:keyWait = $null; Set-View 'menu' } else { Invoke-SettingsClick $b.id ($ev.X / $script:Z); Set-MenuVolumes }; return }
                switch ($b.id) {
            'diff' { $st.diff = ($st.diff + 1) % 4; Save-Stats; $script:menuBmp = Build-Menu }
            'm_morefu' { $st.morefu = 1 - $st.morefu; Save-Stats; $script:menuBmp = Build-Menu }
            'm_limbs' { $st.limbs = 1 - $st.limbs; Save-Stats; $script:menuBmp = Build-Menu }   # one button: each click goes to the next level, after Jedi Master back to Padawan (Ania)
            'enemy' { $st.enemy = $(switch ($st.enemy) { 'Sith' { 'Republic' } 'Republic' { 'Random' } default { 'Sith' } }); Save-Stats; $script:menuBmp = Build-Menu }
            'reset' {
                $a = [Windows.Forms.MessageBox]::Show("Erase all your stats (kills, wins and credits)? This can't be undone.", 'Reset Stats', 'YesNo', 'Warning')
                if ($a -eq 'Yes') { foreach ($k in 'credits', 'k_force', 'k_soldier', 'k_droid', 'w_mission', 'w_arena', 'w_duel', 'buy_w') { $st[$k] = 0 }; $st.buy_f = ''; Save-Stats; $script:menuBmp = Build-Menu }
            }
            { $_ -in 'ffa', 'duel' } { $script:pick = Get-ArenaPick $b.id; Set-View 'brief' }
            { $_ -in 'mission', 'tutorial' } { try { Start-Mode $b.id } catch { Write-Log ("start failed: $_ at " + $_.InvocationInfo.PositionMessage); $form.Show(); if ($st.music) { $music.Play() }; Show-Note $(if ("$_" -eq 'JM_BLOCKED') { Get-BlockedNote } elseif ("$_" -eq 'JM_GAME_OPEN') { @((Line 'THE GAME IS STILL OPEN' 34 $RED2), (Line 'Close it first, then try again.' 20 $WHITE $ergo)) } else { @((Line 'COULD NOT START' 34 $RED2), (Line 'Details are in launcher.log.' 20 $WHITE $ergo)) }) 4 } }
            'shop' { Set-View 'shop' }
            'character' { Start-Character }
            'settings' { Set-View 'set' }
            'credits' { Set-View 'cred' }
            'exit' { $form.Close() }
        }
    })
$form.KeyPreview = $true
$form.Add_MouseWheel({ if ($script:keyWait) { Set-WaitedKey $(if ($_.Delta -gt 0) { 'MWHEELUP' } else { 'MWHEELDOWN' }) } elseif ($script:view -eq 'cred') { $script:credY = [Math]::Max(-40, [Math]::Min($script:credMax, $script:credY - $_.Delta / 120 * 80)) } })   # credits: the wheel scrolls
$form.Add_KeyDown({ if ($script:keyWait) { if ($_.KeyCode -eq 'Escape') { $script:keyWait = $null; $script:setBmp = Build-Settings; $form.Invalidate() } else { $k = Get-GameKey $_.KeyCode; if ($k) { Set-WaitedKey $k } }; $_.SuppressKeyPress = $true; return }; if ($script:view -eq 'brief') { if ($_.KeyCode -eq 'Escape') { $sndClick.Fire(); $script:pick = $null; Set-View 'menu' } elseif ($_.KeyCode -in 'Return', 'Space') { $sndClick.Fire(); Start-Brief }; return }; if ($_.KeyCode -in 'Escape', 'Return', 'Space' -and $script:view -eq 'end') { if (-not $script:endDone) { Skip-EndAnim; return }; $sndClick.Fire(); Set-View 'menu'; return }; if ($_.KeyCode -eq 'Escape' -and $script:view -in 'shop', 'char', 'set', 'cred') { $sndClick.Fire(); Set-View 'menu' } })
$timer = New-Object Windows.Forms.Timer; $timer.Interval = 50
$timer.Add_Tick({
        if ($script:run) { Watch-Game; return }
        if ($script:view -eq 'cred' -and $script:credY -lt $script:credMax) { $script:credY += 1.5 }   # credits roll slowly by themselves
        foreach ($p in $parts) { $p.y -= $p.v; if ($p.y -lt -10) { $p.y = $LH + 10; $p.x = $rnd.NextDouble() * $LW } }
        if ($st.music -and $music.NaturalDuration.HasTimeSpan -and $music.Position -ge $music.NaturalDuration.TimeSpan) { $music.Position = [TimeSpan]::Zero; $music.Play() }
        if ($script:view -eq 'end' -and $script:endQueue -and $endMus.NaturalDuration.HasTimeSpan -and $endMus.Position -ge $endMus.NaturalDuration.TimeSpan) { Start-NextEndTrack }   # next end track, or the last one again
        $form.Invalidate()
    })
$timer.Start()
Write-Log 'menu up'
if ($env:JM_TESTBRIEF) { $script:pick = Get-ArenaPick $env:JM_TESTBRIEF; Set-View 'brief'; $script:briefBmp.Save((Join-Path $DATA 'brief_test.png')); Write-Log 'test: arena briefing saved' }   # automatic tests only
if ($env:JM_TESTVIEW -eq 'set') { foreach ($t in $SET_TABS) { $st.set_tab = $t.id; Set-View 'set'; $script:setBmp.Save((Join-Path $DATA "set_test_$($t.id).png")) }; $script:menuBmp.Save((Join-Path $DATA 'menu_test.png')); Write-Log 'test: settings tabs saved'; exit }   # automatic tests only
if ($env:JM_TESTCLICK) { $st.set_tab = 'gfx'; Set-View 'set'; foreach ($t in $env:JM_TESTCLICK.Split(';')) { $a = $t.Split(','); Invoke-SettingsClick $a[0] ([double]$a[1]); Write-Log "test click $t -> $($st[$a[0]])" }; exit }   # automatic tests only
if ($env:JM_TESTBOTS) { Write-BotList $env:JM_TESTBOTS; Write-Log 'test: bot list written'; exit }   # automatic tests only
if ($env:JM_TESTBUILD) { if ($env:JM_TESTBUILD -eq 'tutorial') { Build-Tutorial $true } else { Build-MissionLevel $env:JM_TESTBUILD $(if ($env:JM_TESTSIDE) { $env:JM_TESTSIDE } else { 'Sith' }) ($env:JM_TESTSIDE -eq 'Republic') }; Write-FailMenu; Write-PauseMenus; Write-SaberScript; $ql = @(Set-QuietSkip); Set-DarkPath ($env:JM_TESTDARK -eq '1') $ql; Write-Log 'test: level, fail and pause screens built'; exit }   # automatic tests only: no game is started
if ($env:JM_TESTHOVER) {   # automatic tests only: "view:id;view:id" saves hover_<id>.png with the highlight and tip drawn
    foreach ($h in $env:JM_TESTHOVER.Split(';')) { $v, $id = $h.Split(':'); if ($v -eq 'shop') { $st.shop_tab = 'force' }; Set-View $v; $script:hover = $script:btns | Where-Object { $_.id -eq $id } | Select-Object -First 1
        $bm = New-Object Drawing.Bitmap $script:VW, $script:VH; $gg = [Drawing.Graphics]::FromImage($bm); $gg.DrawImageUnscaled($(if ($v -eq 'shop') { $script:shopBmp } else { $script:menuBmp }), 0, 0); Draw-HoverLayer $gg; $gg.Dispose(); $bm.Save((Join-Path $DATA "hover_$id.png")) }
    Write-Log 'test: hover pictures saved'; exit }
if ($env:JM_TESTEND) {   # automatic tests only: "map" or "map:won" saves end_test_<seconds>.png frames of the animated end screen (no game is started)
    $tm, $tw = $env:JM_TESTEND.Split(':')
    if ($tm -in 'ffa', 'duel', 'tutorial') {   # "ffa:died", "duel:died", "tutorial:failed": the real End-Game with a made-up finished game
        $script:run = @{ p = [Diagnostics.Process]::GetCurrentProcess(); mode = $tm; map = 'test'; kills = 4; earned = 60; won = $false; died = ($tw -eq 'died'); failed = ($tw -eq 'failed'); started = (Get-Date).AddMinutes(-5); rules = ($tm -ne 'tutorial'); lives = $(if ($tm -eq 'ffa') { 5 } elseif ($tm -eq 'duel') { 3 }); kf = 0; ks = 0; kd = 0 }
        End-Game; $form.Hide(); $music.Close()
        foreach ($sec in 0.4, 1.5, 60) { $script:endT0 = [datetime]::Now.AddSeconds(-$sec); foreach ($it in $script:endItems) { $it.played = $true }
            $bm = New-Object Drawing.Bitmap $SW, $script:VH; $gg = [Drawing.Graphics]::FromImage($bm); $gg.DrawImageUnscaled($script:endBmp, 0, 0); [void](Draw-EndItems $gg); $gg.Dispose(); $bm.Save((Join-Path $DATA "end_test_$sec.png")) }
        Write-Log "test: end screen $env:JM_TESTEND saved"; exit
    }
    $won = $tw -eq 'won'; $names = @($OBJ_LIST[$tm].Split(','))
    $fake = @{ map = $tm; won = $won; obj = @{} }; if ($names.Count -gt 1) { $fake.obj[$names[1]] = 'done' }   # the 2nd objective done, the 1st not noted (as in a cutscene)
    $rows = @(@{ t = 'Force users: 3'; p = '+30'; c = $WHITE }, @{ t = 'Soldiers: 16'; p = '+68'; c = $WHITE }, @{ t = 'Mission time 14:07'; c = $WHITE }, @{ head = $true; t = 'OBJECTIVES'; c = $GREY }) + @(Get-EndObjectives $fake)
    if ($won) { $rows += @{ t = 'Mission cleared:'; p = '+1000'; c = $WHITE }, @{ t = 'Difficulty bonus (Jedi):'; p = '+100'; c = $WHITE } }
    $rows += @{ t = '+190'; c = $YEL; money = $true }, @{ t = 'Total 4,210'; c = $GOLD; money = $true }
    $script:result = @{ title = $(if ($won) { 'MISSION CLEARED' } else { 'YOU DIED' }); color = $(if ($won) { $GOLD } else { $RED2 }); rows = $rows; won = $won; lost = -not $won; tall = $true }
    Set-View 'end'
    foreach ($sec in 0.4, 1.5, 3, 5, 60) { $script:endT0 = [datetime]::Now.AddSeconds(-$sec); foreach ($it in $script:endItems) { $it.played = $true }
        $bm = New-Object Drawing.Bitmap $SW, $script:VH; $gg = [Drawing.Graphics]::FromImage($bm); $gg.DrawImageUnscaled($script:endBmp, 0, 0); [void](Draw-EndItems $gg); $gg.Dispose(); $bm.Save((Join-Path $DATA "end_test_$sec.png")) }
    Write-Log 'test: end screen frames saved'; exit }
if ($env:JM_TESTVIEW -eq 'shop') { foreach ($t in 'force', 'guns') { $st.shop_tab = $t; Set-View 'shop'; $script:shopBmp.Save((Join-Path $DATA "shop_test_$t.png")) }; Write-Log 'test: shop tabs saved'; exit }   # automatic tests only
if ($env:JM_TESTSTART -eq 'char') { $form.Add_Shown({ Start-Character }) } elseif ($env:JM_TESTSTART) { $form.Add_Shown({ Start-Mode $env:JM_TESTSTART }) }   # automatic tests only: start a mode right away
[Windows.Forms.Application]::Run($form)
$music.Close()
