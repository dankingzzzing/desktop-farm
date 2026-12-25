#requires -Version 7.0
# One-time opt-in for the two attested, pre-receipt generations. Never deletes
# payloads, never chooses unmarked directories by name or by recent mtime alone.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{64}$')][string]$Previous,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{64}$')][string]$Current,
    [switch]$Apply
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath((Join-Path $env:APPDATA 'DesktopFarm\startup_cache'))
$marker='.desktop-farm-cache-v1.json'
$magic='desktop-farm/generated-presentation/1'
if ($Current -ceq $Previous -or $Current -cnotmatch '^[a-f0-9]{64}$' -or $Previous -cnotmatch '^[a-f0-9]{64}$') {throw 'Two distinct lowercase fingerprints required'}
function Assert-Plain([string]$Path) {
    $p=[IO.Path]::GetFullPath($Path)
    while ($p) {
        if (([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {throw "Link refused: $p"}
        $parent=[IO.Directory]::GetParent($p)
        $p=if ($parent) {$parent.FullName} else {$null}
    }
}
function Assert-Idle {
    if (@(Get-Process -ErrorAction SilentlyContinue | Where-Object ProcessName -Like 'Godot*').Count) {throw 'Godot is running. No registrations were attempted for this step.'}
}
function Get-Legacy([string]$Id,[int]$Order) {
    $path=[IO.Path]::GetFullPath((Join-Path $root $Id))
    if ([IO.Path]::GetDirectoryName($path) -cne $root) {throw 'Escaped allowed cache root'}
    Assert-Plain $path
    $files=@((Get-Item -LiteralPath $path).EnumerateFileSystemInfos())
    $entries=@(); $sums=@{}; $heads=@{}; $bins=0; $observed=[datetime]::MinValue
    foreach($f in $files) {
        Assert-Plain $f.FullName
        if ($f -isnot [IO.FileInfo]) {throw "Non-file in legacy cache: $($f.Name)"}
        if ($f.Name -ceq $marker) {continue}
        if ($f.Name -cnotmatch '^([a-f0-9]{64})\.(scn|scn\.sha256|bin)$') {throw "Foreign entry: $($f.Name)"}
        if($f.LastWriteTimeUtc -gt $observed){$observed=$f.LastWriteTimeUtc}
        $stem=$Matches[1];$type=$Matches[2]
        if ($type -ceq 'scn.sha256') {
            if ($f.Length -ne 64) {throw 'Invalid scene digest length'}
            $v=[IO.File]::ReadAllText($f.FullName)
            if ($v -cnotmatch '^[a-f0-9]{64}$') {throw 'Invalid scene digest text'}
            $sums[$stem]=$v
        } elseif ($type -ceq 'scn') {
            $in=$f.OpenRead()
            try {
                $h=[byte[]]::new(4); $in.ReadExactly($h,0,4)
                if([Text.Encoding]::ASCII.GetString($h) -cnotin @('RSRC','RSCC')) {throw 'Not a Godot binary resource'}
                $in.Position=0
                $heads[$stem]=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($in)).ToLowerInvariant()
            } finally {$in.Dispose()}
            $entries+=$f.Name
        } else {
            if($f.Length -ne 1048608){throw 'Invalid generated terrain image length'}
            $in=$f.OpenRead()
            try {
                $h=[byte[]]::new(32); $in.ReadExactly($h,0,32)
                $got=[Security.Cryptography.SHA256]::HashData($in)
                if ([Convert]::ToHexString($got) -cne [Convert]::ToHexString($h)) {throw 'Invalid terrain image checksum'}
            } finally {$in.Dispose()}
            $entries+=$f.Name; $bins++
        }
    }
    if ($bins -lt 1 -or $heads.Count -lt 6 -or $sums.Count -ne $heads.Count) {throw 'Incomplete legacy generation'}
    foreach($k in $heads.Keys){if (!$sums.ContainsKey($k) -or $sums[$k] -cne $heads[$k]){throw 'Scene checksum mismatch'}}
    foreach($zone in 'cattle','sheep','pigs','poultry','rabbits','meadow'){
        $k=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes("bedding/$zone"))).ToLowerInvariant()
        if (!$heads.ContainsKey($k)){throw 'Missing farm-specific bedding identity'}
    }
    $obj=[ordered]@{owner=$magic;fingerprint=$Id;order=$Order;entries=@($entries | Sort-Object)}
    [pscustomobject]@{Json=($obj|ConvertTo-Json -Depth 3 -Compress);Dir=$path;Seen=$observed;Count=$entries.Count}
}
Assert-Idle
Assert-Plain $root
$recognized=@(Get-ChildItem -LiteralPath $root -Force -Directory | Where-Object Name -CMatch '^[0-9a-f]{64}$')
if ($recognized.Count -ne 2 -or $Previous -cnotin $recognized.Name -or $Current -cnotin $recognized.Name) {throw 'Not exactly the two explicitly attested legacy generations. Refusing to guess.'}
$records=@((Get-Legacy $Previous 1),(Get-Legacy $Current 2))
if ($records[0].Seen -gt $records[1].Seen) {throw 'Provided order conflicts with payload write evidence'}
foreach($r in $records){
    $out=Join-Path $r.Dir $marker
    if([IO.File]::Exists($out) -and [IO.File]::ReadAllText($out) -cne $r.Json){throw 'A different ownership receipt already exists; refusing overwrite'}
}
if($Apply){
    Assert-Idle
    foreach($r in $records){
        $out=Join-Path $r.Dir $marker
        if([IO.File]::Exists($out)){continue}
        Assert-Idle
        Assert-Plain $r.Dir
        # No replacing files, no temp in C:\Windows\Temp, no scene or game data writes.
        $tmp=Join-Path $r.Dir '.desktop-farm-cache-v1.pending'
        $stream=[IO.File]::Open($tmp,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        try {$bytes=[Text.Encoding]::UTF8.GetBytes($r.Json);$stream.Write($bytes);$stream.Flush($true)}finally{$stream.Dispose()}
        [IO.File]::Move($tmp,$out,$false)
    }
}
foreach($r in $records){[pscustomobject]@{Fingerprint=[IO.Path]::GetFileName($r.Dir);VerifiedAssets=$r.Count;LatestPayloadUtc=$r.Seen;Registered=([IO.File]::Exists((Join-Path $r.Dir $marker)))}}
