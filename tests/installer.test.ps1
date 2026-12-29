# Self-check for install.ps1 against fake runner folders: powershell -File tests\installer.test.ps1
. (Join-Path $PSScriptRoot '..\install.ps1') -NoGui

function Assert-That($Condition, [string]$What) { if (-not $Condition) { throw "FAIL: $What" } }

$root = Join-Path $env:TEMP "vault_drill_test_$PID"
$runner = Join-Path $root 'Games\Some Game\Vodka'
try {
    foreach ($file in 'plugins\vise-luau.asi', 'scripts\lib\menu_bridge.luau', 'scripts\lib\ui_kit_draw.luau') {
        New-Item -ItemType File -Force -Path (Join-Path $runner $file) | Out-Null
    }
    Assert-That ((@(Find-Runners $root) -join ';') -eq $runner) 'runner not found'
    Assert-That ((Get-ModState $runner) -eq 'Missing') 'state before install'

    Assert-That (-not (Install-Mod $runner)) 'first install made a backup'
    Assert-That ((Get-ModState $runner) -eq 'Current') 'state after install'
    Assert-That (Test-Path (Join-Path $runner 'scripts\lib\vault_drill_ring.png')) 'ring picture missing'
    Assert-That (Test-Path (Join-Path $runner 'scripts\lib\vault_drill_arc.png')) 'arc picture missing'
    Assert-That (Test-Path (Join-Path $runner 'plugins\vault_drill_heat.asi')) 'heat plugin missing'

    Set-Content (Join-Path $runner 'scripts\lib\vault_drill_config.luau') 'edited by the player'
    Assert-That ((Get-ModState $runner) -eq 'Outdated') 'change not detected'
    $backup = Install-Mod $runner
    Assert-That ((Get-Content (Join-Path $backup 'vault_drill_config.luau')) -eq 'edited by the player') 'edit not backed up'
    Assert-That ((Get-ModState $runner) -eq 'Current') 'state after update'

    $lib = Join-Path $runner 'scripts\lib'
    Set-Content "$lib\vault_drill_lang-fr.luau" 'my french'
    Install-Mod $runner | Out-Null
    Assert-That ((Get-Content "$lib\vault_drill_lang-fr.luau") -eq 'my french') 'edited language file replaced'

    # the mod starts in the installer's language, and every language has every line of the window
    Install-Mod $runner 'fr' | Out-Null
    Assert-That ((Get-Content "$lib\vault_drill_install.luau") -eq 'return "fr"') 'installer language not passed on'
    Assert-That ((Get-ModState $runner) -eq 'Current') 'state after choosing a language'
    $keys = $Strings.en.PSObject.Properties.Name
    foreach ($code in $Codes) {
        foreach ($key in $keys) {
            $marks = { param($s) ([regex]::Matches($s, '\{\d\}') | ForEach-Object { $_.Value } | Sort-Object) -join '' }
            Assert-That ($Strings.$code.$key) "installer: $code lacks $key"
            Assert-That ((& $marks $Strings.$code.$key) -eq (& $marks $Strings.en.$key)) "installer: $code.$key placeholders"
        }
    }
    $script:Lang = 'ge'
    Assert-That ((Get-Text 'ready' 'X') -eq 'Bereit: X') 'installer text not translated'
    $script:Lang = 'en'

    # the single language file of older versions: edited moves to lang-en, untouched is dropped
    Remove-Item "$lib\vault_drill_lang-en.luau"
    Set-Content "$lib\vault_drill_lang.luau" 'my words'
    Install-Mod $runner | Out-Null
    Assert-That ((Get-Content "$lib\vault_drill_lang-en.luau") -eq 'my words' -and -not (Test-Path "$lib\vault_drill_lang.luau")) 'old language edits lost'
    Remove-Item "$lib\vault_drill_lang-en.luau"
    Copy-Item "$lib\vault_drill_lang_default.luau" "$lib\vault_drill_lang.luau"
    Install-Mod $runner | Out-Null
    Assert-That ((Get-ModState $runner) -eq 'Current' -and -not (Test-Path "$lib\vault_drill_lang.luau")) 'untouched old language file kept'

    New-Item -ItemType Directory -Force (Join-Path $runner 'scripts\.disabled') | Out-Null
    Move-Item (Join-Path $runner 'scripts\vault_drill.luau') (Join-Path $runner 'scripts\.disabled')
    Install-Mod $runner | Out-Null
    Assert-That (-not (Test-Path (Join-Path $runner 'scripts\vault_drill.luau'))) 'disabled mod was re-enabled'

    # no VISE: found by the runner program, and VISE's installer is run for it
    $bare = Join-Path $root 'Other (x86) & co\Runner'
    New-Item -ItemType File -Force -Path (Join-Path $bare 'vodka.exe') | Out-Null
    $ViseDir = Join-Path $root 'package & files\vise'
    New-Item -ItemType Directory -Force $ViseDir | Out-Null
    Set-Content -Encoding ascii (Join-Path $ViseDir 'Install-VISE.cmd') @'
@echo off
rem a bad argument must not make folders at the top of the drive
if "%~2"=="" exit /b 1
if "%~1"=="/uninstall" (del "%~2\plugins\vise-luau.asi" & exit /b 0)
mkdir "%~2\plugins" "%~2\scripts\lib"
type nul > "%~2\plugins\vise-luau.asi"
type nul > "%~2\scripts\lib\menu_bridge.luau"
type nul > "%~2\scripts\lib\ui_kit_draw.luau"
'@
    Set-Content -Encoding ascii (Join-Path $ViseDir 'Install-VISE.ps1') '$RUNNER_PATTERNS = @(''vodka*.exe'')'
    $script:RunnerNames = $null
    Assert-That (Test-Runner $bare) 'runner without VISE not recognised'
    New-Item -ItemType File -Force -Path (Join-Path $root 'Vendor\vodkaService.exe') | Out-Null
    Assert-That (-not (Test-Runner (Join-Path $root 'Vendor'))) 'a service program counted as a runner'
    # Office's CNFNOT32.EXE fits a runner name pattern; any Microsoft program stands in for it here
    New-Item -ItemType Directory -Force (Join-Path $root 'Office') | Out-Null
    Copy-Item $env:ComSpec (Join-Path $root 'Office\vodkanot32.exe')
    Assert-That (-not (Test-Runner (Join-Path $root 'Office'))) 'a Microsoft program counted as a runner'
    Assert-That (@(Get-Problems $bare).Count -eq 1) 'missing VISE not reported'
    Invoke-Vise $bare 'install'
    Install-Mod $bare | Out-Null
    Assert-That ((Get-ModState $bare) -eq 'Current') 'install with VISE'

    Set-Content (Join-Path $bare 'scripts\lib\vault_drill_config.luau') 'edited by the player'
    New-Item -ItemType File -Force (Join-Path $bare 'scripts\other_mod.luau'), (Join-Path $bare 'scripts\.data\vault_drill.json') | Out-Null
    Invoke-Vise $bare 'uninstall'
    $backup = Uninstall-Mod $bare
    Assert-That (-not (Test-Vise $bare)) 'VISE not removed'
    Assert-That ((Get-ModState $bare) -eq 'Missing') 'mod not removed'
    Assert-That (-not (Test-Path (Join-Path $bare 'plugins\vault_drill_heat.asi'))) 'heat plugin not removed'
    Assert-That (Test-Path (Join-Path $backup 'vault_drill_config.luau')) 'edit lost on uninstall'
    Assert-That (Test-Path (Join-Path $bare 'scripts\other_mod.luau')) 'another mod was removed'
    Assert-That (Test-Path (Join-Path $bare 'scripts\.data\vault_drill.json')) 'settings were removed'

    $script:Latest = [pscustomobject]@{ Version = [version]'0.9.9' }
    Set-Content (Join-Path $ViseDir 'vise-bundle.json') '{"version":"0.9.9"}'
    Set-Content (Join-Path $runner 'vise-bundle.json') '{"version":"0.9.8"}'
    Assert-That (Test-ViseOlder $runner) 'older VISE not offered an update'
    Assert-That (-not (Get-Problems $runner)) '0.9.8 refused'
    Set-Content (Join-Path $runner 'vise-bundle.json') '{"version":"0.9.9"}'
    Assert-That (-not (Test-ViseOlder $runner)) 'same VISE offered again'

    # switched-off VISE files are deleted and new ones take their place, switched on
    $off = Join-Path $runner 'plugins\.disabled'
    New-Item -ItemType Directory -Force $off, (Join-Path $ViseDir 'plugins\.disabled') | Out-Null
    Set-Content (Join-Path $ViseDir 'plugins\vise-menu.asi') 'new'
    Set-Content (Join-Path $ViseDir 'plugins\.disabled\vise-console.asi') 'new'
    Set-Content (Join-Path $off 'vise-menu.asi') 'old'
    Set-Content (Join-Path $off 'vise-console.asi') 'shipped off'
    Set-Content (Join-Path $off 'mine.asi') 'the player''s own'
    # before a download the folder's own list tells which plugins are VISE's
    $downloaded = $ViseDir
    $ViseDir = $null
    Set-Content (Join-Path $runner 'vise-bundle.json') '{"version":"0.9.9","bundled_plugins":["plugins/vise-menu.asi"]}'
    Assert-That ((@(Get-SwitchedOff $runner) -join ';') -eq 'vise-menu.asi') 'switched-off plugin not seen before download'
    $ViseDir = $downloaded
    Assert-That (@(Get-DisabledVise $runner).Count -eq 1) 'wrong switched-off files found'
    Invoke-Vise $runner 'install'
    Assert-That (-not (Test-Path (Join-Path $off 'vise-menu.asi*'))) 'switched-off copy kept'
    Assert-That ((Get-Content (Join-Path $runner 'plugins\vise-menu.asi')) -eq 'new') 'new file not put in place'
    Assert-That ((Test-Path (Join-Path $off 'mine.asi')) -and (Test-Path (Join-Path $off 'vise-console.asi'))) 'touched files it should not'
    # a failed VISE install puts the copy back
    Set-Content (Join-Path $off 'vise-menu.asi') 'old'
    Set-Content -Encoding ascii (Join-Path $ViseDir 'Install-VISE.cmd') 'exit /b 1'
    try { Invoke-Vise $runner 'install' } catch { }
    Assert-That ((Get-Content (Join-Path $off 'vise-menu.asi')) -eq 'old') 'copy lost on a failed install'
    Remove-Item (Join-Path $runner 'plugins\vise-menu.asi'), (Join-Path $off '*')

    Assert-That ((Get-ViseMenu $runner) -eq 'vise') 'menu without Kerosene'
    $asi = Join-Path $runner 'plugins\Kerosene.asi'
    Set-Content $asi 'kerosene'
    Assert-That ((Get-ViseMenu $runner) -eq 'vise') 'own Kerosene would be replaced'
    Set-Content (Join-Path $runner '.vise-install-manifest.json') ('{"plugins/Kerosene.asi":"' + (Get-FileHash $asi).Hash.ToLower() + '"}')
    Assert-That ((Get-ViseMenu $runner) -eq 'kerosene') 'VISE-installed Kerosene would be switched off'

    Remove-Item (Join-Path $runner 'scripts\lib\menu_bridge.luau')
    $refused = $false
    try { Install-Mod $runner | Out-Null } catch { $refused = $true }
    Assert-That $refused 'installed without VISE files'
    # "delete plugins and scripts": both folders go, the rest of the runner stays
    function Remove-Folder([string]$Path) { Remove-Item -LiteralPath $Path -Recurse -Force } # keeps the real Recycle Bin clean
    New-Item -ItemType File -Force (Join-Path $runner 'mods\keep.txt'), (Join-Path $runner 'vodka.exe') | Out-Null
    Remove-PluginsAndScripts $runner
    Assert-That (-not (Test-Path (Join-Path $runner 'plugins')) -and -not (Test-Path (Join-Path $runner 'scripts'))) 'plugins and scripts not deleted'
    Assert-That ((Test-Path (Join-Path $runner 'mods\keep.txt')) -and (Test-Path (Join-Path $runner 'vodka.exe'))) 'deleted too much'
    # GitHub, faked: the newest release is read, and its download is only used when the checksum matches
    $source = Join-Path $root 'release\VISE-Runner-Bundle-2.0.0-windows-x64'
    New-Item -ItemType Directory -Force $source | Out-Null
    Set-Content (Join-Path $source 'Install-VISE.cmd') 'exit /b 0'
    $script:fakeZip = Join-Path $root 'release.zip'
    Compress-Archive -Path $source -DestinationPath $script:fakeZip
    function Invoke-RestMethod {
        [pscustomobject]@{ tag_name = 'v2.0.0'; assets = @(
            [pscustomobject]@{ name = 'VISE-Developer-SDK-2.0.0-windows-x64.zip'; browser_download_url = 'sdk'; digest = 'sha256:00' }
            [pscustomobject]@{ name = 'VISE-Runner-Bundle-2.0.0-windows-x64.zip'; browser_download_url = 'bundle'; digest = "sha256:$((Get-FileHash $script:fakeZip).Hash.ToLower())" }) }
    }
    function Invoke-WebRequest($Uri, $OutFile, $TimeoutSec, [switch]$UseBasicParsing) { Copy-Item $script:fakeZip $OutFile }
    $script:Latest = Get-LatestVise
    Assert-That ($script:Latest.Version -eq [version]'2.0.0' -and $script:Latest.Url -eq 'bundle') 'newest release misread'
    $ViseDir = $null
    Save-ViseBundle
    Assert-That (Test-ViseBundle) 'download not unpacked'
    Remove-Item -Recurse -Force $script:Download
    $ViseDir = $null
    $script:Latest.Sha256 = '00'
    $refused = $false
    try { Save-ViseBundle } catch { $refused = $true }
    Assert-That ($refused -and -not (Test-ViseBundle)) 'a download with the wrong checksum was used'
    Remove-Item -Recurse -Force $script:Download
    # LarpMoreBetter: everything goes into bin, which VISE's installer only sees while it is held away from larp.exe
    $lmb = Join-Path $root 'lmb\LarpMoreBetter'
    New-Item -ItemType Directory -Force (Join-Path $lmb 'bin\plugins') | Out-Null
    New-Item -ItemType File -Force (Join-Path $lmb 'larp.exe'), (Join-Path $lmb 'plugins\vise-luau.asi'), (Join-Path $lmb 'bin\plugins\vise-luau.asi') | Out-Null
    Assert-That ((@(Find-Runners (Join-Path $root 'lmb')) -join ';') -eq (Join-Path $lmb 'bin')) 'LarpMoreBetter bin not picked'
    Assert-That (Test-LmbBin (Join-Path $lmb 'bin')) 'LarpMoreBetter bin not recognised'
    Assert-That (-not (Test-LmbBin (Join-Path $root 'CNF-Larp\bin'))) 'another build''s bin taken for LarpMoreBetter'
    $bin = Join-Path $lmb 'bin'
    $seen = Use-ViseTarget $bin { param($target) $target; Set-Content (Join-Path $target 'from-vise.txt') 'x' }
    Assert-That ($seen -eq (Join-Path $lmb 'vise-setup-temp\bin')) 'bin not held while VISE runs'
    Assert-That ((Test-Path (Join-Path $bin 'from-vise.txt')) -and -not (Test-Path (Join-Path $lmb 'vise-setup-temp'))) 'bin not put back'
    try { Use-ViseTarget $bin { param($target) throw 'boom' } } catch {}
    Assert-That (Test-Path (Join-Path $bin 'from-vise.txt')) 'bin lost after a failed VISE run'
    # something has a file in bin open: a clear message, and bin stays as it was
    $open = [IO.File]::Open((Join-Path $bin 'from-vise.txt'), 'Open', 'Read', 'None')
    $said = ''
    try { Use-ViseTarget $bin { param($target) throw 'ran anyway' } } catch { $said = $_.Exception.Message } finally { $open.Close() }
    Assert-That ($said -eq (Get-Text 'lmb_locked' $bin)) "locked bin reported as: $said"
    Assert-That ((Test-Path (Join-Path $bin 'from-vise.txt')) -and -not (Test-Path (Join-Path $lmb 'vise-setup-temp'))) 'locked bin not left as it was'
    New-Item -ItemType Directory -Force (Join-Path $lmb 'vise-setup-temp') | Out-Null
    Move-Item $bin (Join-Path $lmb 'vise-setup-temp\bin')
    Find-Runners (Join-Path $root 'lmb') | Out-Null
    Assert-That (Test-Path (Join-Path $bin 'from-vise.txt')) 'interrupted setup not repaired by the search'
    'PASS installer'
} finally {
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
