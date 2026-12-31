param([Parameter(Mandatory)][string]$Workspace,[switch]$Watch,[switch]$All,[switch]$Test,[switch]$SyncOnly)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $Workspace).Path
$core=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\core\Shared')).Path
. "$root\scripts\Common.ps1"
$modules=@('QuickLook.Plugin.PagViewer','QuickLook.Plugin.SvgaViewer','QuickLook.Plugin.AlphaVideoViewer','QuickLook.Plugin.GalaceanEffectsViewer')
function Get-MotionStamp {
    $files=foreach($name in ($modules + 'QuickLook.Plugin.MotionViewer')){
        Get-ChildItem "$root\$name\*" -File -Include *.cs,*.csproj,*.config,*.targets
        foreach($dir in 'Resources\Web','Probing','Native'){
            if(Test-Path "$root\$name\$dir"){Get-ChildItem "$root\$name\$dir" -Recurse -File}
        }
    }
    $files+=Get-ChildItem $core -File -Recurse
    ($files | ForEach-Object { $_.FullName + $_.LastWriteTimeUtc.Ticks }) -join '|'
}
function Build-Motion {
    foreach($name in ($modules + 'QuickLook.Plugin.MotionViewer')){
        if(!(Test-Path -LiteralPath "$root\$name\.git")){throw "Missing repository: $name"}
        if((Get-CurrentBranch $name) -ne 'master'){throw "Expected master for $name"}
    }
    python "$root\scripts\sync-motion-core.py" --apply
    if($LASTEXITCODE){throw 'Core sync failed'}
    python "$root\scripts\sync-motion-modules.py" --apply
    if($LASTEXITCODE){throw 'Module sync failed'}
    if($SyncOnly){return}
    foreach($name in ($modules + 'QuickLook.Plugin.MotionViewer')){
        if(!$All -and !$Test -and $name -ne 'QuickLook.Plugin.MotionViewer'){continue}
        Push-Location "$root\$name"
        try {
            powershell -ExecutionPolicy Bypass -File Scripts/build.ps1 -SkipVersion
            if($LASTEXITCODE){throw "Build failed for $name"}
        } finally { Pop-Location }
    }
    if($Test){
        powershell -ExecutionPolicy Bypass -File "$PSScriptRoot\test-motion.ps1" -Workspace $root -Suite Full
        if($LASTEXITCODE){throw 'Motion regression failed'}
    }
}
$previous=''
do {
    $stamp=Get-MotionStamp
    if($stamp -ne $previous){
        $previous=$stamp
        try { Build-Motion } catch { if(!$Watch){throw}; Write-Warning $_ }
    }
    if($Watch){Start-Sleep -Seconds 2}
} while($Watch)
