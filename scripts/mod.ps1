# Runs on Windows PowerShell 5.1, which every Windows PC has.
# No param block on purpose: PowerShell would bind the tool's own --options to it.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$kitRoot = Split-Path -Parent $PSScriptRoot
$modsDir = Join-Path $kitRoot 'mods'
$examplesDir = Join-Path $kitRoot 'examples'
$sdkDir = Join-Path $kitRoot 'sdk'
$modTool = Join-Path $sdkDir 'bin\gen3-mod-tool.exe'
$installedSdkMark = Join-Path $sdkDir '.installed-sha256'
$practiceRoot = Join-Path $kitRoot '.play'
$workDir = Join-Path $kitRoot '.work'
$gameData = Join-Path $env:APPDATA 'gen3-engine\launcher'
$gameCache = Join-Path $gameData 'cache-v1'
$gameMods = Join-Path $gameData 'mods'

$modIdPattern = '^[a-z][a-z0-9-]{0,39}$'
$reservedModIds = 'pokemon', 'engine', 'gen3', 'ember'
$toolCommandsReadingGameData = 'trainer', 'catalog', 'tile', 'check', 'play', 'battle', 'map', 'move', 'audit'
$utf8WithoutBom = New-Object Text.UTF8Encoding $false

$usage = @'
Usage: mod <command>

  setup                         Get the mod tools and check that the game is ready
  new <id> ["Name"] [--from EXAMPLE]
                                Start a mod in mods\<id>
  check [<id>]                  Check one mod, or every mod and example
  stamp <id>                    Refresh the fingerprints after a picture, sound or map changed
  find <kind> [text]            Look up the game's own ids (find species pika)
  play <id>... [--my-save]      Try mods on a practice save (a new game, or a copy of yours)
  install <id>                  Put a mod in your real game
  share <id>                    Make a zip to send to a friend
  tool <arguments>              Run gen3-mod-tool directly

Kinds for find: species moves abilities items maps appearances trainers
trainer-classes trainer-pics music natures ai-rules
'@

function Stop-WithMessage {
    param([string] $Message)

    [Console]::Error.WriteLine($Message)
    exit 1
}

function Find-Game {
    $versionsRoot = Join-Path $env:LOCALAPPDATA 'gen3-engine'
    $currentFile = Join-Path $versionsRoot 'current'
    $folders = @()

    if (Test-Path -LiteralPath $currentFile) {
        $current = (Get-Content -Raw -LiteralPath $currentFile).Trim()
        $folders += Join-Path $versionsRoot "versions\$current"
    }

    $folders += Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
        Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -like 'Ember Reborn*' } |
        Where-Object { $_.PSObject.Properties['InstallLocation'] -and $_.InstallLocation } |
        ForEach-Object { Join-Path $_.InstallLocation 'engine' }

    foreach ($folder in $folders) {
        $launcher = Join-Path $folder 'gen3-launcher.exe'
        if (Test-Path -LiteralPath $launcher) {
            return [PSCustomObject]@{ Folder = $folder; Launcher = $launcher }
        }
    }
    Stop-WithMessage 'Ember Reborn is not installed. Get it here, open it once with your FireRed ROM, then run setup again: https://github.com/xpelch/ember-reborn-releases/releases/latest'
}

function Write-BuildDifference {
    param(
        [string] $GameFolder,
        $Lock
    )

    $versionFile = Join-Path $GameFolder 'VERSION'
    if (-not (Test-Path -LiteralPath $versionFile)) {
        return
    }
    $build = (Get-Content -Raw -LiteralPath $versionFile).Trim()
    if ($build -ne $Lock.game_build) {
        Write-Host "Note: these tools are made for $($Lock.game) and your game is another version. If a check passes but the game refuses the mod, update the game and this kit."
    }
}

function Assert-Tools {
    if (-not (Test-Path -LiteralPath $modTool)) {
        Stop-WithMessage 'The mod tools are missing. Run: mod setup'
    }
}

function Assert-GameData {
    if (-not (Test-Path -Path (Join-Path $gameCache '*\world.bin'))) {
        Stop-WithMessage 'The game has not loaded a ROM on this PC yet. Open Ember Reborn once, choose your FireRed ROM, wait for the title screen, then try again.'
    }
}

function Assert-ReadyToCheck {
    Assert-Tools
    Assert-GameData
}

function Read-ModFile {
    param([string] $ModFolder)

    $file = Join-Path $ModFolder 'mod.json'
    try {
        return Get-Content -Raw -Encoding UTF8 -LiteralPath $file | ConvertFrom-Json
    }
    catch {
        Stop-WithMessage "$file is missing or not plain JSON. Comments and trailing commas are fine in the other files, not in this one. $($_.Exception.Message)"
    }
}

function Get-RequiredIds {
    param($ModFile)

    if ($ModFile.mod.PSObject.Properties['requires']) {
        return $ModFile.mod.requires
    }
}

function Get-ModFolder {
    param([string] $ModId)

    foreach ($parent in $modsDir, $examplesDir) {
        $folder = Join-Path $parent $ModId
        if ($ModId -match $modIdPattern -and (Test-Path -LiteralPath $folder)) {
            return $folder
        }
    }
    $known = (Get-ChildItem -LiteralPath $modsDir, $examplesDir -Directory | ForEach-Object Name) -join ', '
    Stop-WithMessage "No mod called '$ModId'. Mods and examples here: $known"
}

function Get-RequiredFolders {
    param(
        [string] $ModFolder,
        [string[]] $Visited = @()
    )

    foreach ($requiredId in Get-RequiredIds (Read-ModFile $ModFolder)) {
        if ($Visited -contains $requiredId) {
            continue
        }
        $folder = (Join-Path $modsDir $requiredId), (Join-Path $gameMods $requiredId) |
            Where-Object { Test-Path -LiteralPath (Join-Path $_ 'mod.json') } |
            Select-Object -First 1
        if (-not $folder) {
            Stop-WithMessage "This mod needs '$requiredId'. Install it from the Mod Hub in the game, then try again."
        }

        $Visited += $requiredId
        Get-RequiredFolders $folder $Visited
        $folder
    }
}

function Get-RequiredKitFolders {
    param([string] $ModFolder)

    Get-RequiredFolders $ModFolder |
        Select-Object -Unique |
        Where-Object { (Split-Path -Parent $_) -eq $modsDir }
}

function Test-Mod {
    param(
        [string] $ModFolder,
        [string[]] $OtherFolders
    )

    $arguments = @('check', $ModFolder, '--cache-root', $gameCache)
    foreach ($folder in $OtherFolders) {
        $arguments += '--with', $folder
    }
    & $modTool @arguments | Out-Host
    return $LASTEXITCODE -eq 0
}

function Assert-ModIsValid {
    param([string] $ModFolder)

    $requiredFolders = @(Get-RequiredFolders $ModFolder | Select-Object -Unique)
    if (-not (Test-Mod $ModFolder $requiredFolders)) {
        Stop-WithMessage 'Fix the errors above first.'
    }
}

function Move-ToBackup {
    param([string] $Path)

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = Join-Path $workDir "backups\$(Split-Path -Leaf $Path)-$stamp"
    New-Item -ItemType Directory -Force (Split-Path -Parent $backup) | Out-Null
    Move-Item -LiteralPath $Path -Destination $backup
    return $backup
}

function Get-SdkZip {
    param($Lock)

    $zipName = Split-Path -Leaf $Lock.url
    $zipInKit = Join-Path $kitRoot $zipName
    if (Test-Path -LiteralPath $zipInKit) {
        return $zipInKit
    }

    $zip = Join-Path $workDir $zipName
    New-Item -ItemType Directory -Force $workDir | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Write-Host "Downloading the mod tools for $($Lock.game)..."
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $Lock.url -OutFile $zip
    }
    catch {
        Stop-WithMessage "The download failed: $($Lock.url) $($_.Exception.Message) If you have $zipName, put it in this folder and run setup again."
    }
    return $zip
}

function Install-Sdk {
    param(
        [string] $Zip,
        [string] $ExpectedSha256,
        [string] $GameFolder
    )

    $actualSha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $Zip).Hash
    if ($actualSha256 -ne $ExpectedSha256) {
        Stop-WithMessage "The tools file is not the expected one (SHA-256 $actualSha256). Nothing was installed."
    }

    if (Test-Path -LiteralPath $sdkDir) {
        Remove-Item -Recurse -Force -LiteralPath $sdkDir
    }
    Expand-Archive -LiteralPath $Zip -DestinationPath $sdkDir

    # The tools need the Visual C++ runtime, which a PC may lack; the game ships its own copy.
    foreach ($pattern in 'msvcp140*.dll', 'vcruntime140*.dll') {
        Copy-Item -Path (Join-Path $GameFolder $pattern) -Destination (Join-Path $sdkDir 'bin')
    }
    Set-Content -Encoding ASCII -LiteralPath $installedSdkMark -Value $ExpectedSha256
}

function Test-SdkIsCurrent {
    param([string] $ExpectedSha256)

    if (-not (Test-Path -LiteralPath $modTool) -or -not (Test-Path -LiteralPath $installedSdkMark)) {
        return $false
    }
    return (Get-Content -Raw -LiteralPath $installedSdkMark).Trim() -eq $ExpectedSha256
}

function Invoke-SetupCommand {
    $game = Find-Game
    Write-Host "Game found: $($game.Launcher)"

    $lock = Get-Content -Raw -LiteralPath (Join-Path $kitRoot 'sdk.lock.json') | ConvertFrom-Json
    if (-not (Test-SdkIsCurrent $lock.sha256)) {
        Install-Sdk (Get-SdkZip $lock) $lock.sha256 $game.Folder
    }
    Write-Host "Mod tools ready, made for $($lock.game)."
    Write-BuildDifference $game.Folder $lock

    Invoke-CheckCommand @()
    Write-Host 'Everything works. To see a first mod in the game: mod play talking-npc'
}

function Set-ModId {
    param(
        [string] $ModFolder,
        [string] $OldId,
        [string] $NewId
    )

    foreach ($file in Get-ChildItem -LiteralPath $ModFolder -Recurse -File | Where-Object { $_.Extension -in '.json', '.jsonc', '.tmj' }) {
        $text = [IO.File]::ReadAllText($file.FullName)
        $text = $text.Replace("`"id`": `"$OldId`"", "`"id`": `"$NewId`"").Replace("`"${OldId}:", "`"${NewId}:")
        [IO.File]::WriteAllText($file.FullName, $text, $utf8WithoutBom)
    }
}

function Set-ModName {
    param(
        [string] $ModFolder,
        [string] $Name
    )

    $file = Join-Path $ModFolder 'mod.json'
    $oldNames = (Read-ModFile $ModFolder).mod.name
    $escapedName = $Name.Replace('\', '\\').Replace('"', '\"')
    $text = [IO.File]::ReadAllText($file)
    foreach ($language in 'en', 'fr') {
        $text = $text.Replace("`"$language`": `"$($oldNames.$language)`"", "`"$language`": `"$escapedName`"")
    }
    [IO.File]::WriteAllText($file, $text, $utf8WithoutBom)
}

function Invoke-NewCommand {
    param([string[]] $Arguments)

    $exampleId = 'blank'
    $positional = @($Arguments)
    $fromIndex = [Array]::IndexOf($positional, '--from')
    if ($fromIndex -ge 0 -and $fromIndex + 1 -lt $positional.Count) {
        $exampleId = $positional[$fromIndex + 1]
        $positional = @($positional | Where-Object { $_ -ne '--from' -and $_ -ne $exampleId })
    }
    if ($positional.Count -lt 1 -or $positional.Count -gt 2) {
        Stop-WithMessage $usage
    }

    $modId = $positional[0]
    if ($modId -cnotmatch $modIdPattern -or $reservedModIds -contains $modId) {
        Stop-WithMessage "'$modId' cannot be a mod id. Use lowercase letters, digits and dashes, starting with a letter (40 at most)."
    }
    $target = Join-Path $modsDir $modId
    if (Test-Path -LiteralPath $target) {
        Stop-WithMessage "mods\$modId already exists."
    }
    $source = Join-Path $examplesDir $exampleId
    if ($exampleId -notmatch $modIdPattern -or -not (Test-Path -LiteralPath $source)) {
        $names = (Get-ChildItem -LiteralPath $examplesDir -Directory | ForEach-Object Name) -join ', '
        Stop-WithMessage "No example called '$exampleId'. Examples: $names"
    }

    Copy-Item -Recurse -LiteralPath $source -Destination $target
    Set-ModId $target $exampleId $modId
    if ($positional.Count -eq 2) {
        Set-ModName $target $positional[1]
    }
    Write-Host "Created mods\$modId from the '$exampleId' example."
}

function Update-Fingerprints {
    param([string] $ModFolder)

    $filePattern = '("file"\s*:\s*"(?<file>[^"]+)"\s*,\s*"sha256"\s*:\s*")[^"]*(")'
    foreach ($json in Get-ChildItem -LiteralPath $ModFolder -Recurse -File -Filter '*.json') {
        $before = [IO.File]::ReadAllText($json.FullName)
        $after = [regex]::Replace($before, $filePattern, {
                param($match)
                $asset = Join-Path $ModFolder $match.Groups['file'].Value
                if (-not (Test-Path -LiteralPath $asset)) {
                    Stop-WithMessage "$($json.Name) names a file that does not exist: $asset"
                }
                $sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $asset).Hash.ToLowerInvariant()
                $match.Groups[1].Value + $sha256 + $match.Groups[2].Value
            })
        if ($after -cne $before) {
            [IO.File]::WriteAllText($json.FullName, $after, $utf8WithoutBom)
            Write-Host "Updated $($json.Name)"
        }
    }
}

function Invoke-StampCommand {
    param([string[]] $Arguments)

    if ($Arguments.Count -ne 1) {
        Stop-WithMessage $usage
    }
    Update-Fingerprints (Get-ModFolder $Arguments[0])
}

function Invoke-CheckCommand {
    param([string[]] $Arguments)

    Assert-ReadyToCheck
    $folders = if ($Arguments.Count -gt 0) {
        Get-ModFolder $Arguments[0]
    }
    else {
        Get-ChildItem -LiteralPath $examplesDir, $modsDir -Directory | ForEach-Object FullName
    }

    $failed = @()
    foreach ($folder in $folders) {
        $modId = Split-Path -Leaf $folder
        Write-Host "== $modId"
        if (-not (Test-Mod $folder @(Get-RequiredFolders $folder | Select-Object -Unique))) {
            $failed += $modId
        }
    }
    if ($failed.Count -gt 0) {
        Stop-WithMessage "To fix: $($failed -join ', ')"
    }
}

function Invoke-FindCommand {
    param([string[]] $Arguments)

    if ($Arguments.Count -lt 1) {
        Stop-WithMessage $usage
    }
    Assert-ReadyToCheck

    $lines = & $modTool catalog $Arguments[0] --cache-root $gameCache
    if ($LASTEXITCODE -ne 0) {
        Stop-WithMessage "$lines`n`n$usage"
    }
    $text = ($Arguments | Select-Object -Skip 1) -join ' '
    $lines | Where-Object { $_.IndexOf($text, [StringComparison]::OrdinalIgnoreCase) -ge 0 }
}

function Copy-GameSettingsToPractice {
    param([string] $PracticeDir)

    New-Item -ItemType Directory -Force $PracticeDir | Out-Null
    foreach ($file in 'client-rom-v1', 'user-config-v1') {
        $source = Join-Path $gameData $file
        $target = Join-Path $PracticeDir $file
        if ((Test-Path -LiteralPath $source) -and -not (Test-Path -LiteralPath $target)) {
            Copy-Item -LiteralPath $source -Destination $target
        }
    }
}

function Copy-MySaveToPractice {
    param([string] $PracticeDir)

    $mySave = Join-Path $gameData 'saves\vanilla\save.bin'
    if (-not (Test-Path -LiteralPath $mySave)) {
        Stop-WithMessage 'No save found in your game. Leave out --my-save to start a new game.'
    }

    $practiceSave = Join-Path $PracticeDir 'saves\vanilla\save.bin'
    if (Test-Path -LiteralPath $practiceSave) {
        $practiceTime = (Get-Item -LiteralPath $practiceSave).LastWriteTimeUtc
        if ($practiceTime -ge (Get-Item -LiteralPath $mySave).LastWriteTimeUtc) {
            Write-Host 'Carrying on from your last practice save.'
            return
        }
        Write-Host "You have played your real game since, so your save is copied again. The old practice save is kept in $(Move-ToBackup $practiceSave)"
    }
    New-Item -ItemType Directory -Force (Split-Path -Parent $practiceSave) | Out-Null
    Copy-Item -LiteralPath $mySave -Destination $practiceSave
}

function Start-PracticeGame {
    param(
        [string] $PracticeDir,
        [string[]] $ModFolders
    )

    $game = Find-Game
    $launchArguments = @('--no-mod-auto-update')
    foreach ($folder in $ModFolders) {
        $launchArguments += '--content-mod', "`"$folder`""
    }
    $env:GEN3_PREF_ROOT = $PracticeDir
    Start-Process -FilePath $game.Launcher -ArgumentList $launchArguments -WorkingDirectory $game.Folder
}

function Get-EnabledModIds {
    $config = Join-Path $gameData 'user-config-v1'
    if (-not (Test-Path -LiteralPath $config)) {
        return
    }
    $setting = 'content_mods='
    $line = Get-Content -LiteralPath $config | Where-Object { $_.StartsWith($setting) } | Select-Object -First 1
    if ($line) {
        $line.Substring($setting.Length).Split(',') | Where-Object { $_ }
    }
}

function Get-LoadOrder {
    param([string[]] $ModFolders)

    $ModFolders | ForEach-Object { Get-RequiredFolders $_; $_ } | Select-Object -Unique
}

function Get-LoadOrderInMyGame {
    param([string[]] $ModFolders)

    $testedFolders = @(Get-LoadOrder $ModFolders)
    $enabledFolders = foreach ($modId in Get-EnabledModIds) {
        $testedCopy = $testedFolders | Where-Object { (Split-Path -Leaf $_) -eq $modId }
        $folder = if ($testedCopy) { $testedCopy } else { Join-Path $gameMods $modId }
        if (Test-Path -LiteralPath (Join-Path $folder 'mod.json')) {
            $folder
        }
    }

    @($enabledFolders) + $testedFolders |
        Where-Object { $_ } |
        ForEach-Object { if ($testedFolders -contains $_) { Get-RequiredFolders $_ }; $_ } |
        Select-Object -Unique
}

function Assert-FitTogether {
    param(
        [string[]] $LoadOrder,
        [string] $Refusal
    )

    if ($LoadOrder.Count -lt 2) {
        return
    }
    $others = $LoadOrder | Select-Object -SkipLast 1
    if (-not (Test-Mod $LoadOrder[-1] $others)) {
        Stop-WithMessage $Refusal
    }
}

function Assert-FitsMyGame {
    param([string[]] $LoadOrder)

    Write-Host 'Checking it next to the mods your game uses...'
    Assert-FitTogether $LoadOrder 'The mod works alone but clashes with a mod that is switched on in your game (see above).'
}

function Assert-PracticeGameIsClosed {
    $practiceGame = Get-CimInstance Win32_Process -Filter "Name='gen3-launcher.exe'" |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains("--content-mod `"$kitRoot") } |
        # Windows can list a game for a while after it has closed.
        Where-Object { Get-Process -Id $_.ProcessId -ErrorAction SilentlyContinue }
    if ($practiceGame) {
        Stop-WithMessage 'The practice game is still open. Save in it (START menu), close it, then run play again.'
    }
}

function Invoke-PlayCommand {
    param([string[]] $Arguments)

    $modIds = @($Arguments | Where-Object { $_ -ne '--my-save' })
    if ($modIds.Count -lt 1) {
        Stop-WithMessage $usage
    }
    Assert-ReadyToCheck
    Assert-PracticeGameIsClosed
    $folders = @($modIds | ForEach-Object { Get-ModFolder $_ })
    $folders | ForEach-Object { Assert-ModIsValid $_ }

    if ($Arguments -contains '--my-save') {
        $practiceDir = Join-Path $practiceRoot 'my-save'
        # A save that holds something from a mod only opens when that mod is on.
        $loadOrder = @(Get-LoadOrderInMyGame $folders)
        Assert-FitsMyGame $loadOrder
        Copy-MySaveToPractice $practiceDir
    }
    else {
        $practiceDir = Join-Path $practiceRoot 'new-game'
        $loadOrder = @(Get-LoadOrder $folders)
        if ($folders.Count -gt 1) {
            Assert-FitTogether $loadOrder 'Each mod works alone but they clash with each other (see above).'
        }
    }

    Copy-GameSettingsToPractice $practiceDir
    Start-PracticeGame $practiceDir $loadOrder
    Write-Host 'The game is opening with your mod, on a practice save. Your real save is not used.'
    Write-Host 'After a change to the mod: save (START menu), close the game, run play again, choose Continue.'
}

function Test-IsFromModHub {
    param([string] $ModId)

    $registry = Join-Path $gameMods '.gen3-hub-registry.json'
    if (-not (Test-Path -LiteralPath $registry)) {
        return $false
    }
    $installedIds = (Get-Content -Raw -LiteralPath $registry | ConvertFrom-Json).installed | ForEach-Object id
    return $installedIds -contains $ModId
}

function Invoke-InstallCommand {
    param([string[]] $Arguments)

    if ($Arguments.Count -ne 1) {
        Stop-WithMessage $usage
    }
    Assert-ReadyToCheck
    $modId = $Arguments[0]
    $folder = Get-ModFolder $modId
    if (Test-IsFromModHub $modId) {
        Stop-WithMessage "'$modId' is already installed from the Mod Hub. Give your mod another id."
    }
    $missingIds = Get-RequiredKitFolders $folder |
        ForEach-Object { Split-Path -Leaf $_ } |
        Where-Object { -not (Test-Path -LiteralPath (Join-Path $gameMods $_)) }
    if ($missingIds) {
        Stop-WithMessage "'$modId' needs these mods in your game. Install them first, in this order: $($missingIds -join ', ')"
    }
    $target = Join-Path $gameMods $modId
    Assert-ModIsValid $folder
    Assert-FitsMyGame @(Get-LoadOrderInMyGame $folder)

    if (Test-Path -LiteralPath $target) {
        Write-Host "The version that was there is kept in $(Move-ToBackup $target)"
    }
    New-Item -ItemType Directory -Force $gameMods | Out-Null
    Copy-Item -Recurse -LiteralPath $folder -Destination $target
    Write-Host "Installed. In the game, open Plugins and switch on '$((Read-ModFile $folder).mod.name.en)'."
}

function Invoke-ShareCommand {
    param([string[]] $Arguments)

    if ($Arguments.Count -ne 1) {
        Stop-WithMessage $usage
    }
    Assert-ReadyToCheck
    $folder = Get-ModFolder $Arguments[0]
    Assert-ModIsValid $folder

    $modFile = Read-ModFile $folder
    $distDir = Join-Path $kitRoot 'dist'
    $zip = Join-Path $distDir "$($modFile.mod.id)-$($modFile.mod.version).zip"
    New-Item -ItemType Directory -Force $distDir | Out-Null
    $kitFolders = @(Get-RequiredKitFolders $folder)
    Compress-Archive -Force -LiteralPath ($kitFolders + $folder) -DestinationPath $zip

    Write-Host "Made $zip"
    Write-Host 'Your friend unzips it into %APPDATA%\gen3-engine\launcher\mods, then switches it on in Plugins.'
    if ($kitFolders.Count -gt 0) {
        Write-Host "The zip also holds the mods it needs: $(($kitFolders | ForEach-Object { Split-Path -Leaf $_ }) -join ', ')"
    }
    $hubIds = @(Get-RequiredFolders $folder | Where-Object { $kitFolders -notcontains $_ } | ForEach-Object { Split-Path -Leaf $_ } | Select-Object -Unique)
    if ($hubIds.Count -gt 0) {
        Write-Host "They also need, from the Mod Hub: $($hubIds -join ', ')"
    }
}

function Invoke-ToolCommand {
    param([string[]] $Arguments)

    Assert-Tools
    $toolArguments = @($Arguments)
    $readsGameData = $toolArguments.Count -gt 0 -and $toolCommandsReadingGameData -contains $toolArguments[0]
    if ($readsGameData -and $toolArguments -notcontains '--cache-root') {
        Assert-GameData
        $toolArguments += '--cache-root', $gameCache
    }
    & $modTool @toolArguments
    exit $LASTEXITCODE
}

$command = [string]($args | Select-Object -First 1)
$commandArguments = @($args | Select-Object -Skip 1 | ForEach-Object { [string]$_ })

switch ($command) {
    'setup' { Invoke-SetupCommand }
    'new' { Invoke-NewCommand $commandArguments }
    'stamp' { Invoke-StampCommand $commandArguments }
    'check' { Invoke-CheckCommand $commandArguments }
    'find' { Invoke-FindCommand $commandArguments }
    'play' { Invoke-PlayCommand $commandArguments }
    'install' { Invoke-InstallCommand $commandArguments }
    'share' { Invoke-ShareCommand $commandArguments }
    'tool' { Invoke-ToolCommand $commandArguments }
    default { Stop-WithMessage $usage }
}
