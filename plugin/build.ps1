# Builds plugins\vault_drill_heat.asi and checks it against fake police records.
$ErrorActionPreference = 'Stop'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Visual Studio 2022 with C++ was not found' }
$out = Join-Path (Split-Path $PSScriptRoot) 'plugins'
$work = Join-Path $env:TEMP "vault_drill_heat_$PID"
New-Item -ItemType Directory -Force $out, "$work\obj", "$work\runner" | Out-Null
try {
    $flags = '/nologo /std:c++17 /O2 /EHsc /W3 /MT'
    $steps = @(
        "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul",
        "cl $flags /LD `"$PSScriptRoot\heat.cpp`" /Fo`"$work\obj\\`" /Fe`"$out\vault_drill_heat.asi`" /link /IMPLIB:`"$work\obj\heat.lib`"",
        "cl $flags `"$PSScriptRoot\test.cpp`" /Fo`"$work\obj\\`" /Fe`"$work\test.exe`"",
        "`"$work\test.exe`" `"$work\runner`" `"$out\vault_drill_heat.asi`""
    ) -join ' && '
    Set-Content -Encoding ascii "$work\build.cmd" "@echo off`r`n$steps"
    & cmd /c "$work\build.cmd"
    if ($LASTEXITCODE) { throw "build or test failed ($LASTEXITCODE)" }
} finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
