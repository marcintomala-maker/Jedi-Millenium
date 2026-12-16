# Bot route shortcuts for the multiplayer arena maps (Ania 2026-12-16: bots circled the edges of Imperial Control Room).
# Reads each map and its bot route from your own Jedi Academy install (read only) and looks for safe straight walks
# between route points that the route does not link: no wall in the way (body-sized), floor all the way (no gap, no kill
# zone), steps up of at most 18 units (stairs and ramps), drops of at most 128 units (one way only). Prints a line per map
# and, with -OutDir, a file per map for Rules/pk3/botlinks/mp ("a>b" = a bot at point a may walk to point b; the rules add them in jm_nav.c) and how much shorter the bots'
# own way of following the route gets (the game's bot code simulated: it takes a link only when it saves distance).
# Floors made of curved surfaces or terrain are not blocks: a walk over one is never linked (safe side).
# Usage: powershell -File Tools\route_links.ps1 [-Maps duel4,ffa1] [-Max 512] [-OutDir Rules\pk3\botlinks\mp]
# The links shipped (2026-12-16): the ten Duel Arena maps, whose routes have few or no links. The Free Arena maps' routes
# are dense: the shortest-way choice alone fixes most of their long walks, so they get no extra links.
param([string[]]$Maps = @('duel1','duel2','duel3','duel4','duel5','duel6','duel7','duel8','duel9','duel10','ffa1','ffa2','ffa3','ffa4','ffa5'),
      [double]$Max = 512, [int]$PerPoint = 4, [string]$OutDir = '',
      [string]$Base = 'C:\Steam\steamapps\common\Jedi Academy\GameData\base')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
Add-Type -ReferencedAssemblies System.IO.Compression, System.IO.Compression.FileSystem -TypeDefinition @'
using System; using System.IO; using System.Collections.Generic; using System.Globalization; using System.Text; using System.Text.RegularExpressions;
public class RouteLinks {
  byte[] b; int sh, pl, nd, lf, lb, br, bs; List<float[]> hurt = new List<float[]>(), patches = new List<float[]>(); List<int> extra = new List<int>();
  public List<double[]> P = new List<double[]>(); public List<List<int>> Nb = new List<List<int>>(); public List<string> Notes = new List<string>();
  int I(int o){ return BitConverter.ToInt32(b,o); } float F(int o){ return BitConverter.ToSingle(b,o); }
  public RouteLinks(byte[] bsp, string wnt){
    b = bsp; sh=I(8+1*8); pl=I(8+2*8); nd=I(8+3*8); lf=I(8+4*8); lb=I(8+6*8); br=I(8+8*8); bs=I(8+9*8);
    string ents = Encoding.ASCII.GetString(b, I(8), I(12)); int mo = I(8+7*8);
    // brushes of the level's moving or breakable parts (doors, glass, lifts): not in the level's tree, all taken as walls
    int nm = I(12+7*8)/40; for (int k=1;k<nm;k++){ int fbr = I(mo+k*40+32), nbr = I(mo+k*40+36); for (int q=0;q<nbr;q++) extra.Add(fbr+q); }
    // curved surfaces (pillars, arches, pipes) are not brushes: their boxes count as walls (never as floor)
    int so = I(8+13*8), sn = I(12+13*8)/148, vo = I(8+10*8);
    for (int k=0;k<sn;k++){ int s = so+k*148; if (I(s+8) != 2) continue; if ((I(sh + I(s)*72 + 68) & 0x11) == 0) continue;
      int fv = I(s+12), nv = I(s+16); var bx = new float[]{1e9f,1e9f,1e9f,-1e9f,-1e9f,-1e9f};
      for (int v=0; v<nv; v++){ int vp = vo + (fv+v)*80; for (int a=0;a<3;a++){ float c = F(vp+a*4); if (c<bx[a]) bx[a]=c; if (c>bx[3+a]) bx[3+a]=c; } }
      patches.Add(bx); }
    foreach (Match m in Regex.Matches(ents, @"\{[^{}]*\}")) {
      string e = m.Value; if (!Regex.IsMatch(e, "\"classname\"\\s+\"trigger_hurt\"")) continue;
      var mm = Regex.Match(e, "\"model\"\\s+\"\\*(\\d+)\""); if (!mm.Success) continue;
      int p = mo + int.Parse(mm.Groups[1].Value)*40; var v = new float[6]; for (int k=0;k<6;k++) v[k]=F(p+k*4); hurt.Add(v);
    }
    foreach (var line in wnt.Split('\n')) {
      var m = Regex.Match(line, @"^(\d+) (\d+) \S+ \((\S+) (\S+) (\S+)\) \{([^}]*)\}");
      if (!m.Success) continue;
      P.Add(new double[]{ D(m.Groups[3].Value), D(m.Groups[4].Value), D(m.Groups[5].Value), double.Parse(m.Groups[2].Value) });
      var n = new List<int>(); foreach (var t in m.Groups[6].Value.Split(new[]{' '}, StringSplitOptions.RemoveEmptyEntries)) n.Add(int.Parse(t.Split('-')[0])); Nb.Add(n);
    }
  }
  static double D(string s){ return double.Parse(s, CultureInfo.InvariantCulture); }
  public bool Solid(double x, double y, double z){
    int n = 0;
    while (n >= 0) { int q = nd + n*36; int pp = pl + I(q)*16; double d = F(pp)*x + F(pp+4)*y + F(pp+8)*z - F(pp+12); n = I(q + (d >= 0 ? 4 : 8)); }
    int ql = lf + (-1-n)*48; int fb = I(ql+40), nb = I(ql+44);
    for (int i=0;i<nb;i++) if (InBrush(I(lb + (fb+i)*4), x, y, z)) return true;
    foreach (int bi in extra) if (InBrush(bi, x, y, z)) return true;
    return false;
  }
  bool InBrush(int bi, double x, double y, double z){
    int bq = br + bi*12;
    int con = I(sh + I(bq+8)*72 + 68); if ((con & 0x11) == 0) return false;   // solid or player clip
    int f = I(bq), c = I(bq+4);
    for (int j=0;j<c;j++){ int pp = pl + I(bs + (f+j)*12)*16; if (F(pp)*x + F(pp+4)*y + F(pp+8)*z - F(pp+12) > 0) return false; }
    return true;
  }
  bool Blocked(double x, double y, double z){
    if (Solid(x,y,z)) return true;
    foreach (var p in patches) if (x>p[0]-4 && x<p[3]+4 && y>p[1]-4 && y<p[4]+4 && z>p[2]-4 && z<p[5]+4) return true;
    return false;
  }
  bool Hurt(double x, double y, double z){ foreach (var h in hurt) if (x>h[0]-16 && x<h[3]+16 && y>h[1]-16 && y<h[4]+16 && z>h[2]-64 && z<h[5]+8) return true; return false; }
  // floor top under (x,y), searching from 'from' down to 'to'; NaN if none or if 'from' is inside a solid
  double Floor(double x, double y, double from, double to){
    if (Solid(x,y,from)) return double.NaN;
    for (double z = from-2; z >= to; z -= 2) if (Solid(x,y,z)) return z+1;
    return double.NaN;
  }
  // can a player walk (and drop) in a straight line from point a to point b?
  public bool Walk(int a, int c, out double maxDrop){
    maxDrop = 0; var A = P[a]; var B = P[c];
    double dx = B[0]-A[0], dy = B[1]-A[1]; double len = Math.Sqrt(dx*dx+dy*dy); if (len < 1) return false;
    double ux = dx/len, uy = dy/len;
    double floor = Floor(A[0], A[1], A[2]-4, A[2]-60); if (double.IsNaN(floor)) return false;
    int steps = (int)Math.Ceiling(len/8);
    for (int s=1;s<=steps;s++){
      double t = Math.Min(1.0, s*8/len); double x = A[0]+dx*t, y = A[1]+dy*t;
      double f = double.NaN;
      foreach (double side in new[]{0.0, -14.0, 14.0}) {   // the player is 30 units wide: floor under the middle and both sides
        double sx = x - uy*side, sy = y + ux*side;
        double g = Floor(sx, sy, floor+20, floor-132);
        if (double.IsNaN(g)) return false;
        if (side == 0) f = g; else if (g < f - 20) return false;   // an edge under one shoulder: too close to a drop
      }
      if (f > floor + 18) return false;   // a step too high
      if (f < floor - 2) { maxDrop = Math.Max(maxDrop, floor - f); if (floor - f > 128) return false; }
      floor = f;
      foreach (double side in new[]{0.0, -15.0, 15.0}) { double sx = x - uy*side, sy = y + ux*side;
        foreach (double h in new[]{20.0, 40.0, 62.0}) if (Blocked(sx, sy, floor+h)) return false; }   // body room: 64 tall
      if (Hurt(x, y, floor+1)) return false;
    }
    return Math.Abs(floor - (B[2]-24)) <= 24;   // arrived on the floor point b stands on
  }
  // the game's bot: walks the route in index order, takes a neighbour link only when it is >64 shorter by the route (CheckForShorterRoutes)
  double Trail(int s, int e){ int lo=Math.Min(s,e), hi=Math.Max(s,e); double d=0; for (int i=lo;i<hi;i++) d += Dist(i,i+1); return d; }
  public double Dist(int i, int j){ var A=P[i]; var B=P[j]; return Math.Sqrt((A[0]-B[0])*(A[0]-B[0])+(A[1]-B[1])*(A[1]-B[1])+(A[2]-B[2])*(A[2]-B[2])); }
  public double BotWalk(int s, int e, List<List<int>> nb){
    double walked = 0; int cur = s, guard = 0;
    while (cur != e && guard++ < 10000){
      int best = cur; double bestLen = Trail(cur, e);
      foreach (int n in nb[cur]) { if (n < 0 || n >= P.Count) continue; double l = Trail(n, e); if (l < bestLen - 64) { bestLen = l; best = n; } }
      int next = best != cur ? best : (cur < e ? cur+1 : cur-1);
      walked += Dist(cur, next); cur = next;
    }
    return walked;
  }
  // our rules' bot (Rules/src/jm_nav.c): at each point it takes the next step on the shortest way over the route and its links
  public double SmartWalk(int s, int e, List<List<int>> nb){
    int n = P.Count; var dist = new double[n]; for (int i=0;i<n;i++) dist[i] = double.MaxValue; dist[e] = 0;
    var done = new bool[n];
    var rev = new List<int>[n]; for (int i=0;i<n;i++) rev[i] = new List<int>();
    for (int i=0;i<n;i++){ if (i+1<n){ rev[i+1].Add(i); rev[i].Add(i+1); } foreach (int j in nb[i]) if (j>=0 && j<n) rev[j].Add(i); }
    for (int k=0;k<n;k++){ int u=-1; double bd=double.MaxValue; for (int i=0;i<n;i++) if (!done[i] && dist[i]<bd){ bd=dist[i]; u=i; } if (u<0) break; done[u]=true;
      foreach (int v in rev[u]) { double nd2 = dist[u] + Dist(v,u); if (nd2 < dist[v]) dist[v] = nd2; } }
    double walked = 0; int cur = s, guard = 0;
    while (cur != e && guard++ < 10000){
      int best = -1; double bl = double.MaxValue;
      var opts = new List<int>(nb[cur]); if (cur+1<n) opts.Add(cur+1); if (cur>0) opts.Add(cur-1);
      foreach (int o in opts){ if (o<0||o>=n||dist[o]>=dist[cur]) continue; double l = Dist(cur,o)+dist[o]; if (l<bl){ bl=l; best=o; } }
      if (best < 0) return double.NaN; walked += Dist(cur,best); cur = best;
    }
    return cur == e ? walked : double.NaN;
  }
  public string Run(double max, int perPoint, out string stats){
    int n = P.Count; var add = new List<int>[n]; for (int i=0;i<n;i++) add[i] = new List<int>();
    var cand = new List<Tuple<double,int,int>>();
    for (int i=0;i<n;i++) for (int j=0;j<n;j++){
      if (i==j || Math.Abs(i-j) == 1 || Nb[i].Contains(j)) continue;
      double h = Math.Sqrt((P[i][0]-P[j][0])*(P[i][0]-P[j][0])+(P[i][1]-P[j][1])*(P[i][1]-P[j][1]));
      if (h > max || h < 48) continue;
      if (Trail(i,j) < h * 1.5 + 64) continue;   // the route already goes there almost straight: no need
      cand.Add(Tuple.Create(h,i,j));
    }
    cand.Sort((x,y)=>x.Item1.CompareTo(y.Item1));
    foreach (var c in cand){ int i=c.Item2, j=c.Item3; if (Nb[i].Count + add[i].Count >= perPoint + Nb[i].Count || Nb[i].Count + add[i].Count >= 16) continue; double drop; if (Walk(i,j,out drop)) add[i].Add(j); }
    var outp = new StringBuilder(); int links = 0;
    for (int i=0;i<n;i++) foreach (int j in add[i]) { outp.Append(i).Append('>').Append(j).Append(' '); links++; }
    // how much the bots' walks shrink: every point to every other point (sampled on big maps)
    var after = new List<List<int>>(); for (int i=0;i<n;i++){ var l = new List<int>(Nb[i]); l.AddRange(add[i]); after.Add(l); }
    double sb=0, sa=0, ss=0, s0=0, worstB=0, worstA=0, worstS=0, worst0=0; int cnt=0; var rnd = new Random(1); int pairs = Math.Min(n*n, n > 300 ? 150 : 4000);
    for (int k=0;k<pairs;k++){ int s, e; if (n*n <= pairs){ s=k/n; e=k%n; } else { s=rnd.Next(n); e=rnd.Next(n); } if (s==e) continue;
      double st = Dist(s,e); if (st < 256) continue; double wb = BotWalk(s,e,Nb), wa = BotWalk(s,e,after), ws = SmartWalk(s,e,after), w0 = SmartWalk(s,e,Nb);
      if (double.IsNaN(ws) || double.IsNaN(w0)) continue; s0 += w0/st; worst0 = Math.Max(worst0, w0/st);
      sb += wb/st; sa += wa/st; ss += ws/st; worstB = Math.Max(worstB, wb/st); worstA = Math.Max(worstA, wa/st); worstS = Math.Max(worstS, ws/st); cnt++; }
    stats = string.Format(CultureInfo.InvariantCulture, "{0} points, {1} links in the route, {2} added; bot walk / straight line (average, worst): game's bot {3:0.0} {4:0.0}, + links {5:0.0} {6:0.0}, shortest way {9:0.0} {10:0.0}, + links + shortest way {7:0.0} {8:0.0}",
      n, CountLinks(), links, sb/Math.Max(1,cnt), worstB, sa/Math.Max(1,cnt), worstA, ss/Math.Max(1,cnt), worstS, s0/Math.Max(1,cnt), worst0);
    return outp.ToString().Trim();
  }
  int CountLinks(){ int c=0; foreach (var l in Nb) c += l.Count; return c; }
  public string ChainCheck(){ var sb = new StringBuilder(); for (int i=0;i+1<P.Count;i++){ double d; bool f = Walk(i,i+1,out d), r = Walk(i+1,i,out d); if (!f || !r) sb.Append(i).Append(f?"":">").Append(r?"":"<").Append(i+1).Append(' '); } return sb.ToString().Trim(); }
}
'@
$pk = [IO.Compression.ZipFile]::OpenRead((Join-Path $Base 'assets0.pk3'))
function Read-Entry($p) { $e = $pk.GetEntry($p); if (-not $e) { return $null }; $s = $e.Open(); $m = New-Object IO.MemoryStream; $s.CopyTo($m); $s.Close(); , $m.ToArray() }
try {
    foreach ($m in $Maps) {
        $bsp = Read-Entry "maps/mp/$m.bsp"; $w = Read-Entry "botroutes/mp/$m.wnt"
        if (-not $bsp -or -not $w) { Write-Output "# mp/$m : not found"; continue }
        $r = New-Object RouteLinks -ArgumentList $bsp, ([Text.Encoding]::ASCII.GetString($w))
        $stats = ''; $links = $r.Run($Max, $PerPoint, [ref]$stats)
        Write-Output "# mp/$m : $stats"
        if ($OutDir) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null; [IO.File]::WriteAllText((Join-Path $OutDir "$m.txt"), "points $($r.P.Count)`n$(($links -split ' ') -join "`n")`n", (New-Object Text.ASCIIEncoding)) }
    }
} finally { $pk.Dispose() }
