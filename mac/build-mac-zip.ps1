$ErrorActionPreference = 'Stop'

$macDir = $PSScriptRoot
$projDir = Split-Path $macDir -Parent
$appDir = (Get-ChildItem -LiteralPath $macDir -Directory | Where-Object { $_.Name -like '*.app' } | Select-Object -First 1).FullName
if (-not $appDir) { throw 'No .app bundle found in mac folder.' }

$appName = Split-Path $appDir -Leaf
$zipPath = Join-Path $projDir (($appName -replace '\.app$', '') + '-mac.zip')

Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression

if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }

# zip 里的 unix 权限位：保留可执行位，macOS 解压后 .app 才能直接双击
function ConvertTo-ExternalAttributes {
    param([int]$Mode)
    $v = [int64]$Mode -shl 16
    if ($v -gt [int]::MaxValue) { $v -= 4294967296 }
    return [int]$v
}
$modeDir = ConvertTo-ExternalAttributes 0x41ED      # 040755
$modeFile = ConvertTo-ExternalAttributes 0x81A4     # 0100644
$modeExe = ConvertTo-ExternalAttributes 0x81ED      # 0100755

$base = Split-Path $appDir -Parent
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    $dirs = @($appDir) + @(Get-ChildItem -LiteralPath $appDir -Recurse -Directory | ForEach-Object { $_.FullName })
    foreach ($d in $dirs) {
        $rel = $d.Substring($base.Length + 1).Replace('\', '/') + '/'
        $entry = $zip.CreateEntry($rel)
        $entry.ExternalAttributes = $modeDir
    }

    foreach ($f in Get-ChildItem -LiteralPath $appDir -Recurse -File) {
        $rel = $f.FullName.Substring($base.Length + 1).Replace('\', '/')
        $entry = $zip.CreateEntry($rel, [System.IO.Compression.CompressionLevel]::Optimal)
        if ($rel -like '*/Contents/MacOS/*') { $entry.ExternalAttributes = $modeExe } else { $entry.ExternalAttributes = $modeFile }
        $out = $entry.Open()
        $in = [System.IO.File]::OpenRead($f.FullName)
        $in.CopyTo($out)
        $in.Dispose()
        $out.Dispose()
    }

    # 兜底文件：如果 .app 因安全策略打不开，可以双击这个 .command 达到同样效果
    $src = Join-Path $appDir 'Contents/MacOS/timer'
    $entry = $zip.CreateEntry('backup-run.command', [System.IO.Compression.CompressionLevel]::Optimal)
    $entry.ExternalAttributes = $modeExe
    $out = $entry.Open()
    $in = [System.IO.File]::OpenRead($src)
    $in.CopyTo($out)
    $in.Dispose()
    $out.Dispose()
}
finally {
    $zip.Dispose()
}

'Built: {0} ({1:N0} KB)' -f $zipPath, ((Get-Item -LiteralPath $zipPath).Length / 1KB)
$check = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
foreach ($e in $check.Entries) {
    $u = [int64]$e.ExternalAttributes
    if ($u -lt 0) { $u += 4294967296 }
    '  {0,-45} mode={1:X4}' -f $e.FullName, (($u -shr 16) -band 0xFFFF)
}
$check.Dispose()
