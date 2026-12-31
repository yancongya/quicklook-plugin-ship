[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Workspace,
    [ValidateSet('Check','Full','Inspector','Landing','Offline','Performance','Host')][string]$Suite='Check',
    [switch]$RestartForTest
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $Workspace).Path
function Invoke-MotionCheck([string]$ScriptName, [string[]]$Options=@()){
    $path=Join-Path $root "scripts\$ScriptName"
    if(!(Test-Path -LiteralPath $path)){throw "Missing test: $path"}
    if($path.EndsWith('.py')){
        python -X utf8 $path @Options
    }else{
        powershell -NoProfile -STA -ExecutionPolicy Bypass -File $path @Options
    }
    if($LASTEXITCODE){throw "$ScriptName failed ($LASTEXITCODE)"}
}
switch($Suite){
    'Check' {
        Invoke-MotionCheck 'sync-motion-core.py'
        Invoke-MotionCheck 'sync-motion-modules.py'
        Invoke-MotionCheck 'test-motion-packages.py'
        Invoke-MotionCheck 'test-motion-detection.ps1'
    }
    'Full' { Invoke-MotionCheck 'test-motion.ps1' }
    'Inspector' { Invoke-MotionCheck 'test-motion-inspector.ps1' }
    'Landing' { Invoke-MotionCheck 'test-motion-landing.py' }
    'Performance' { Invoke-MotionCheck 'measure-motion.ps1' }
    'Offline' { Invoke-MotionCheck 'test-motion-offline.ps1' }
    'Host' {
        if(!$RestartForTest){throw 'Host testing requires explicit -RestartForTest approval.'}
        Invoke-MotionCheck 'test-motion-host.ps1' @('-RestartForTest')
    }
}
