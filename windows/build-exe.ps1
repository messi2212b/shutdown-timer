$ErrorActionPreference = 'Stop'

$buildDir = $PSScriptRoot
$projDir = Split-Path $buildDir -Parent
$script = Join-Path $buildDir 'shutdown_timer.ps1'
$outExe = Join-Path $projDir ((Split-Path $projDir -Leaf) + '.exe')

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path $csc)) { throw 'csc.exe not found (.NET Framework 4.x required).' }

& $csc /nologo /target:winexe /optimize+ "/out:$outExe" "/resource:$script,$([System.IO.Path]::GetFileName($script))" /r:System.Windows.Forms.dll (Join-Path $buildDir 'Launcher.cs')
if ($LASTEXITCODE -ne 0) { throw "csc failed with exit code $LASTEXITCODE" }

'Built: {0} ({1:N0} KB)' -f $outExe, ((Get-Item $outExe).Length / 1KB)
