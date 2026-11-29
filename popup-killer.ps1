#requires -Version 5.1
<#
  弹窗广告拦截器 v2 · popup-killer.ps1
    .\popup-killer.ps1 -Learn            60 秒内出现的窗口（写规则用）
    .\popup-killer.ps1 -Once -DryRun     只跑一遍，只报不关
    .\popup-killer.ps1                   常驻，每 2 秒扫一次
#>
param(
  [switch]$Learn,
  [switch]$DryRun,
  [switch]$Once,
  [switch]$AutoUnknown,
  [switch]$WatchNew,
  [switch]$AutoPreview,
  [switch]$Pick,
  [int]$PickSeconds = 5,
  [int]$Interval = 2,
  [string]$RuleFile = (Join-Path $PSScriptRoot 'rules.txt'),
  [string]$LogFile = (Join-Path $PSScriptRoot 'popup-killer.log')
)

$ErrorActionPreference = 'Continue'

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class WinScan {
  public struct Info {
    public IntPtr Hwnd;
    public string Title;
    public string Class;
    public int Pid;
    public int W;
    public int H;
  }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
  [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }

  static List<Info> buf;

  static bool Callback(IntPtr h, IntPtr l) {
    if (!IsWindowVisible(h)) return true;
    if (GetWindow(h, 4) != IntPtr.Zero) return true;
    if (GetWindowTextLength(h) == 0) return true;
    var sb = new StringBuilder(512);
    GetWindowTextW(h, sb, 512);
    var cls = new StringBuilder(256);
    GetClassNameW(h, cls, 256);
    uint pid;
    GetWindowThreadProcessId(h, out pid);
    RECT r;
    GetWindowRect(h, out r);
    Info i = new Info();
    i.Hwnd = h;
    i.Title = sb.ToString();
    i.Class = cls.ToString();
    i.Pid = (int)pid;
    i.W = r.R - r.L;
    i.H = r.B - r.T;
    buf.Add(i);
    return true;
  }

  public static Info[] Scan() {
    buf = new List<Info>();
    EnumWindows(Callback, IntPtr.Zero);
    return buf.ToArray();
  }
}
'@

$protected = @('explorer','dwm','shellexperiencehost','startmenuexperiencehost','searchhost',
  'textinputhost','powershell','pwsh','cmd','windowsterminal','conhost','code','devenv',
  'taskmgr','chrome','msedge','firefox','electron','deepseek harness','node','python')

function Read-Rules {
  $r = @{ title = @(); cls = @(); proc = @() }
  if (-not (Test-Path $RuleFile)) { return $r }
  foreach ($line in Get-Content $RuleFile -Encoding UTF8) {
    $t = $line.Trim().TrimStart([char]0xFEFF)
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    if ($t -match '^(?i)title:(.+)$') { $r.title += $matches[1].Trim(); continue }
    if ($t -match '^(?i)class:(.+)$') { $r.cls += $matches[1].Trim(); continue }
    if ($t -match '^(?i)proc:(.+)$')  { $r.proc += ($matches[1].Trim() -replace '\.exe$','').ToLower(); continue }
  }
  return $r
}

function Write-Log($msg) {
  $line = '[' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + '] ' + $msg
  if (-not $DryRun) { Add-Content -Path $LogFile -Value $line -Encoding UTF8 }
  Write-Output $line
}

function Get-Windows {
  $raw = [WinScan]::Scan()
  $ids = @($raw | ForEach-Object { $_.Pid } | Sort-Object -Unique)
  $names = @{}
  foreach ($p in (Get-Process -Id $ids -ErrorAction SilentlyContinue)) { $names[$p.Id] = $p.ProcessName }
  $out = @()
  foreach ($w in $raw) {
    $pn = ''
    if ($names.ContainsKey($w.Pid)) { $pn = $names[$w.Pid] }
    $out += [pscustomobject]@{
      Hwnd = $w.Hwnd; Title = $w.Title; Class = $w.Class; Proc = $pn; Pid = $w.Pid; W = $w.W; H = $w.H
    }
  }
  return $out
}

# 火绒式「抓窗口加规则」：几秒后抓前台窗口，把类名/进程写进 rules.txt
if ($Pick) {
  Add-Type -Namespace P -Name FG -MemberDefinition '[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();' -ErrorAction SilentlyContinue
  Write-Output "请把要拦的弹窗切到前台，$PickSeconds 秒后自动抓取..."
  Start-Sleep -Seconds $PickSeconds
  $h = [P.FG]::GetForegroundWindow()
  $title = ''
  $cls = ''
  $procName = ''
  $wins = Get-Windows
  foreach ($w in $wins) { if ($w.Hwnd -eq $h) { $title = $w.Title; $cls = $w.Class; $procName = $w.Proc } }
  if (-not $cls) { Write-Output '没抓到窗口（可能被挡住了），再试一次'; exit 1 }
  $line = "# 由 -Pick 生成：" + $title + "
class:" + $cls + "
"
  Add-Content -Path $RuleFile -Value $line -Encoding UTF8
  Write-Output ("已写入规则：class:" + $cls + "  （进程 " + $procName + "，标题 " + $title + "）")
  exit 0
}

# 学习模式 2：只记录"后来新冒出来的小窗口"，不关；用来攒候选规则
if ($WatchNew) {
  $cand = Join-Path $PSScriptRoot 'candidates.txt'
  $seen = @{}
  Write-Output '学习模式：新出现的小窗口会被记录到 candidates.txt（不会关闭任何东西）'
  while ($true) {
    foreach ($w in Get-Windows) {
      if ($baseline -and $baseline.ContainsKey($w.Hwnd.ToString())) { continue }
      if ($w.Proc -and ($protected -contains $w.Proc.ToLower())) { continue }
      $area = $w.W * $w.H
      if ($area -lt 20000 -or $area -gt 700000) { continue }
      $key = "$($w.Proc)|$($w.Class)"
      if ($seen.ContainsKey($key)) { continue }
      $seen[$key] = 1
      $line = "proc=" + $w.Proc + " class=" + $w.Class + " size=" + $w.W + "x" + $w.H + " title=" + $w.Title
      Write-Output ('候选: ' + $line)
      Add-Content -Path $cand -Value $line -Encoding UTF8
    }
    Start-Sleep -Milliseconds 800
  }
}

if ($Learn) {
  Write-Output '学习模式：60 秒内出现的窗口，挑出广告那个，抄下进程名和标题'
  $seen = @{}
  $end = (Get-Date).AddSeconds(60)
  while ((Get-Date) -lt $end) {
    foreach ($w in Get-Windows) {
      $key = "$($w.Proc)|$($w.Class)|$($w.Title)"
      if ($seen.ContainsKey($key)) { continue }
      $seen[$key] = 1
      '{0,-22} {1,-28} {2,5}x{3,-5} {4}' -f $w.Proc, $w.Class, $w.W, $w.H, $w.Title
    }
    Start-Sleep -Milliseconds 500
  }
  exit 0
}

$baseline = @{}
foreach ($b in (Get-Windows)) { $baseline[$b.Hwnd.ToString()] = 1 }

$rs = Read-Rules
Write-Output ("规则：title {0} 条 / class {1} 条 / proc {2} 条" -f $rs.title.Count, $rs.cls.Count, $rs.proc.Count)

$handled = @{}
while ($true) {
  foreach ($w in Get-Windows) {
    if ($w.Proc -and ($protected -contains $w.Proc.ToLower())) { continue }

    $hit = $null
    foreach ($p in $rs.title) { if ([regex]::IsMatch($w.Title, $p, 'IgnoreCase')) { $hit = 'title'; break } }
    if (-not $hit) { foreach ($c in $rs.cls) { if ($w.Class -ieq $c) { $hit = 'class'; break } } }
    if (-not $hit) { foreach ($p in $rs.proc) { if ($w.Proc -and $w.Proc.ToLower() -eq $p) { $hit = 'proc'; break } } }
    if (-not $hit -and $AutoUnknown) {
      # 保守版：只关「启动后才出现 + 尺寸像弹窗 + 没有系统菜单 + 不是主窗口」的窗
      $isNew = (-not $baseline) -or (-not $baseline.ContainsKey($w.Hwnd.ToString()))
      $mainH = 0
      try { $mainH = [int64](Get-Process -Id $w.Pid -ErrorAction Stop).MainWindowHandle } catch {}
      $area = $w.W * $w.H
      $noMenu = $false
      try { $noMenu = (([Win32Style]::GetWindowLong($w.Hwnd, -16) -band 0x00080000) -eq 0) } catch {}
      if ($isNew -and $mainH -ne 0 -and [int64]$w.Hwnd -ne $mainH -and $noMenu -and
          $w.W -ge 160 -and $w.H -ge 90 -and $w.W -le 900 -and $w.H -le 700 -and
          $area -ge 20000 -and $area -le 450000) {
        $hit = 'auto'
      }
    }
    if (-not $hit) { continue }

    $key = $w.Hwnd.ToString()
    if ($handled.ContainsKey($key) -and ((Get-Date) - $handled[$key]).TotalSeconds -lt 30) { continue }
    $handled[$key] = Get-Date

    $desc = "HIT=$hit proc=$($w.Proc) class=$($w.Class) $($w.W)x$($w.H) title=$($w.Title)"
    if ($DryRun -or ($AutoPreview -and $hit -eq 'auto')) { Write-Log "DRY $desc"; continue }

    if ($hit -eq 'proc' -and $w.Proc) {
      $p = Get-Process -Name $w.Proc -ErrorAction SilentlyContinue | Select-Object -First 1
      if ($p) { try { $p.CloseMainWindow() | Out-Null } catch {} }
    }
    [void][WinScan]::PostMessage($w.Hwnd, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
    Write-Log "CLOSE $desc"
  }

  if ($Once) { break }
  Start-Sleep -Seconds $Interval
}
