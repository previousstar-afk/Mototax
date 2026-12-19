# Uygulamanin telefonda gorunen adini "MotoCall" yapar.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

$manifest = Join-Path $root 'android\app\src\main\AndroidManifest.xml'
$m = [IO.File]::ReadAllText($manifest)
$m = $m -replace 'android:label="[^"]*"', 'android:label="MotoCall"'
[IO.File]::WriteAllText($manifest, $m, $utf8)

$plist = Join-Path $root 'ios\Runner\Info.plist'
$p = [IO.File]::ReadAllText($plist)
$p = $p -replace '(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)', '${1}MotoCall${2}'
$p = $p -replace '(<key>CFBundleName</key>\s*<string>)[^<]*(</string>)', '${1}MotoCall${2}'
[IO.File]::WriteAllText($plist, $p, $utf8)

Write-Host 'Uygulama adi MotoCall olarak ayarlandi.'
