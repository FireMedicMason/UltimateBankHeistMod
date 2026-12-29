# Builds dist\UltimateBankHeistMod-0.2.5-ALPHA.zip: the installer and the mod. The installer downloads VISE from GitHub.
$ErrorActionPreference = 'Stop'
$stage = Join-Path $env:TEMP "vault_drill_package_$PID"
# the built-in text is a copy of the file players edit
Copy-Item "$PSScriptRoot\scripts\lib\vault_drill_lang-en.luau" "$PSScriptRoot\scripts\lib\vault_drill_lang_default.luau" -Force
try {
    New-Item -ItemType Directory -Force "$stage\package", "$PSScriptRoot\dist" | Out-Null
    Copy-Item -Recurse -Destination "$stage\package" -Path "$PSScriptRoot\install.cmd", "$PSScriptRoot\install.ps1", "$PSScriptRoot\installer-lang.json", "$PSScriptRoot\banner.jpg", "$PSScriptRoot\scripts", "$PSScriptRoot\plugins", "$PSScriptRoot\README.md"
    Compress-Archive -Force -Path "$stage\package\*" -DestinationPath "$PSScriptRoot\dist\UltimateBankHeistMod-0.2.5-ALPHA.zip"
    "Built $PSScriptRoot\dist\UltimateBankHeistMod-0.2.5-ALPHA.zip"
} finally {
    Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
}
