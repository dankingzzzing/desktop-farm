#requires -Version 7.0
[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9_]+$')][string]$Test = 'startup_cache_retention',
    [ValidateRange(1,5)][int]$Runs = 1,
    [ValidateRange(10,3600)][int]$TimeoutSeconds = 240,
    [switch]$VerifyPlayerSave
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if ([IO.Path]::GetPathRoot($repo) -ine 'D:\') { throw 'This runner requires the local D: project; never use C: for QA.' }
$subject = "tests/$Test.gd"
if (!(Test-Path -LiteralPath (Join-Path $repo $subject) -PathType Leaf)) { throw "Unknown test: $subject" }
$engine = $env:FARM_ENGINE
if (!$engine) { $engine = (Get-Content -LiteralPath (Join-Path $repo 'tmp/godot_path.txt') -TotalCount 1).Trim() }
$engine = (Get-Item -LiteralPath $engine).FullName
$qaBase = Join-Path $repo 'tmp\qa'
$tag = [guid]::NewGuid().ToString('N')
$run = Join-Path $qaBase $tag
function Assert-Plain([string]$Path) {
    $p = [IO.Path]::GetFullPath($Path)
    while ($p) {
        if ([IO.File]::Exists($p) -or [IO.Directory]::Exists($p)) {
            if (([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "Refusing linked QA path: $p" }
        }
        $parent = [IO.Directory]::GetParent($p)
        $p = if ($parent) {$parent.FullName} else {$null}
    }
}
Assert-Plain $run
if (Test-Path -LiteralPath $run) { throw 'Run collision' }
[IO.Directory]::CreateDirectory($qaBase) | Out-Null
$ignore = Join-Path $qaBase '.gdignore'
if (!(Test-Path -LiteralPath $ignore)) { [IO.File]::WriteAllText($ignore,'') }
foreach ($part in @('reports','save','AppData\Roaming','AppData\Local','Temp')) {
    [IO.Directory]::CreateDirectory((Join-Path $run $part)) | Out-Null
}
[IO.File]::WriteAllText((Join-Path $run 'qa-owner.txt'),$tag)
function Invoke-Subject([string]$Script, [string]$Label) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $engine
    $info.WorkingDirectory = $repo
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    $envs = @{APPDATA='AppData\Roaming';LOCALAPPDATA='AppData\Local';TEMP='Temp';TMP='Temp'}
    foreach ($k in $envs.Keys) { $info.Environment[$k] = Join-Path $run $envs[$k] }
    $info.Environment['DESKTOP_FARM_QA_RUN'] = $run
    $log = Join-Path $run "reports\$Label.godot.log"
    $save = (Join-Path $run 'save').Replace('\','/')
    foreach($arg in @('--headless','--audio-driver','Dummy','--path',$repo,'--log-file',$log,'--script',"res://$Script",'--','--test',"--save-dir=$save")) {
        $info.ArgumentList.Add($arg)
    }
    $p = [Diagnostics.Process]::Start($info)
    try {
        $out = $p.StandardOutput.ReadToEndAsync(); $err = $p.StandardError.ReadToEndAsync()
        if (!$p.WaitForExit($TimeoutSeconds*1000)) { $p.Kill($true); $p.WaitForExit(); throw "$Label timed out; stopped the QA child only" }
        $o = $out.GetAwaiter().GetResult(); $e = $err.GetAwaiter().GetResult()
        [IO.File]::WriteAllText((Join-Path $run "reports\$Label.stdout.log"),$o)
        [IO.File]::WriteAllText((Join-Path $run "reports\$Label.stderr.log"),$e)
        if ($p.ExitCode -ne 0 -or $e -match '(?m)^(SCRIPT ERROR|ERROR):') {throw "$Label failed ($($p.ExitCode)): $e | $o"}
        if ($Label -eq 'paths' -and $o -notmatch '"verified":true') {throw 'Engine did not confirm isolation.'}
        Write-Output "$Label passed (pid $($p.Id)); $($o.Trim().Split([char]10)[-1].Trim())"
    } finally { $p.Dispose() }
}
function Remove-OwnedTree([string]$Target) {
    $allowed = [IO.Path]::GetFullPath($run) + [IO.Path]::DirectorySeparatorChar
    $resolved = [IO.Path]::GetFullPath($Target)
    if (!$resolved.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or [IO.File]::ReadAllText((Join-Path $run 'qa-owner.txt')) -cne $tag) { throw 'Unowned cleanup target' }
    if (!(Test-Path -LiteralPath $resolved -PathType Container)) { return }
    Assert-Plain $resolved
    $dirs = [Collections.Generic.Stack[string]]::new()
    $dirs.Push($resolved)
    while ($dirs.Count -gt 0) {
        foreach($f in ([IO.DirectoryInfo]::new($dirs.Pop())).EnumerateFileSystemInfos()) {
            if (($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { Write-Warning "Skipped linked QA tree: $resolved"; return }
            if (($f.Attributes -band [IO.FileAttributes]::Directory) -ne 0) { $dirs.Push($f.FullName) }
        }
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
function Get-PlayerSnapshot {
    $folder = Join-Path $env:APPDATA 'DesktopFarm'
    Assert-Plain $folder
    foreach ($name in @('farm.json','farm.backup.json','single-debug-slot')) {
        $f = Join-Path $folder $name
        if (![IO.File]::Exists($f)) { [pscustomobject][ordered]@{name=$name;exists=$false}; continue }
        Assert-Plain $f
        $i=Get-Item -LiteralPath $f
        $h=[IO.File]::Open($f,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
        try { $digest=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($h)) } finally { $h.Dispose() }
        [pscustomobject][ordered]@{name=$name;exists=$true;bytes=$i.Length;writeUtc=$i.LastWriteTimeUtc.ToString('o');sha256=$digest}
    }
}
$before = if ($VerifyPlayerSave) { @(Get-PlayerSnapshot) }
$startedUtc = [DateTime]::UtcNow.ToString('o')
Write-Output "QA run: $run"
try {
    Invoke-Subject 'tests/qa_path_probe.gd' 'paths'
    for($n=1;$n -le $Runs;$n++){ Invoke-Subject $subject "$Test-$n" }
} finally {
    # Closed list inside THIS fresh run only. Logs, saves, screenshots, and reports stay.
    foreach ($rel in @('AppData\Roaming\DesktopFarm\startup_cache','AppData\Roaming\DesktopFarm\shader_cache','AppData\Roaming\DesktopFarm\vulkan','Temp')) {
        Remove-OwnedTree (Join-Path $run $rel)
    }
    if ($VerifyPlayerSave) {
        $after=@(Get-PlayerSnapshot)
        $same=(ConvertTo-Json -InputObject $before -Compress) -ceq (ConvertTo-Json -InputObject $after -Compress)
        $guard=[ordered]@{startedUtc=$startedUtc;endedUtc=[DateTime]::UtcNow.ToString('o');unchanged=$same;before=$before;after=$after}
        [IO.File]::WriteAllText((Join-Path $run 'reports\player-save-guard.json'),($guard | ConvertTo-Json -Depth 4))
        if (!$same) { throw 'Player files changed during QA, possibly from independent play. No files were restored.' }
        Write-Output 'Player save, recovery copy and single-slot marker unchanged (existence, SHA-256, bytes, write UTC).'
    }
}
