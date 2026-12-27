# Builds dist\UltimateBankHeistMod-0.2.4-ALPHA.zip: the installer, the mod and the official VISE runner bundle.
param([string]$ViseZip = "$env:USERPROFILE\Downloads\VISE-Runner-Bundle-1.1.0-windows-x64.zip")
$ErrorActionPreference = 'Stop'
$stage = Join-Path $env:TEMP "vault_drill_package_$PID"
# the built-in text is a copy of the file players edit
Copy-Item "$PSScriptRoot\scripts\lib\vault_drill_lang-en.luau" "$PSScriptRoot\scripts\lib\vault_drill_lang_default.luau" -Force
try {
    Expand-Archive -LiteralPath $ViseZip -DestinationPath "$stage\unzipped"
    New-Item -ItemType Directory -Force "$stage\package", "$PSScriptRoot\dist" | Out-Null
    Move-Item "$stage\unzipped\VISE-Runner-Bundle-*" "$stage\package\vise"
    Copy-Item -Recurse -Destination "$stage\package" -Path "$PSScriptRoot\install.cmd", "$PSScriptRoot\install.ps1", "$PSScriptRoot\installer-lang.json", "$PSScriptRoot\banner.jpg", "$PSScriptRoot\scripts", "$PSScriptRoot\README.md"
    Compress-Archive -Force -Path "$stage\package\*" -DestinationPath "$PSScriptRoot\dist\UltimateBankHeistMod-0.2.4-ALPHA.zip"
    "Built $PSScriptRoot\dist\UltimateBankHeistMod-0.2.4-ALPHA.zip"
} finally {
    Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
}
