# The Ultimate Bank Heist Mod installer and updater. Players run install.cmd; -NoGui only loads the functions (for the test).
param([switch]$NoGui)

$ErrorActionPreference = 'Stop'
$Version = '0.2.5-ALPHA' # keep in step with Config.VERSION
$Payload = Join-Path $PSScriptRoot 'scripts'
# VISE is not in this package: the newest release is looked up on GitHub, and downloaded only if the player picks it.
$ViseRepo = 'letilav0/VISE'
$script:Latest = $null # the newest release, once GitHub has answered
$ViseDir = $null # the downloaded runner bundle
$script:Download = $null
$SkipFolders = 'Windows', '$Recycle.Bin', 'System Volume Information', 'ProgramData', 'AppData', 'node_modules', 'WinSxS'
# The window's text, in its own UTF-8 file: Windows PowerShell misreads accents typed into a script.
$Strings = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'installer-lang.json')) | ConvertFrom-Json
$Codes = 'en', 'fr', 'sp', 'ge', 'il' # as in vault_drill_text.luau
$script:Lang = 'en'

# One line of text in the chosen language, with {0}, {1}... filled in.
function Get-Text([string]$Key) {
    $text = $Strings.$($script:Lang).$Key
    if ($args.Count) { $text -f $args } else { $text }
}

function Test-Vise([string]$Dir) {
    [IO.File]::Exists([IO.Path]::Combine($Dir, 'plugins', 'vise-luau.asi'))
}

function Test-ViseBundle { $ViseDir -and (Test-Path -LiteralPath (Join-Path $ViseDir 'Install-VISE.cmd')) }

# Windows PowerShell does not always offer the TLS version GitHub needs, and its progress bar slows downloads badly.
function Set-Web {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $script:ProgressPreference = 'SilentlyContinue'
}

# The newest VISE release on GitHub.
function Get-LatestVise {
    Set-Web
    $release = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -Uri "https://api.github.com/repos/$ViseRepo/releases/latest" -Headers @{ 'User-Agent' = 'installer' }
    $asset = $release.assets | Where-Object { $_.name -like 'VISE-Runner-Bundle-*-windows-x64.zip' } | Select-Object -First 1
    if (-not $asset) { throw 'The newest VISE release has no Windows runner bundle.' }
    [pscustomobject]@{
        Tag = $release.tag_name; Version = [version]$release.tag_name.TrimStart('v')
        Url = $asset.browser_download_url; Sha256 = "$($asset.digest)" -replace '^sha256:', ''
    }
}

# Downloads and unpacks the newest runner bundle, once. A file that does not match GitHub's checksum is not used.
function Save-ViseBundle {
    if (Test-ViseBundle) { return }
    if (-not $script:Latest) { throw (Get-Text 'offline') }
    Set-Web
    $script:Download = Join-Path $env:TEMP "vault_drill_vise_$PID"
    New-Item -ItemType Directory -Force -Path $script:Download | Out-Null
    $zip = Join-Path $script:Download 'vise.zip'
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 600 -Uri $script:Latest.Url -OutFile $zip
    if ((Get-FileHash -LiteralPath $zip).Hash -ne $script:Latest.Sha256) { throw (Get-Text 'bad_download') }
    $unzipped = Join-Path $script:Download 'unzipped'
    Expand-Archive -LiteralPath $zip -DestinationPath $unzipped -Force
    $setup = Get-ChildItem -LiteralPath $unzipped -Recurse -Filter 'Install-VISE.cmd' | Select-Object -First 1
    if (-not $setup) { throw (Get-Text 'bad_download') }
    $script:ViseDir = $setup.DirectoryName
}

# The runner program names VISE's own installer looks for, read from it so the list is not copied here. Without
# GitHub the list is empty, and only folders that already have VISE are found.
$script:RunnerNames = $null
function Get-RunnerNames {
    if ($null -eq $script:RunnerNames) {
        $source = ''
        if (Test-ViseBundle) {
            $source = [IO.File]::ReadAllText((Join-Path $ViseDir 'Install-VISE.ps1'))
        } elseif ($script:Latest) {
            try {
                $source = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -Uri "https://raw.githubusercontent.com/$ViseRepo/$($script:Latest.Tag)/scripts/Install-VISE.ps1"
            } catch {}
        }
        $list = [regex]::Match($source, '\$RUNNER_PATTERNS\s*=\s*@\(([^)]*)\)').Groups[1].Value
        $script:RunnerNames = @([regex]::Matches($list, "'([^']+)'") | ForEach-Object { $_.Groups[1].Value })
    }
    $script:RunnerNames
}

# A runner folder has VISE in it already, or a runner program VISE can be installed beside.
function Test-Runner([string]$Dir) {
    if (Test-Vise $Dir) { return $true }
    try { $programs = [IO.Directory]::GetFiles($Dir, '*.exe') } catch { return $false }
    foreach ($program in $programs) {
        $name = [IO.Path]::GetFileName($program)
        if ($name -match 'setup|install|launcher|updat|crash|service|helper|^unins') { continue }
        foreach ($pattern in Get-RunnerNames) {
            # short patterns also fit other software (cnf*.exe is Office's CNFNOT32.EXE); no runner is a Microsoft program
            if ($name -like $pattern -and [Diagnostics.FileVersionInfo]::GetVersionInfo($program).CompanyName -notmatch 'Microsoft') { return $true }
        }
    }
    $false
}

# LarpMoreBetter's launcher runs mods from the bin folder, not from the folder larp.exe is in.
function Test-LmbRoot([string]$Dir) {
    if (-not [IO.Directory]::Exists([IO.Path]::Combine($Dir, 'bin'))) { return $false }
    [IO.Path]::GetFileName($Dir) -match '^(lmb|larp[ -]?more[ -]?better)' -or
        [IO.File]::Exists([IO.Path]::Combine($Dir, 'lmb.toml')) -or [IO.File]::Exists([IO.Path]::Combine($Dir, 'larp-launcher.exe'))
}

# A LarpMoreBetter bin folder.
function Test-LmbBin([string]$Dir) {
    [IO.Path]::GetFileName($Dir) -eq 'bin' -and (Test-LmbRoot ([IO.Path]::GetDirectoryName($Dir)))
}

# VISE's installer moves an install aimed at LarpMoreBetter's bin up to the folder larp.exe is in. While it runs,
# bin is therefore held one folder deeper, where there is no larp.exe above it, and then put back.
$LmbHold = 'vise-setup-temp'

# Windows refuses to move a folder while anything has it open. A virus scan lets go in a moment, so it is tried again.
function Move-Folder([string]$From, [string]$To) {
    for ($try = 1; ; $try++) {
        try { [IO.Directory]::Move($From, $To); return } catch {
            if ($try -ge 10) { throw (Get-Text 'lmb_locked' $From) }
            Start-Sleep -Milliseconds 500
        }
    }
}

# Puts bin back if the window was closed or the PC stopped while it was held.
function Restore-LmbBin([string]$Root) {
    $held = [IO.Path]::Combine($Root, $LmbHold, 'bin')
    $bin = [IO.Path]::Combine($Root, 'bin')
    if ([IO.Directory]::Exists($held) -and -not [IO.Directory]::Exists($bin)) {
        Move-Folder $held $bin
        [IO.Directory]::Delete([IO.Path]::Combine($Root, $LmbHold))
    }
}

# Runs $Action on the folder VISE's installer should work on: the runner, or the held bin.
function Use-ViseTarget([string]$Runner, [scriptblock]$Work) {
    $Runner = $Runner.TrimEnd('\')
    if (-not (Test-LmbBin $Runner)) { return & $Work $Runner }
    $root = Split-Path $Runner
    # VISE's installer cannot see a game running from here once bin is held
    if (Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith("$root\", [StringComparison]::OrdinalIgnoreCase) }) {
        throw (Get-Text 'close_game')
    }
    $hold = Join-Path $root $LmbHold
    $held = Join-Path $hold 'bin'
    New-Item -ItemType Directory -Force -Path $hold | Out-Null
    try {
        Move-Folder $Runner $held
        & $Work $held
    } finally {
        Restore-LmbBin $root
        if ([IO.Directory]::Exists($hold) -and -not [IO.Directory]::GetFileSystemEntries($hold)) { [IO.Directory]::Delete($hold) }
    }
}

# shortcut: looks 7 folders deep, which covers Steam and Program Files installs; Browse handles anything deeper.
function Find-Runners([string[]]$Roots, [int]$Depth = 7, [scriptblock]$OnProgress) {
    $queue = New-Object System.Collections.Queue
    foreach ($root in $Roots) { $queue.Enqueue(@($root, 0)) }
    $seen = 0
    while ($queue.Count) {
        $dir, $level = $queue.Dequeue()
        Restore-LmbBin $dir
        if (Test-LmbRoot $dir) { [IO.Path]::Combine($dir, 'bin'); continue }
        if (Test-Runner $dir) { $dir; continue }
        if ($level -ge $Depth) { continue }
        if ($OnProgress -and (++$seen % 200) -eq 0) { & $OnProgress $dir }
        try {
            foreach ($child in [IO.Directory]::GetDirectories($dir)) {
                if ($SkipFolders -contains [IO.Path]::GetFileName($child)) { continue }
                if ([IO.File]::GetAttributes($child) -band [IO.FileAttributes]::ReparsePoint) { continue }
                $queue.Enqueue(@($child, ($level + 1)))
            }
        } catch {} # no permission to read this folder
    }
}

# The files to copy, as pairs of source and destination. A disabled mod stays disabled.
function Get-ModFiles([string]$Runner) {
    $scripts = Join-Path $Runner 'scripts'
    $main = Join-Path $scripts 'vault_drill.luau'
    $disabled = Join-Path $scripts '.disabled\vault_drill.luau'
    if (-not (Test-Path -LiteralPath $main) -and (Test-Path -LiteralPath $disabled)) { $main = $disabled }
    , @((Join-Path $Payload 'vault_drill.luau'), $main)
    foreach ($lib in Get-ChildItem -LiteralPath (Join-Path $Payload 'lib') -Filter 'vault_drill_*') {
        $to = Join-Path $scripts "lib\$($lib.Name)"
        # the language files are the player's to edit: an existing one is never replaced
        if ($lib.Name -like 'vault_drill_lang-*' -and (Test-Path -LiteralPath $to)) { continue }
        , @($lib.FullName, $to)
    }
    # the heat plugin; one the player switched off stays off
    $asi = Join-Path $Runner 'plugins\vault_drill_heat.asi'
    $off = Join-Path $Runner 'plugins\.disabled\vault_drill_heat.asi'
    if (-not (Test-Path -LiteralPath $asi) -and (Test-Path -LiteralPath $off)) { $asi = $off }
    , @((Join-Path $PSScriptRoot 'plugins\vault_drill_heat.asi'), $asi)
}

# Missing: not installed. Current: same files as this installer. Outdated: installed, but something differs.
function Get-ModState([string]$Runner) {
    $found = 0; $same = 0; $files = @(Get-ModFiles $Runner)
    foreach ($pair in $files) {
        if (Test-Path -LiteralPath $pair[1]) {
            $found++
            if ((Get-FileHash -LiteralPath $pair[0]).Hash -eq (Get-FileHash -LiteralPath $pair[1]).Hash) { $same++ }
        }
    }
    if ($found -eq 0) { 'Missing' } elseif ($same -eq $files.Count) { 'Current' } else { 'Outdated' }
}

# The version in a folder's vise-bundle.json, or nothing if it has none.
function Get-ViseVersion([string]$Dir) {
    $manifest = Join-Path $Dir 'vise-bundle.json'
    if (Test-Path -LiteralPath $manifest) { [version](Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json).version }
}

# True when GitHub has a newer VISE than the folder has.
function Test-ViseOlder([string]$Runner) {
    $have = Get-ViseVersion $Runner
    $have -and $script:Latest -and $have -lt $script:Latest.Version
}

# Reasons the mod would not run in this folder.
function Get-Problems([string]$Runner) {
    if (-not (Test-Vise $Runner)) { return Get-Text 'problem_no_vise' }
    $version = Get-ViseVersion $Runner
    if ($version -and $version -lt [version]'0.9.8') { Get-Text 'problem_vise_old' $version }
    foreach ($lib in 'menu_bridge.luau', 'ui_kit_draw.luau') {
        if (-not (Test-Path -LiteralPath (Join-Path $Runner "scripts\lib\$lib"))) {
            Get-Text 'problem_lib' $lib
        }
    }
}

# VISE's installer switches off a Kerosene menu it installed earlier unless it is asked to keep it. One the player
# added themselves is left alone either way.
function Get-ViseMenu([string]$Runner) {
    $record = Join-Path $Runner '.vise-install-manifest.json'
    $asi = Join-Path $Runner 'plugins\Kerosene.asi'
    if ((Test-Path -LiteralPath $record) -and (Test-Path -LiteralPath $asi) -and
        [IO.File]::ReadAllText($record).IndexOf((Get-FileHash -LiteralPath $asi).Hash, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        return 'kerosene'
    }
    'vise'
}

# VISE files of the downloaded bundle that the player has switched off: a copy sits in a .disabled folder. Files VISE
# itself ships switched off are not counted. A folder with a newer VISE than the bundle is left alone.
function Get-DisabledVise([string]$Runner) {
    $have = Get-ViseVersion $Runner
    if (-not (Test-ViseBundle) -or ($have -and $have -gt (Get-ViseVersion $ViseDir))) { return }
    $bundle = (Get-Item -LiteralPath $ViseDir).FullName.TrimEnd('\')
    foreach ($top in 'plugins', 'scripts') {
        $folder = Join-Path $bundle $top
        if (-not (Test-Path -LiteralPath $folder)) { continue }
        foreach ($file in Get-ChildItem -LiteralPath $folder -Recurse -File) {
            $rel = $file.FullName.Substring($bundle.Length + 1)
            if ($rel -like '*\.disabled\*') { continue }
            # beside the file, or at the top of plugins or scripts
            $places = @((Join-Path (Split-Path $rel) ".disabled\$($file.Name)")
                "$top\.disabled\$($rel.Substring($top.Length + 1))") | Select-Object -Unique
            foreach ($place in $places) {
                $off = Join-Path $Runner $place
                if (Test-Path -LiteralPath $off) {
                    [pscustomobject]@{ Disabled = $off; Active = (Join-Path $Runner $rel); New = $file.FullName }
                }
            }
        }
    }
}

# The names of switched-off VISE files, for the window. Before a download only VISE's plugins can be told apart,
# from the list the installed VISE left in the folder.
function Get-SwitchedOff([string]$Runner) {
    if (Test-ViseBundle) { return Get-DisabledVise $Runner | ForEach-Object { Split-Path $_.Active -Leaf } }
    $have = Get-ViseVersion $Runner
    if ($have -and $script:Latest -and $have -gt $script:Latest.Version) { return }
    $manifest = Join-Path $Runner 'vise-bundle.json'
    $plugins = if (Test-Path -LiteralPath $manifest) { (Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json).bundled_plugins }
    foreach ($plugin in $plugins) {
        $name = Split-Path $plugin -Leaf
        if (Test-Path -LiteralPath (Join-Path $Runner "plugins\.disabled\$name")) { $name }
    }
}

# Runs VISE's own installer without prompts. It backs up what it replaces and keeps the player's settings;
# on uninstall it removes only its own files and restores what it had replaced.
function Invoke-Vise([string]$Runner, [string]$Action) {
    Save-ViseBundle
    $log = Join-Path $env:TEMP "vault_drill_vise_$Action.log"
    $menu = if ($Action -eq 'install') { "-Menu $(Get-ViseMenu $Runner) " } else { '' }
    $command = '/s /c ""{0}" /{1} "{2}" {3}> "{4}" 2>&1"'
    # VISE's installer keeps a switched-off file switched off, so those copies are moved out of its way first.
    # They are deleted once it has succeeded, and put back if it has not.
    $disabled = @(if ($Action -eq 'install') { Get-DisabledVise $Runner })
    $held = @()
    try {
        foreach ($item in $disabled) {
            $aside = "$($item.Disabled).replacing"
            Move-Item -LiteralPath $item.Disabled -Destination $aside -Force
            $held += , @($aside, $item.Disabled)
        }
        $code = Use-ViseTarget $Runner {
            param($target)
            $line = $command -f (Join-Path $ViseDir 'Install-VISE.cmd'), $Action, $target, $menu, $log
            (Start-Process -FilePath $env:ComSpec -ArgumentList $line -NoNewWindow -Wait -PassThru).ExitCode
        }
        if ($code -eq 3) { throw (Get-Text 'close_game') }
        if ($code -ne 0) { throw (Get-Text 'vise_failed' $code $log) }
        foreach ($item in $disabled) {
            if (-not (Test-Path -LiteralPath $item.Active)) {
                New-Item -ItemType Directory -Force -Path (Split-Path $item.Active) | Out-Null
                Copy-Item -LiteralPath $item.New -Destination $item.Active
            }
        }
        foreach ($pair in $held) { Remove-Item -LiteralPath $pair[0] -Force }
        $held = @()
    } finally {
        foreach ($pair in $held) { Move-Item -LiteralPath $pair[0] -Destination $pair[1] -Force }
    }
}

# Copies the mod in. Files about to be replaced with different ones are backed up first; settings are not touched.
# Language is the one the installer was in: the mod starts in it.
function Install-Mod([string]$Runner, [string]$Language = 'en') {
    $problems = @(Get-Problems $Runner)
    if ($problems) { throw ($problems -join "`n") }
    $backup = Join-Path $Runner ('vault_drill_backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $backedUp = $false
    # Older versions had one language file. An edited one becomes lang-en; an untouched one is just removed.
    $old = Join-Path $Runner 'scripts\lib\vault_drill_lang.luau'
    if (Test-Path -LiteralPath $old) {
        New-Item -ItemType Directory -Force -Path $backup | Out-Null
        Copy-Item -LiteralPath $old -Destination $backup
        $backedUp = $true
        $shipped = Join-Path $Runner 'scripts\lib\vault_drill_lang_default.luau'
        $english = Join-Path $Runner 'scripts\lib\vault_drill_lang-en.luau'
        $edited = -not (Test-Path -LiteralPath $shipped) -or (Get-FileHash -LiteralPath $old).Hash -ne (Get-FileHash -LiteralPath $shipped).Hash
        if ($edited -and -not (Test-Path -LiteralPath $english)) { Move-Item -LiteralPath $old -Destination $english }
        else { Remove-Item -LiteralPath $old -Force }
    }
    foreach ($pair in @(Get-ModFiles $Runner)) {
        $from, $to = $pair
        if ((Test-Path -LiteralPath $to) -and (Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash) {
            New-Item -ItemType Directory -Force -Path $backup | Out-Null
            Copy-Item -LiteralPath $to -Destination $backup
            $backedUp = $true
        }
        New-Item -ItemType Directory -Force -Path (Split-Path $to) | Out-Null
        # the running game holds the plugin open, so one that is already the same is left alone
        if ((Test-Path -LiteralPath $to) -and (Get-FileHash -LiteralPath $from).Hash -eq (Get-FileHash -LiteralPath $to).Hash) { continue }
        try { Copy-Item -LiteralPath $from -Destination $to -Force }
        catch { if ($to -like '*.asi') { throw (Get-Text 'close_game') } else { throw } }
    }
    Set-Content -Encoding ascii -LiteralPath (Join-Path $Runner 'scripts\lib\vault_drill_install.luau') "return `"$Language`""
    if ($backedUp) { $backup }
}

# Removes the mod's own files. Ones that differ from this package (hand edits, another version) are backed up first.
# Saved settings stay, so a reinstall picks them up.
function Uninstall-Mod([string]$Runner) {
    $scripts = Join-Path $Runner 'scripts'
    $files = @(Join-Path $scripts 'vault_drill.luau'; Join-Path $scripts '.disabled\vault_drill.luau') |
        Where-Object { Test-Path -LiteralPath $_ }
    $lib = Join-Path $scripts 'lib'
    if (Test-Path -LiteralPath $lib) {
        $files = @($files) + @(Get-ChildItem -LiteralPath $lib -Filter 'vault_drill_*' | ForEach-Object { $_.FullName })
    }
    $backup = Join-Path $Runner ('vault_drill_backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $backedUp = $false
    foreach ($file in $files) {
        $name = Split-Path $file -Leaf
        $original = Join-Path $Payload $(if ($name -eq 'vault_drill.luau') { $name } else { "lib\$name" })
        if ($name -ne 'vault_drill_install.luau' -and (-not (Test-Path -LiteralPath $original) -or
            (Get-FileHash -LiteralPath $original).Hash -ne (Get-FileHash -LiteralPath $file).Hash)) {
            New-Item -ItemType Directory -Force -Path $backup | Out-Null
            Copy-Item -LiteralPath $file -Destination $backup
            $backedUp = $true
        }
        Remove-Item -LiteralPath $file -Force
    }
    foreach ($place in 'plugins', 'plugins\.disabled') {
        $asi = Join-Path $Runner "$place\vault_drill_heat.asi"
        if (Test-Path -LiteralPath $asi) {
            try { Remove-Item -LiteralPath $asi -Force } catch { throw (Get-Text 'close_game') }
        }
    }
    Remove-Item -LiteralPath (Join-Path $Runner 'plugins\vault_drill_heat.log') -Force -ErrorAction SilentlyContinue
    if ($backedUp) { $backup }
}

# Sends a folder to the Recycle Bin. A linked folder only loses the link, never what it points to.
function Remove-Folder([string]$Path) {
    if ([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint) { [IO.Directory]::Delete($Path); return }
    Add-Type -AssemblyName Microsoft.VisualBasic
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
}

# Everything in plugins and scripts: other mods and saved settings too. Only done when the player asks for it.
function Remove-PluginsAndScripts([string]$Runner) {
    foreach ($name in 'plugins', 'scripts') {
        $folder = Join-Path $Runner $name
        if (Test-Path -LiteralPath $folder) { Remove-Folder $folder }
    }
}

if ($NoGui) { return }

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form -Property @{
    ClientSize = '620,360'; StartPosition = 'CenterScreen'
    FormBorderStyle = 'FixedDialog'; MaximizeBox = $false; Font = (New-Object System.Drawing.Font('Segoe UI', 9))
}
$label = New-Object System.Windows.Forms.Label -Property @{ Location = '12,10'; AutoSize = $true }
$list = New-Object System.Windows.Forms.ListView -Property @{
    Location = '12,32'; Size = '596,190'; View = 'Details'; FullRowSelect = $true; MultiSelect = $false; HideSelection = $false
}
[void]$list.Columns.Add('', 310)
[void]$list.Columns.Add('', 140)
[void]$list.Columns.Add('', 120)
$list.Columns[2].Width = -2 # fill the rest, or dark mode shows a white gap in the heading
$status = New-Object System.Windows.Forms.Label -Property @{ Location = '12,262'; Size = '596,48' }
$modOnly = New-Object System.Windows.Forms.RadioButton -Property @{ Location = '12,230'; Size = '270,24'; Enabled = $false }
$withVise = New-Object System.Windows.Forms.RadioButton -Property @{ Location = '300,230'; Size = '300,24'; Enabled = $false }
$search = New-Object System.Windows.Forms.Button -Property @{ Location = '12,318'; Size = '110,30' }
$browse = New-Object System.Windows.Forms.Button -Property @{ Location = '130,318'; Size = '100,30' }
$removeMod = New-Object System.Windows.Forms.Button -Property @{ Location = '238,318'; Size = '100,30'; Enabled = $false }
$removeAll = New-Object System.Windows.Forms.Button -Property @{ Location = '346,318'; Size = '140,30'; Enabled = $false }
$install = New-Object System.Windows.Forms.Button -Property @{ Location = '498,318'; Size = '110,30'; Enabled = $false }
$dark = New-Object System.Windows.Forms.CheckBox -Property @{ Location = '488,6'; Size = '124,22' }
$form.Controls.Add($dark)
$form.Controls.AddRange(@($label, $list, $modOnly, $withVise, $status, $search, $browse, $removeMod, $removeAll, $install))

# the language row goes above everything else
foreach ($control in $form.Controls) { if ($control -ne $dark) { $control.Top += 30 } }
$form.ClientSize = New-Object System.Drawing.Size 620, 390
$languageLabel = New-Object System.Windows.Forms.Label -Property @{ Location = '12,10'; AutoSize = $true }
$language = New-Object System.Windows.Forms.ComboBox -Property @{ Location = '90,6'; Size = '140,24'; DropDownStyle = 'DropDownList' }
foreach ($code in $Codes) { [void]$language.Items.Add($Strings.$code.name) }
$language.SelectedIndex = 0
$form.Controls.AddRange(@($languageLabel, $language))

# The banner goes across the top and everything else moves down. It shrinks to fit a short screen.
$picture = Join-Path $PSScriptRoot 'banner.jpg'
if (Test-Path -LiteralPath $picture) {
    $height = [Math]::Min(349, [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height - 430)
    if ($height -ge 120) {
        foreach ($control in $form.Controls) { $control.Top += $height }
        $form.ClientSize = New-Object System.Drawing.Size 620, (390 + $height)
        $form.Controls.Add((New-Object System.Windows.Forms.PictureBox -Property @{
            Size = (New-Object System.Drawing.Size 620, $height); SizeMode = 'Zoom'
            Image = [System.Drawing.Image]::FromStream((New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($picture))))
        }))
    }
}

# Windows draws the title bar and list headings itself, so both need asking separately.
Add-Type -Namespace VaultDrill -Name Dwm -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);'
$list.OwnerDraw = $true
$list.Add_DrawItem({ param($s, $e) $e.DrawDefault = $true })
$list.Add_DrawSubItem({ param($s, $e) $e.DrawDefault = $true })
$list.Add_DrawColumnHeader({
    param($s, $e)
    if (-not $dark.Checked) { $e.DrawDefault = $true; return }
    $e.Graphics.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(55, 55, 58))), $e.Bounds)
    [System.Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.Header.Text, $list.Font, $e.Bounds,
        [System.Drawing.Color]::White, [System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter')
})

function Set-Theme {
    $on = $dark.Checked
    $back = if ($on) { [System.Drawing.Color]::FromArgb(32, 32, 32) } else { [System.Drawing.SystemColors]::Control }
    $text = if ($on) { [System.Drawing.Color]::White } else { [System.Drawing.SystemColors]::ControlText }
    $form.BackColor = $back
    $form.ForeColor = $text
    foreach ($control in $form.Controls) {
        if ($control -is [System.Windows.Forms.Button]) {
            $control.FlatStyle = if ($on) { 'Flat' } else { 'Standard' }
            if ($on) { $control.BackColor = [System.Drawing.Color]::FromArgb(55, 55, 58) }
            else { $control.UseVisualStyleBackColor = $true }
        }
    }
    $list.BackColor = if ($on) { [System.Drawing.Color]::FromArgb(43, 43, 43) } else { [System.Drawing.SystemColors]::Window }
    $list.ForeColor = if ($on) { $text } else { [System.Drawing.SystemColors]::WindowText }
    $value = [int]$on
    [void][VaultDrill.Dwm]::DwmSetWindowAttribute($form.Handle, 20, [ref]$value, 4)
    $form.Refresh()
}
$dark.Add_CheckedChanged({ Set-Theme })
$dark.Checked = $true # dark is the default; unticking the box gives light mode

$stateText = @{ Missing = 'state_missing'; Current = 'state_current'; Outdated = 'state_outdated' }
$buttonText = @{ Missing = 'install'; Current = 'reinstall'; Outdated = 'update' }

function Get-ViseText([string]$Dir) {
    if (-not (Test-Vise $Dir)) { return Get-Text 'vise_missing' }
    $version = Get-ViseVersion $Dir
    if (-not $version) { return Get-Text 'vise_present' }
    if (Test-ViseOlder $Dir) { Get-Text 'vise_newer' $version $script:Latest.Version } else { "$version" }
}

function Add-Runner([string]$Dir) {
    if (Test-LmbRoot $Dir) { $Dir = Join-Path $Dir 'bin' }
    foreach ($item in $list.Items) { if ($item.Text -eq $Dir) { $item.Selected = $true; return } }
    $item = $list.Items.Add($Dir)
    $item.Tag = Get-ModState $Dir
    [void]$item.SubItems.Add((Get-ViseText $Dir))
    [void]$item.SubItems.Add((Get-Text $stateText[$item.Tag]))
}

function Get-FoundText {
    if ($list.Items.Count) { Get-Text 'found' $list.Items.Count } else { Get-Text 'none_found' }
}

function Start-Search {
    $search.Enabled = $browse.Enabled = $install.Enabled = $modOnly.Enabled = $withVise.Enabled = $removeMod.Enabled = $removeAll.Enabled = $false
    $list.Items.Clear()
    if (-not $script:Latest) {
        $status.Text = Get-Text 'checking'
        $form.Refresh()
        try { $script:Latest = Get-LatestVise } catch {} # offline: the mod can still be installed where VISE is
        $script:RunnerNames = $null
        Set-Language
    }
    $status.Text = Get-Text 'searching'
    $form.Refresh()
    $roots = [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.Name }
    Find-Runners $roots -OnProgress {
        param($dir)
        $status.Text = Get-Text 'searching_dir' $dir
        [System.Windows.Forms.Application]::DoEvents()
        if ($form.IsDisposed) { exit }
    } | ForEach-Object { Add-Runner $_ }
    $status.Text = Get-FoundText
    if (-not $script:Latest) { $status.Text += "`n" + (Get-Text 'offline') }
    $search.Enabled = $browse.Enabled = $true
    if ($list.Items.Count -eq 1) { $list.Items[0].Selected = $true }
}

function Update-Selection {
    $install.Enabled = $modOnly.Enabled = $withVise.Enabled = $removeMod.Enabled = $removeAll.Enabled = $false
    $modOnly.Checked = $withVise.Checked = $false
    if (-not $list.SelectedItems.Count) { return }
    $item = $list.SelectedItems[0]
    $notes = @(Get-Problems $item.Text)
    $install.Text = Get-Text $buttonText[$item.Tag]
    # VISE is only offered where it is missing, incomplete or older, and is only preselected when the mod needs it.
    $modOnly.Enabled = -not $notes
    $older = Test-ViseOlder $item.Text
    $disabled = @(Get-SwitchedOff $item.Text)
    $withVise.Enabled = [bool]$script:Latest -and ([bool]$notes -or $older -or $disabled)
    # where VISE is found and complete, the mod alone is the default: VISE is only preselected when the mod needs it
    $withVise.Checked = $withVise.Enabled -and -not $modOnly.Enabled
    $modOnly.Checked = $modOnly.Enabled -and -not $withVise.Checked
    $install.Enabled = $modOnly.Enabled -or $withVise.Enabled
    $removeMod.Enabled = $item.Tag -ne 'Missing'
    $removeAll.Enabled = (Test-Vise $item.Text) -and [bool]$script:Latest
    $lmb = Test-LmbBin $item.Text
    if ($lmb) { $notes += Get-Text 'lmb_bin' }
    if ($notes -and -not $script:Latest) { $notes += Get-Text 'offline' }
    if ($older -and $modOnly.Enabled) { $notes += Get-Text 'can_update' (Get-ViseVersion $item.Text) $script:Latest.Version }
    if ($disabled) { $notes += Get-Text 'disabled_vise' ($disabled -join ', ') }
    $status.Text = if ($notes) { $notes -join "`n" } else { Get-Text 'ready' $item.Text }
}

function Update-Row($Item) {
    $Item.Tag = Get-ModState $Item.Text
    $Item.SubItems[1].Text = Get-ViseText $Item.Text
    $Item.SubItems[2].Text = Get-Text $stateText[$Item.Tag]
    Update-Selection
}

function Start-Uninstall([bool]$AndVise) {
    $item = $list.SelectedItems[0]
    $everything = $false
    if ($AndVise) {
        $question = Get-Text 'ask_remove_all' $item.Text
        $answer = [System.Windows.Forms.MessageBox]::Show($form, $question, 'The Ultimate Bank Heist Mod', 'YesNoCancel', 'Warning', 'Button2')
        if ($answer -eq 'Cancel') { return }
        $everything = $answer -eq 'Yes'
    } else {
        $question = Get-Text 'ask_remove' $item.Text
        if ([System.Windows.Forms.MessageBox]::Show($form, $question, 'The Ultimate Bank Heist Mod', 'YesNo', 'Warning', 'Button2') -ne 'Yes') { return }
    }
    try {
        # VISE first: if the game is still running it refuses, and nothing has been removed yet
        if ($AndVise) {
            $status.Text = Get-Text 'downloading' $script:Latest.Version
            $form.Refresh()
            Save-ViseBundle
            $status.Text = Get-Text 'removing_vise'
            $form.Refresh()
            Invoke-Vise $item.Text 'uninstall'
        }
        $backup = Uninstall-Mod $item.Text
        if ($everything) { Remove-PluginsAndScripts $item.Text }
        Update-Row $item
        $status.Text = (Get-Text $(if ($everything) { 'removed_all' } else { 'removed' })) +
            $(if ($backup) { Get-Text 'changed_saved' $backup })
    } catch {
        $status.Text = Get-Text 'uninstall_failed' $_.Exception.Message
    }
}

# Asked once per folder while the window is open.
$asked = @{}
function Request-ViseUpdate {
    if (-not $search.Enabled -or -not $list.SelectedItems.Count) { return }
    $folder = $list.SelectedItems[0].Text
    if ($asked[$folder] -or -not (Test-Vise $folder) -or -not (Test-ViseOlder $folder)) { return }
    $asked[$folder] = $true
    $question = Get-Text 'ask_update_vise' (Get-ViseVersion $folder) $script:Latest.Version $folder
    if ([System.Windows.Forms.MessageBox]::Show($form, $question, (Get-Text 'update_title'), 'YesNo', 'Question', 'Button2') -eq 'Yes') {
        $withVise.Checked = $true
        Start-Install
    }
}

$list.Add_SelectedIndexChanged({ Update-Selection; Request-ViseUpdate })
$removeMod.Add_Click({ Start-Uninstall $false })
$removeAll.Add_Click({ Start-Uninstall $true })

$search.Add_Click({ Start-Search })

$browse.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog -Property @{ Description = (Get-Text 'browse_desc') }
    if ($dialog.ShowDialog($form) -ne 'OK') { return }
    # VISE's installer makes the final check, so a renamed runner program is accepted here
    if ((Test-Vise $dialog.SelectedPath) -or (Test-LmbBin $dialog.SelectedPath) -or (Get-ChildItem -LiteralPath $dialog.SelectedPath -Filter *.exe)) { Add-Runner $dialog.SelectedPath }
    else { $status.Text = Get-Text 'no_runner' $dialog.SelectedPath }
})

function Start-Install {
    $item = $list.SelectedItems[0]
    try {
        if ($withVise.Checked) {
            $status.Text = Get-Text 'downloading' $script:Latest.Version
            $form.Refresh()
            Save-ViseBundle
            $status.Text = Get-Text 'installing_vise'
            $form.Refresh()
            Invoke-Vise $item.Text 'install'
        }
        $backup = Install-Mod $item.Text $script:Lang
        Update-Row $item
        $status.Text = (Get-Text 'done') + $(if ($backup) { Get-Text 'old_saved' $backup })
        $question = Get-Text 'success'
        if ([System.Windows.Forms.MessageBox]::Show($form, $question, 'The Ultimate Bank Heist Mod', 'YesNo', 'Information') -eq 'Yes') { $form.Close() }
    } catch {
        $status.Text = Get-Text 'install_failed' $_.Exception.Message
    }
}

$install.Add_Click({
    $item = $list.SelectedItems[0]
    $what = if ($withVise.Checked) { Get-Text 'what_both' $script:Latest.Version } else { 'The Ultimate Bank Heist Mod' }
    $question = Get-Text "ask_$($buttonText[$item.Tag])" $what $item.Text
    if ([System.Windows.Forms.MessageBox]::Show($form, $question, 'The Ultimate Bank Heist Mod', 'YesNo', 'Question') -eq 'Yes') { Start-Install }
})

# Puts every word in the window into the chosen language.
function Set-Language {
    $script:Lang = $Codes[$language.SelectedIndex]
    $form.Text = Get-Text 'title' $Version
    $languageLabel.Text = Get-Text 'language'
    $label.Text = Get-Text 'found_label'
    $list.Columns[0].Text = Get-Text 'col_folder'
    $list.Columns[1].Text = Get-Text 'col_vise'
    $list.Columns[2].Text = Get-Text 'col_mod'
    $modOnly.Text = Get-Text 'mod_only'
    $withVise.Text = if ($script:Latest) { Get-Text 'with_vise' $script:Latest.Version } else { Get-Text 'with_vise_offline' }
    $search.Text = Get-Text 'search_again'
    $browse.Text = Get-Text 'browse'
    $removeMod.Text = Get-Text 'remove_mod'
    $removeAll.Text = Get-Text 'remove_all'
    $install.Text = Get-Text 'install'
    $dark.Text = Get-Text 'dark'
    foreach ($item in $list.Items) {
        $item.SubItems[1].Text = Get-ViseText $item.Text
        $item.SubItems[2].Text = Get-Text $stateText[$item.Tag]
    }
    # during a search the status line and buttons belong to the search
    if (-not $search.Enabled) { return }
    if ($list.SelectedItems.Count) { Update-Selection } else { $status.Text = Get-FoundText }
}
$language.Add_SelectedIndexChanged({ Set-Language })
$search.Enabled = $false
Set-Language
$form.Add_Shown({ Start-Search })
[void]$form.ShowDialog()
if ($script:Download) { Remove-Item -LiteralPath $script:Download -Recurse -Force -ErrorAction SilentlyContinue }
