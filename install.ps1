# Terminal animation + Windows Toolkit
# Compatibil cu Windows PowerShell 5.1 si PowerShell 7

$ErrorActionPreference = 'Continue'


$logoColor = [ConsoleColor]::DarkYellow
$textColor = [ConsoleColor]::Gray
$labelColor = [ConsoleColor]::DarkGray
$accentColor = [ConsoleColor]::Yellow
$commandColor = [ConsoleColor]::Gray

$logo = @(
    '                 .o+'
    '                `ooo/'
    '               `+oooo:'
    '              `+oooooo:'
    '              -+oooooo+:'
    '            `/:-:++oooo+:'
    '           `/++++/+++++++:'
    '          `/++++++++++++++:'
    '         `/+++ooooooooooooo/'
    '        ./ooosssso++osssssso+'
    '       .oossssso-````/ossssss+'
    '      -osssssso.      :ssssssso.'
    '     :osssssss/        osssso++.'
    '    /ossssssss/        +ssssooo-'
    '  `/ossssso+/:-        -:/+osssso+'
    ' `+sso+:-`                 `.-/+oso:'
    '`++:.                           `-/+/'
    '.`                                 `/'
)

function Get-SafeConsoleSize {
    try { return @([Console]::WindowWidth, [Console]::WindowHeight) }
    catch { return @(120, 30) }
}

function Set-SafeCursor {
    param([int]$X, [int]$Y)
    try {
        $size = Get-SafeConsoleSize
        $width = [int]$size[0]
        $height = [int]$size[1]
        if ($width -lt 1 -or $height -lt 1) { return }
        if ($X -lt 0) { $X = 0 }
        if ($Y -lt 0) { $Y = 0 }
        if ($X -ge $width) { $X = $width - 1 }
        if ($Y -ge $height) { $Y = $height - 1 }
        [Console]::SetCursorPosition($X, $Y)
    }
    catch { }
}

function Write-At {
    param(
        [int]$X,
        [int]$Y,
        [string]$Text,
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )
    Set-SafeCursor -X $X -Y $Y
    try {
        [Console]::ForegroundColor = $Color
        [Console]::Write($Text)
    }
    catch { Write-Host -NoNewline $Text }
}

$computerName = if ($env:COMPUTERNAME) { $env:COMPUTERNAME } else { 'Computer' }
$userName = if ($env:USERNAME) { $env:USERNAME } else { 'User' }
$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
$computer = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
$processor = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
$board = Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1
$bios = Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
$videoAdapters = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
$systemDrive = if ($os -and $os.SystemDrive) { $os.SystemDrive } else { $env:SystemDrive }
$systemDisk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$systemDrive'" -ErrorAction SilentlyContinue
$osDetails = Get-ItemProperty `
    -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' `
    -ErrorAction SilentlyContinue

$osName = if ($os -and $os.Caption) { $os.Caption.Trim() } else { 'Unavailable' }
$osVersion = if ($os -and $os.Version) { $os.Version } else { 'Unavailable' }
$osBuild = if ($os -and $os.BuildNumber) { $os.BuildNumber } else { 'Unavailable' }
$osRelease = if ($osDetails -and $osDetails.DisplayVersion) { $osDetails.DisplayVersion } elseif ($osDetails -and $osDetails.ReleaseId) { $osDetails.ReleaseId } else { 'Unavailable' }
$architecture = if ($os -and $os.OSArchitecture) { $os.OSArchitecture } else { 'Unavailable' }
$systemModel = if ($computer -and $computer.Model) { $computer.Model.Trim() } else { 'Unavailable' }
$systemManufacturer = if ($computer -and $computer.Manufacturer) { $computer.Manufacturer.Trim() } else { 'Unavailable' }
$cpuName = if ($processor -and $processor.Name) { $processor.Name.Trim() } else { 'Unavailable' }
$cpuCores = if ($processor -and $processor.NumberOfCores) { $processor.NumberOfCores } else { 'Unavailable' }
$cpuThreads = if ($processor -and $processor.NumberOfLogicalProcessors) { $processor.NumberOfLogicalProcessors } else { 'Unavailable' }
$cpuSpeed = if ($processor -and $processor.MaxClockSpeed) { '{0:N2} GHz' -f ($processor.MaxClockSpeed / 1000) } else { 'Unavailable' }
$memoryTotal = if ($computer -and $computer.TotalPhysicalMemory) { [math]::Round($computer.TotalPhysicalMemory / 1GB, 1) } else { $null }
$memoryFree = if ($os -and $os.FreePhysicalMemory) { [math]::Round($os.FreePhysicalMemory / 1MB, 1) } else { $null }
$memoryInUse = if ($null -ne $memoryTotal -and $null -ne $memoryFree) { [math]::Round($memoryTotal - $memoryFree, 1) } else { $null }
$memoryDetails = if ($null -ne $memoryTotal -and $null -ne $memoryFree) {
    "$memoryInUse GB used / $memoryFree GB free / $memoryTotal GB total"
}
elseif ($null -ne $memoryTotal) {
    "$memoryTotal GB total"
}
else {
    'Unavailable'
}
$gpuNames = @($videoAdapters | Where-Object { $_.Name } | ForEach-Object { $_.Name.Trim() } | Select-Object -Unique)
$gpuDetails = if ($gpuNames.Count -gt 0) { $gpuNames -join ', ' } else { 'Unavailable' }
$boardDetails = if ($board -and ($board.Manufacturer -or $board.Product)) {
    (@($board.Manufacturer, $board.Product) | Where-Object { $_ }) -join ' '
}
else {
    'Unavailable'
}
$biosDetails = if ($bios) {
    $biosValues = @($bios.Manufacturer, $bios.SMBIOSBIOSVersion) | Where-Object { $_ }
    if ($bios.ReleaseDate) {
        $biosValues += ([datetime]$bios.ReleaseDate).ToString('yyyy-MM-dd')
    }
    if ($biosValues.Count -gt 0) { $biosValues -join ' / ' } else { 'Unavailable' }
}
else {
    'Unavailable'
}
$storageDetails = if ($systemDisk -and $systemDisk.Size -gt 0) {
    '{0}: {1:N1} GB free / {2:N1} GB total' -f $systemDrive, ($systemDisk.FreeSpace / 1GB), ($systemDisk.Size / 1GB)
}
else {
    'Unavailable'
}
$uptimeDetails = if ($os -and $os.LastBootUpTime) {
    $uptime = (Get-Date) - $os.LastBootUpTime
    '{0}d {1}h {2}m' -f [math]::Floor($uptime.TotalDays), $uptime.Hours, $uptime.Minutes
}
else {
    'Unavailable'
}
$powerDetails = if ($computer -and $computer.PCSystemType -in @(2, 8)) { 'Laptop' } else { 'Desktop / other' }

$infoEntries = @(
    @{ Label = "$userName@$computerName"; Value = '' }
    @{ Label = '------------------------'; Value = '' }
    @{ Label = 'OS'; Value = $osName }
    @{ Label = 'Release / build'; Value = "$osRelease / $osBuild ($osVersion)" }
    @{ Label = 'Architecture'; Value = $architecture }
    @{ Label = 'Device'; Value = "$systemManufacturer $systemModel" }
    @{ Label = 'Device type'; Value = $powerDetails }
    @{ Label = 'CPU'; Value = "$cpuName ($cpuCores cores / $cpuThreads threads, up to $cpuSpeed)" }
    @{ Label = 'Memory'; Value = $memoryDetails }
    @{ Label = 'GPU'; Value = $gpuDetails }
    @{ Label = 'Motherboard'; Value = $boardDetails }
    @{ Label = 'BIOS'; Value = $biosDetails }
    @{ Label = 'System drive'; Value = $storageDetails }
    @{ Label = 'Uptime'; Value = $uptimeDetails }
    @{ Label = 'Shell'; Value = "PowerShell $($PSVersionTable.PSVersion)" }
    @{ Label = 'Theme'; Value = 'Dark Terminal' }
)

$leftX = 2
$topY = 2
$rightX = 42
$consoleSize = Get-SafeConsoleSize
$maxInfoWidth = [math]::Max(24, [int]$consoleSize[0] - $rightX - 2)
$info = New-Object System.Collections.Generic.List[string]
foreach ($entry in $infoEntries) {
    $text = if ($entry.Value) { '{0}: {1}' -f $entry.Label, $entry.Value } else { $entry.Label }
    while ($text.Length -gt $maxInfoWidth) {
        $breakAt = $text.LastIndexOf(' ', $maxInfoWidth)
        if ($breakAt -lt 1) { $breakAt = $maxInfoWidth }
        $info.Add($text.Substring(0, $breakAt))
        $text = '  ' + $text.Substring($breakAt).TrimStart()
    }
    $info.Add($text)
}

Clear-Host
try {
    [Console]::BackgroundColor = [ConsoleColor]::Black
    [Console]::ForegroundColor = $textColor
    [Console]::CursorVisible = $false
}
catch { }

for ($index = 0; $index -lt $info.Count; $index++) {
    $color = if ($index -lt 2) { $accentColor } else { $textColor }
    Write-At -X $rightX -Y ($topY + $index) -Text $info[$index] -Color $color
}

for ($lineIndex = 0; $lineIndex -lt $logo.Count; $lineIndex++) {
    $line = $logo[$lineIndex]
    for ($length = 1; $length -le $line.Length; $length++) {
        Write-At -X $leftX -Y ($topY + $lineIndex) -Text $line.Substring(0, $length) -Color $logoColor
        Start-Sleep -Milliseconds 10
    }
}

$barY = $topY + [math]::Max($logo.Count, $info.Count) + 1
$barX = $rightX
$barColors = @(
    [ConsoleColor]::DarkRed, [ConsoleColor]::Red,
    [ConsoleColor]::DarkYellow, [ConsoleColor]::Yellow,
    [ConsoleColor]::DarkGreen, [ConsoleColor]::Green,
    [ConsoleColor]::DarkCyan, [ConsoleColor]::Cyan,
    [ConsoleColor]::DarkBlue, [ConsoleColor]::Blue,
    [ConsoleColor]::DarkMagenta, [ConsoleColor]::Magenta
)
for ($index = 0; $index -lt $barColors.Count; $index++) {
    Write-At -X ($barX + ($index * 4)) -Y $barY -Text '    ' -Color $barColors[$index]
}

$promptY = $barY + 2
$prompt = "$userName@$computerName ~\projects\scriptinstall > "
Write-At -X $leftX -Y $promptY -Text $prompt -Color $labelColor
$command = ' powershell.exe -NoProfile'
$commandX = $leftX + $prompt.Length
for ($index = 1; $index -le $command.Length; $index++) {
    Write-At -X $commandX -Y $promptY -Text $command.Substring(0, $index) -Color $commandColor
    Start-Sleep -Milliseconds 25
}
$cursorX = $commandX + $command.Length
for ($index = 1; $index -le 4; $index++) {
    $cursor = if (($index % 2) -eq 1) { '_' } else { ' ' }
    Write-At -X $cursorX -Y $promptY -Text $cursor -Color $accentColor
    Start-Sleep -Milliseconds 200
}
try { [Console]::CursorVisible = $true } catch { }

# ==============================
# Windows Toolkit GUI
# ==============================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# ==============================
# Afisare status
# ==============================

function Show-Status {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )

if ($null -ne $script:statusLabel) {
        $script:statusLabel.Text = $Message
        $script:statusLabel.Refresh()
    }
}

# ==============================
# Descarcare fisier
# ==============================

function Invoke-RemoteFileDownload {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url,

[Parameter(Mandatory = $true)]
        [string]$Destination
    )

try {
        $folder = Split-Path `
            -Path $Destination `
            -Parent

if (-not (Test-Path -LiteralPath $folder)) {
            New-Item `
                -Path $folder `
                -ItemType Directory `
                -Force `
                -ErrorAction Stop | Out-Null
        }

Show-Status `
            -Message "Se descarca $([System.IO.Path]::GetFileName($Destination))..."

$bitsCommand = Get-Command `
            -Name 'Start-BitsTransfer' `
            -ErrorAction SilentlyContinue

if ($null -ne $bitsCommand) {
            try {
                Start-BitsTransfer `
                    -Source $Url `
                    -Destination $Destination `
                    -DisplayName 'Windows Toolkit' `
                    -Description 'Descarcare fisier' `
                    -ErrorAction Stop
            }
            catch {
                Show-Status `
                    -Message 'BITS a esuat. Se foloseste descarcarea alternativa.'

Invoke-WebRequest `
                    -Uri $Url `
                    -OutFile $Destination `
                    -UseBasicParsing `
                    -ErrorAction Stop
            }
        }
        else {
            Invoke-WebRequest `
                -Uri $Url `
                -OutFile $Destination `
                -UseBasicParsing `
                -ErrorAction Stop
        }

if (-not (Test-Path -LiteralPath $Destination)) {
            throw "Fisierul nu a fost gasit dupa descarcare: $Destination"
        }

if ((Get-Item -LiteralPath $Destination -ErrorAction Stop).Length -eq 0) {
            throw "Fisierul descarcat este gol: $Destination"
        }

Show-Status -Message 'Descarcarea s-a terminat.'
        return $true
    }
    catch {
        Show-Status -Message 'Descarcarea a esuat.'
        throw "Eroare la descarcare: $($_.Exception.Message)"
    }
}

# ==============================
# Creare shortcut pe Desktop (fara dubluri + fallback pe .exe)
# ==============================

function New-DesktopShortcutFromStartMenu {
    param(
        [Parameter(Mandatory = $true)]
        [string]$AppName
    )

    try {
        $appShortcutMap = @{
            'Google Chrome'                       = @{ Patterns = @('Google Chrome'); Exe = @('chrome.exe') }
            'Brave'                               = @{ Patterns = @('Brave'); Exe = @('brave.exe') }
            'Adobe Acrobat Reader'                = @{ Patterns = @('Adobe Acrobat*', 'Acrobat Reader*'); Exe = @('Acrobat.exe', 'AcroRd32.exe') }
            'TeamViewer'                          = @{ Patterns = @('TeamViewer'); Exe = @('TeamViewer.exe') }
            'UltraViewer'                         = @{ Patterns = @('UltraViewer'); Exe = @('UltraViewer_Desktop.exe') }
            'AnyDesk'                             = @{ Patterns = @('AnyDesk'); Exe = @('AnyDesk.exe') }
            'WinRAR'                              = @{ Patterns = @('WinRAR'); Exe = @('WinRAR.exe') }
            'VLC Media Player'                    = @{ Patterns = @('VLC media player', 'VLC'); Exe = @('vlc.exe') }
            '7-Zip'                               = @{ Patterns = @('7-Zip File Manager', '7-Zip'); Exe = @('7zFM.exe') }
            'Spotify'                             = @{ Patterns = @('Spotify'); Exe = @('Spotify.exe') }
            'Notepad++'                           = @{ Patterns = @('Notepad++'); Exe = @('notepad++.exe') }
            'Java 8 x64 (Temurin / AdoptOpenJDK)' = @{ Skip = $true }
            'Google Earth Pro'                    = @{ Patterns = @('Google Earth Pro'); Exe = @('googleearth.exe') }
            'Winamp'                              = @{ Patterns = @('Winamp'); Exe = @('winamp.exe') }
            'Malwarebytes'                        = @{ Patterns = @('Malwarebytes'); Exe = @('Malwarebytes.exe') }
            'Steam'                               = @{ Patterns = @('Steam'); Exe = @('steam.exe') }
            'Hard Disk Sentinel Standard'         = @{ Patterns = @('Hard Disk Sentinel*'); Exe = @('HDSentinel.exe') }
            'CrystalDiskInfo'                     = @{ Patterns = @('CrystalDiskInfo*'); Exe = @('DiskInfo64.exe', 'DiskInfo32.exe') }
            'HWiNFO'                              = @{ Patterns = @('HWiNFO*'); Exe = @('HWiNFO64.exe', 'HWiNFO32.exe') }
            'CPU-Z'                               = @{ Patterns = @('*CPU-Z*'); Exe = @('cpuz.exe') }
            'GPU-Z'                               = @{ Patterns = @('*GPU-Z*'); Exe = @('GPU-Z*.exe') }
            'CrystalDiskMark'                     = @{ Patterns = @('CrystalDiskMark*'); Exe = @('DiskMark64.exe', 'DiskMark32.exe') }
            'Rufus'                               = @{ Patterns = @('Rufus*'); Exe = @('rufus*.exe') }
            'Everything'                          = @{ Patterns = @('Everything'); Exe = @('Everything.exe') }
            'TreeSize Free'                       = @{ Patterns = @('TreeSize Free*'); Exe = @('TreeSizeFree.exe') }
            'Revo Uninstaller'                    = @{ Patterns = @('Revo Uninstaller*'); Exe = @('RevoUnin.exe') }
            'BlueScreenView'                      = @{ Patterns = @('BlueScreenView*'); Exe = @('BlueScreenView.exe') }
            'OCCT Personal Edition'               = @{ Patterns = @('OCCT*'); Exe = @('OCCT.exe') }
            'FurMark 2'                           = @{ Patterns = @('FurMark*'); Exe = @('FurMark.exe', 'FurMark2.exe') }
            'Cinebench R23'                       = @{ Patterns = @('Cinebench*'); Exe = @('Cinebench.exe') }
            'Autoruns'                            = @{ Patterns = @('Autoruns*'); Exe = @('Autoruns*.exe') }
            'Process Explorer'                    = @{ Patterns = @('Process Explorer*'); Exe = @('procexp*.exe') }
            'Malwarebytes AdwCleaner'             = @{ Patterns = @('AdwCleaner*'); Exe = @('adwcleaner*.exe') }
            'Snappy Driver Installer'             = @{ Patterns = @('Snappy Driver Installer*'); Exe = @('SDI*.exe', 'snappy*.exe') }
        }

        $meta = $appShortcutMap[$AppName]
        if ($null -ne $meta -and $meta.Skip) {
            return 'Skipped'
        }

        $searchPatterns = if ($null -ne $meta -and $meta.Patterns) {
            $meta.Patterns
        }
        else {
            @("*$AppName*")
        }

        $exePatterns = if ($null -ne $meta -and $meta.Exe) {
            $meta.Exe
        }
        else {
            @()
        }

        $userDesktop = [Environment]::GetFolderPath('Desktop')
        $publicDesktop = [Environment]::GetFolderPath('CommonDesktopDirectory')

        if ([string]::IsNullOrWhiteSpace($userDesktop)) {
            return 'NotFound'
        }

        $desktopPaths = @($userDesktop, $publicDesktop) |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_) } |
            Select-Object -Unique

        $wshShell = New-Object -ComObject WScript.Shell

        $testShortcutMatch = {
            param($Item)
            foreach ($pattern in $searchPatterns) {
                if ($Item.BaseName -like $pattern) {
                    return $true
                }
            }
            if ($Item.Extension -eq '.lnk' -and $exePatterns.Count -gt 0) {
                try {
                    $lnk = $wshShell.CreateShortcut($Item.FullName)
                    if ($lnk.TargetPath) {
                        $targetLeaf = [System.IO.Path]::GetFileName($lnk.TargetPath)
                        foreach ($exePattern in $exePatterns) {
                            if ($targetLeaf -like $exePattern) {
                                return $true
                            }
                        }
                    }
                }
                catch { }
            }
            return $false
        }

        # 1. Verificam daca shortcut-ul exista deja pe User Desktop sau pe Public Desktop
        $existingDesktopShortcuts = @()
        foreach ($dPath in $desktopPaths) {
            $items = Get-ChildItem -LiteralPath $dPath -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Extension -in @('.lnk', '.url') }
            foreach ($item in $items) {
                if (& $testShortcutMatch $item) {
                    $existingDesktopShortcuts += $item
                }
            }
        }

        # Daca exista dubluri, stergem dublura de pe User Desktop
        if ($existingDesktopShortcuts.Count -gt 1) {
            $publicMatch = $existingDesktopShortcuts | Where-Object { $_.DirectoryName -eq $publicDesktop } | Select-Object -First 1
            $userMatches = @($existingDesktopShortcuts | Where-Object { $_.DirectoryName -eq $userDesktop })

            if ($null -ne $publicMatch -and $userMatches.Count -gt 0) {
                foreach ($dup in $userMatches) {
                    Remove-Item -LiteralPath $dup.FullName -Force -ErrorAction SilentlyContinue
                }
                return 'AlreadyExists'
            }
            elseif ($userMatches.Count -gt 1) {
                for ($idx = 1; $idx -lt $userMatches.Count; $idx++) {
                    Remove-Item -LiteralPath $userMatches[$idx].FullName -Force -ErrorAction SilentlyContinue
                }
                return 'AlreadyExists'
            }
        }

        if ($existingDesktopShortcuts.Count -ge 1) {
            return 'AlreadyExists'
        }

        # 2. Cautam in Start Menu (User + ProgramData)
        $startMenuPaths = @(
            (Join-Path -Path $env:APPDATA -ChildPath 'Microsoft\Windows\Start Menu\Programs'),
            (Join-Path -Path $env:ProgramData -ChildPath 'Microsoft\Windows\Start Menu\Programs')
        ) | Where-Object { Test-Path -LiteralPath $_ }

        $excludedWords = @('*uninstall*', '*dezinstalare*', '*help*', '*manual*', '*readme*', '*website*', '*license*', '*diagnostic*', '*safe mode*', '*reset*')
        $foundStartMenuShortcut = $null

        foreach ($startMenuPath in $startMenuPaths) {
            $allShortcuts = Get-ChildItem -LiteralPath $startMenuPath -Filter '*.lnk' -File -Recurse -ErrorAction SilentlyContinue |
                Where-Object {
                    $name = $_.BaseName
                    $isExcluded = $false
                    foreach ($ex in $excludedWords) {
                        if ($name -like $ex) {
                            $isExcluded = $true
                            break
                        }
                    }
                    -not $isExcluded
                }

            foreach ($item in $allShortcuts) {
                if (& $testShortcutMatch $item) {
                    $foundStartMenuShortcut = $item
                    break
                }
            }

            if ($null -ne $foundStartMenuShortcut) {
                break
            }
        }

        if ($null -ne $foundStartMenuShortcut) {
            $desktopShortcut = Join-Path -Path $userDesktop -ChildPath $foundStartMenuShortcut.Name
            Copy-Item -LiteralPath $foundStartMenuShortcut.FullName -Destination $desktopShortcut -Force -ErrorAction Stop
            return 'Created'
        }

        # 3. Fallback: cautam direct executabilul (.exe) si cream shortcut-ul pe Desktop
        if ($exePatterns.Count -gt 0) {
            $searchRoots = @(
                $env:ProgramFiles,
                ${env:ProgramFiles(x86)},
                (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Programs'),
                (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Microsoft\WinGet\Packages')
            ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_) } | Select-Object -Unique

            $foundExe = $null
            foreach ($root in $searchRoots) {
                foreach ($exePattern in $exePatterns) {
                    $foundExe = Get-ChildItem -LiteralPath $root -Filter $exePattern -File -Recurse -Depth 3 -ErrorAction SilentlyContinue |
                        Where-Object { $_.FullName -notmatch 'Uninstall|Updater|CrashReport' } |
                        Select-Object -First 1
                    if ($null -ne $foundExe) {
                        break
                    }
                }
                if ($null -ne $foundExe) {
                    break
                }
            }

            if ($null -ne $foundExe) {
                $safeShortcutName = ($AppName -replace '[\\/:*?"<>|]', '').Trim() + '.lnk'
                $desktopShortcutPath = Join-Path -Path $userDesktop -ChildPath $safeShortcutName
                $newShortcut = $wshShell.CreateShortcut($desktopShortcutPath)
                $newShortcut.TargetPath = $foundExe.FullName
                $newShortcut.WorkingDirectory = $foundExe.DirectoryName
                $newShortcut.IconLocation = "$($foundExe.FullName),0"
                $newShortcut.Save()
                return 'Created'
            }
        }

        return 'NotFound'
    }
    catch {
        throw "Nu s-a putut crea shortcut-ul pentru ${AppName}: $($_.Exception.Message)"
    }
}

# ==============================
# Instalare aplicatie prin winget
# ==============================

function Ensure-WingetAvailable {
    $wingetCommand = Get-Command `
        -Name 'winget.exe' `
        -ErrorAction SilentlyContinue

    if ($null -ne $wingetCommand) {
        return $wingetCommand.Source
    }

    $minimumWindowsVersion = [version]'10.0.17763'
    $currentWindowsVersion = [Environment]::OSVersion.Version
    if ($currentWindowsVersion -lt $minimumWindowsVersion) {
        throw "Microsoft App Installer (winget) necesita Windows 10 versiunea 1809 (build 17763) sau mai nou. Acest PC ruleaza Windows build $($currentWindowsVersion.Build)."
    }

    $installerPath = Join-Path `
        -Path ([System.IO.Path]::GetTempPath()) `
        -ChildPath ('WindowsToolkit-AppInstaller_{0}.msixbundle' -f [Guid]::NewGuid().ToString('N'))
    $storeUrl = 'https://apps.microsoft.com/detail/9nblggh4nns1'
    $registrationError = $null

    try {
        Show-Status -Message 'Se configureaza Microsoft App Installer...'

        try {
            Add-AppxPackage `
                -RegisterByFamilyName `
                -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' `
                -ErrorAction Stop
        }
        catch {
            $registrationError = $_.Exception.Message
        }

        for ($attempt = 0; $attempt -lt 5; $attempt++) {
            $wingetCommand = Get-Command `
                -Name 'winget.exe' `
                -ErrorAction SilentlyContinue

            if ($null -ne $wingetCommand) {
                return $wingetCommand.Source
            }

            Start-Sleep -Seconds 1
        }

        Invoke-RemoteFileDownload `
            -Url 'https://aka.ms/getwinget' `
            -Destination $installerPath | Out-Null

        Show-Status -Message 'Se instaleaza Microsoft App Installer...'
        Add-AppxPackage `
            -Path $installerPath `
            -ErrorAction Stop

        for ($attempt = 0; $attempt -lt 10; $attempt++) {
            $wingetCommand = Get-Command `
                -Name 'winget.exe' `
                -ErrorAction SilentlyContinue

            if ($null -ne $wingetCommand) {
                break
            }

            Start-Sleep -Seconds 1
        }

        if ($null -eq $wingetCommand) {
            Add-AppxPackage `
                -RegisterByFamilyName `
                -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' `
                -ErrorAction Stop

            for ($attempt = 0; $attempt -lt 5; $attempt++) {
                $wingetCommand = Get-Command `
                    -Name 'winget.exe' `
                    -ErrorAction SilentlyContinue

                if ($null -ne $wingetCommand) {
                    break
                }

                Start-Sleep -Seconds 1
            }
        }

        if ($null -eq $wingetCommand) {
            throw 'App Installer a fost instalat, dar winget nu este disponibil in aceasta sesiune.'
        }

        return $wingetCommand.Source
    }
    catch {
        $details = $_.Exception.Message
        if ($registrationError) {
            $details = "$details`r`nInregistrarea initiala: $registrationError"
        }

        throw "Nu s-a putut instala sau configura automat Microsoft App Installer. $details`r`nInstaleaza-l din Microsoft Store: $storeUrl"
    }
    finally {
        if (Test-Path -LiteralPath $installerPath -PathType Leaf) {
            try {
                Remove-Item `
                    -LiteralPath $installerPath `
                    -Force `
                    -ErrorAction Stop
            }
            catch {
                Write-Warning "Nu s-a putut sterge pachetul temporar $installerPath : $($_.Exception.Message)"
            }
        }
    }
}


function Install-WingetPackage {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Id,

        [Parameter(Mandatory = $true)]
        [string]$Name,

        [string]$Architecture = '',

        [ref]$FailureReason
    )

    $wingetCommand = Get-Command `
        -Name 'winget.exe' `
        -ErrorAction SilentlyContinue

    if ($null -eq $wingetCommand) {
        $message = 'winget nu este disponibil dupa configurarea Microsoft App Installer.'
        if ($null -ne $FailureReason) {
            $FailureReason.Value = $message
            return $false
        }
        throw $message
    }


    try {
        Show-Status -Message "Se instaleaza $Name..."

        $arguments = @(
            'install'
            '--id'
            $Id
            '--exact'
            '--silent'
            '--accept-package-agreements'
            '--accept-source-agreements'
            '--disable-interactivity'
        )

        if ($Architecture) {
            $arguments += @('--architecture', $Architecture)
        }

        $process = Start-Process `
            -FilePath $wingetCommand.Source `
            -ArgumentList $arguments `
            -Wait `
            -PassThru `
            -WindowStyle Hidden

        if ($process.ExitCode -ne 0 -and $process.ExitCode -ne 3010) {
            if ($null -ne $FailureReason) {
                $FailureReason.Value = "Cod winget: $($process.ExitCode)"
            }
            Show-Status `
                -Message "Instalarea pentru $Name a esuat. Cod: $($process.ExitCode)"

            return $false
        }

        Show-Status `
            -Message "$Name a fost instalat. Se cauta shortcut-ul..."

        Start-Sleep -Seconds 3

        $shortcutResult = 'NotFound'
        $shortcutCreationFailed = $false
        try {
            $shortcutResult = New-DesktopShortcutFromStartMenu `
                -AppName $Name
        }
        catch {
            $shortcutCreationFailed = $true
            Show-Status "$Name a fost instalat, dar shortcut-ul nu a putut fi creat."
            [System.Windows.Forms.MessageBox]::Show(
                $_.Exception.Message,
                'Shortcut - Windows Toolkit',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
        }

        if ($shortcutResult -eq 'Created') {
            Show-Status `
                -Message "$Name a fost instalat si shortcut-ul a fost creat pe Desktop."
        }
        elseif ($shortcutResult -eq 'AlreadyExists') {
            Show-Status `
                -Message "$Name a fost instalat; shortcut-ul exista deja."
        }
        elseif ($shortcutResult -eq 'Skipped') {
            Show-Status `
                -Message "$Name a fost instalat; crearea shortcut-ului nu este necesara."
        }
        elseif (-not $shortcutCreationFailed -and $shortcutResult -eq 'NotFound') {
            Show-Status `
                -Message "$Name a fost instalat, dar shortcut-ul nu a fost gasit."
        }
        elseif (-not $shortcutCreationFailed) {
            throw "Rezultat neasteptat la crearea shortcut-ului pentru $Name : $shortcutResult"
        }

        return $true
    }
    catch {
        Show-Status `
            -Message "Instalarea pentru $Name a esuat."

        if ($null -ne $FailureReason) {
            $FailureReason.Value = $_.Exception.Message
        }
        else {
            [System.Windows.Forms.MessageBox]::Show(
                "Eroare la instalarea aplicatiei ${Name}:`r`n$($_.Exception.Message)",
                'Windows Toolkit - Eroare',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            ) | Out-Null
        }

        return $false
    }
}


function Get-DownloadsFolder {
    $downloadsFolder = [Environment]::GetFolderPath(
        [Environment+SpecialFolder]::UserProfile
    ) | ForEach-Object { Join-Path -Path $_ -ChildPath 'Downloads' }

    $registryFolder = Get-ItemProperty `
        -Path 'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' `
        -Name '{374DE290-123F-4565-9164-39C4925E467B}' `
        -ErrorAction SilentlyContinue

    if ($registryFolder) {
        $resolvedFolder = [Environment]::ExpandEnvironmentVariables(
            $registryFolder.'{374DE290-123F-4565-9164-39C4925E467B}'
        )
        if ($resolvedFolder) {
            $downloadsFolder = $resolvedFolder
        }
    }

    if (-not (Test-Path -LiteralPath $downloadsFolder)) {
        New-Item `
            -Path $downloadsFolder `
            -ItemType Directory `
            -Force `
            -ErrorAction Stop | Out-Null
    }

    return $downloadsFolder
}


function Download-TemurinJre {
    param(
        [Parameter(Mandatory = $true)]
        [string]$JavaVersion,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    try {
        Show-Status -Message "Se cauta $Name..."
        $apiUrl = 'https://api.adoptium.net/v3/assets/latest/{0}/hotspot?architecture=x64&heap_size=normal&image_type=jre&os=windows' -f $JavaVersion
        $assets = Invoke-RestMethod -Uri $apiUrl -UseBasicParsing -ErrorAction Stop
        $asset = @($assets | Where-Object {
            $_.binary.installer.name -like '*.msi'
        } | Select-Object -First 1)

        if ($asset.Count -eq 0) {
            throw "Nu s-a gasit un installer MSI pentru Java $JavaVersion x64."
        }

        $package = $asset[0].binary.installer
        $downloadsFolder = Get-DownloadsFolder
        $installerPath = Join-Path `
            -Path $downloadsFolder `
            -ChildPath ('Java-{0}-Temurin-x64.msi' -f $JavaVersion)

        Show-Status -Message "Se descarca $Name in Downloads..."
        Invoke-RemoteFileDownload `
            -Url $package.link `
            -Destination $installerPath

        if ($package.checksum) {
            $actualHash = (Get-FileHash -LiteralPath $installerPath -Algorithm SHA256 -ErrorAction Stop).Hash
            if ($actualHash -ne $package.checksum.ToUpperInvariant()) {
                throw 'Checksum-ul installerului Java nu corespunde publicatiei Temurin.'
            }
        }

        Show-Status -Message "$Name a fost descarcat in Downloads."
        $process = Start-Process `
            -FilePath "$env:WINDIR\System32\msiexec.exe" `
            -ArgumentList @('/i', "`"$installerPath`"") `
            -Verb RunAs `
            -Wait `
            -PassThru

        if ($process.ExitCode -ne 0 -and $process.ExitCode -ne 3010) {
            Show-Status -Message "Instalarea pentru $Name a esuat. Cod: $($process.ExitCode)"
            return $false
        }

        return $true
    }
    catch {
        Show-Status -Message "Descărcarea pentru $Name a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la descărcarea aplicatiei ${Name}:`r`n$($_.Exception.Message)",
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }
}


function Download-JarFix {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url
    )

    $expectedHash = '3A00C5B808954E9DCA76418506EACEC9CB1CB0FD844318A896EBAE787F5EAAE2'

    try {
        $downloadsFolder = Get-DownloadsFolder
        $jarFixPath = Join-Path -Path $downloadsFolder -ChildPath 'JarFix.exe'

        Show-Status -Message 'Se descarca JarFix in Downloads...'
        Invoke-RemoteFileDownload `
            -Url $Url `
            -Destination $jarFixPath

        $actualHash = (Get-FileHash -LiteralPath $jarFixPath -Algorithm SHA256 -ErrorAction Stop).Hash
        if ($actualHash -ne $expectedHash) {
            throw 'Checksum-ul JarFix nu corespunde publicatiei oficiale.'
        }

        Show-Status -Message 'JarFix a fost descarcat in Downloads.'
        $process = Start-Process `
            -FilePath $jarFixPath `
            -Wait `
            -PassThru `
            -Verb RunAs

        if ($process.ExitCode -ne 0) {
            Show-Status -Message "JarFix s-a terminat cu codul $($process.ExitCode)."
            return $false
        }

        return $true
    }
    catch {
        Show-Status -Message 'JarFix nu a putut fi descarcat sau executat.'
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la rularea JarFix:`r`n$($_.Exception.Message)",
            'JarFix - Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }
}


$form = New-Object System.Windows.Forms.Form
$form.Text = 'Windows Toolkit'
$form.Size = New-Object System.Drawing.Size(620, 635)
$form.StartPosition = 'CenterScreen'
$form.MaximizeBox = $false
$form.FormBorderStyle = 'FixedSingle'

$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Location = New-Object System.Drawing.Point(10, 10)
$tabs.Size = New-Object System.Drawing.Size(585, 540)
$form.Controls.Add($tabs)

# 1. Install Apps
$tabApps = New-Object System.Windows.Forms.TabPage
$tabApps.Text = 'Install Apps'
[void]$tabs.TabPages.Add($tabApps)

$appList = @(
    [PSCustomObject]@{ Name = 'Google Chrome'; Id = 'Google.Chrome'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Browser web pentru site-uri, conturi si aplicatii online.' },
    [PSCustomObject]@{ Name = 'Brave'; Id = 'Brave.Brave'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Browser web axat pe confidentialitate, cu blocarea integrata a reclamelor si trackerelor.' },
    [PSCustomObject]@{ Name = 'Adobe Acrobat Reader'; Id = 'Adobe.Acrobat.Reader.64-bit'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Deschide, citeste, semneaza si adnoteaza documente PDF.' },
    [PSCustomObject]@{ Name = 'TeamViewer'; Id = 'TeamViewer.TeamViewer'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Acces si asistenta la distanta pentru conectarea la alte calculatoare. Foloseste-l doar cu persoane de incredere.' },
    [PSCustomObject]@{ Name = 'UltraViewer'; Id = 'DucFabulous.UltraViewer'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Aplicatie de control si asistenta la distanta pentru calculatoare Windows.' },
    [PSCustomObject]@{ Name = 'AnyDesk'; Id = 'AnyDesk.AnyDesk'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Acces la distanta si suport tehnic pentru alte dispozitive. Acorda acces numai persoanelor de incredere.' },
    [PSCustomObject]@{ Name = 'WinRAR'; Id = 'RARLab.WinRAR'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Deschide si creeaza arhive, inclusiv RAR si ZIP.' },
    [PSCustomObject]@{ Name = 'VLC Media Player'; Id = 'VideoLAN.VLC'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Reda majoritatea formatelor video si audio fara pachete suplimentare de codec-uri.' },
    [PSCustomObject]@{ Name = '7-Zip'; Id = '7zip.7zip'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Arhiveaza si extrage fisiere, inclusiv formate 7z si ZIP.' },
    [PSCustomObject]@{ Name = 'Spotify'; Id = 'Spotify.Spotify'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Reda muzica, podcasturi si alte continuturi audio online.' },
    [PSCustomObject]@{ Name = 'Notepad++'; Id = 'Notepad++.Notepad++'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Editor de text si cod sursa cu evidentierea sintaxei si functii pentru programare.' },
    [PSCustomObject]@{ Name = 'Java 8 x64 (Temurin JRE)'; JavaVersion = '8'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 8 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 11 x64 (Temurin JRE)'; JavaVersion = '11'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 11 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 17 x64 (Temurin JRE)'; JavaVersion = '17'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 17 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 21 x64 (Temurin JRE)'; JavaVersion = '21'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 21 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'JarFix'; JavaVersion = ''; Id = ''; Architecture = ''; Kind = 'JarFix'; Url = 'https://johann.loefflmann.net/downloads/jarfix.exe'; Description = 'Descarca JarFix in Downloads si repara asocierea fisierelor .jar.' },
    [PSCustomObject]@{ Name = 'Google Earth Pro'; Id = 'Google.EarthPro'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Exploreaza globul cu imagini satelitare, harti si instrumente geografice.' },
    [PSCustomObject]@{ Name = 'Winamp'; Id = 'Winamp.Winamp'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Player audio pentru colectii muzicale si redare de fisiere locale.' },
    [PSCustomObject]@{ Name = 'Malwarebytes'; Id = 'Malwarebytes.Malwarebytes'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Scaneaza si ajuta la eliminarea malware-ului si a altor programe nedorite.' },
    [PSCustomObject]@{ Name = 'Steam'; Id = 'Valve.Steam'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Platforma pentru cumpararea, descarcarea si lansarea jocurilor pentru PC.' },
    [PSCustomObject]@{ Name = 'Microsoft App Installer (winget)'; Id = ''; Architecture = ''; Kind = 'AppInstaller'; Url = ''; Description = 'Instaleaza sau configureaza managerul oficial winget necesar pentru instalarea aplicatiilor. Necesita Windows 10 versiunea 1809 (build 17763) sau mai nou.' }
)

$appToolTip = New-Object System.Windows.Forms.ToolTip
$appToolTip.AutoPopDelay = 15000
$appToolTip.InitialDelay = 400
$appToolTip.ReshowDelay = 100
$appToolTip.ShowAlways = $true

$appChecks = @()
$leftColumnCount = [int][Math]::Ceiling($appList.Count / 2)

for ($i = 0; $i -lt $appList.Count; $i++) {
    if ($i -lt $leftColumnCount) {
        $columnX = 20
        $row = $i
    }
    else {
        $columnX = 300
        $row = $i - $leftColumnCount
    }

    $app = $appList[$i]
    $check = New-Object System.Windows.Forms.CheckBox
    $check.Text = $app.Name
    $check.Tag = $app
    $check.Location = New-Object System.Drawing.Point(
        $columnX,
        (15 + ($row * 32))
    )
    $check.Size = New-Object System.Drawing.Size(260, 24)
    $check.UseVisualStyleBackColor = $true

    $tabApps.Controls.Add($check)
    $appToolTip.SetToolTip($check, $app.Description)
    $appChecks += $check

}

$installButton = New-Object System.Windows.Forms.Button
$installButton.Text = 'Install Selected'
$installButton.Size = New-Object System.Drawing.Size(160, 38)
$installButton.Location = New-Object System.Drawing.Point(205, 350)
$tabApps.Controls.Add($installButton)

$installButton.Add_Click({
    $selected = @(
        $appChecks |
            Where-Object { $_.Checked }
    )

if ($selected.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza cel putin o aplicatie.',
            'Windows Toolkit'
        )
        return
    }

$installButton.Enabled = $false

try {
        $wingetSelected = @(
            $selected |
                Where-Object { $_.Tag.Kind -eq 'Winget' }
        )
        $appInstallerSelected = @(
            $selected |
                Where-Object { $_.Tag.Kind -eq 'AppInstaller' }
        )

        if ($wingetSelected.Count -gt 0 -or $appInstallerSelected.Count -gt 0) {
            try {
                Ensure-WingetAvailable | Out-Null
            }
            catch {
                Show-Status 'Nu s-a putut pregati Microsoft App Installer.'
                [System.Windows.Forms.MessageBox]::Show(
                    $_.Exception.Message,
                    'Windows Toolkit - Eroare',
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Error
                ) | Out-Null
                return
            }
        }

        $failedApps = @()
        foreach ($item in $selected) {
            if ($item.Tag.Kind -eq 'AppInstaller') {
                Show-Status -Message 'Microsoft App Installer (winget) este disponibil.'
                $installed = $true
            }
            elseif ($item.Tag.Kind -eq 'JarFix') {
                $installed = Download-JarFix -Url $item.Tag.Url
            }
            elseif ($item.Tag.Kind -eq 'JavaDownload') {
                $installed = Download-TemurinJre `
                    -JavaVersion $item.Tag.JavaVersion `
                    -Name $item.Tag.Name
            }
            else {
                $installed = Install-WingetPackage `
                    -Id $item.Tag.Id `
                    -Name $item.Tag.Name `
                    -Architecture $item.Tag.Architecture
            }

            if (-not $installed) {
                $failedApps += $item.Tag.Name
            }
        }

        if ($failedApps.Count -gt 0) {
            Show-Status "Instalare terminata. Esuate: $($failedApps -join ', ')"
        }
        else {
            Show-Status 'Instalarea aplicatiilor s-a terminat.'
        }
    }
    catch {
        Show-Status 'Instalarea aplicatiilor s-a oprit din cauza unei erori neasteptate.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        $installButton.Enabled = $true
    }
})

# 2. Tweaks
$tabPerformance = New-Object System.Windows.Forms.TabPage
$tabPerformance.Text = 'Tweaks'
$tabPerformance.AutoScroll = $true
[void]$tabs.TabPages.Add($tabPerformance)

# ==================================================
# Tema Windows
# ==================================================

$themeGroup = New-Object System.Windows.Forms.GroupBox
$themeGroup.Text = 'Tema Windows si aplicatii'
$themeGroup.Location = New-Object System.Drawing.Point(20, 305)
$themeGroup.Size = New-Object System.Drawing.Size(545, 110)
$tabPerformance.Controls.Add($themeGroup)

function Set-WindowsTheme {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ThemeName,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1)]
        [int]$AppsUseLightTheme,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1)]
        [int]$SystemUsesLightTheme
    )

    try {
        $darkPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'

        New-Item `
            -Path $darkPath `
            -Force `
            -ErrorAction Stop | Out-Null

        $themeSettings = @{
            AppsUseLightTheme    = $AppsUseLightTheme
            SystemUsesLightTheme = $SystemUsesLightTheme
        }
        foreach ($setting in $themeSettings.Keys) {
            New-ItemProperty `
                -Path $darkPath `
                -Name $setting `
                -PropertyType DWord `
                -Value $themeSettings[$setting] `
                -Force `
                -ErrorAction Stop | Out-Null
        }

        $appliedSettings = Get-ItemProperty `
            -LiteralPath $darkPath `
            -Name 'AppsUseLightTheme', 'SystemUsesLightTheme' `
            -ErrorAction Stop
        if ($appliedSettings.AppsUseLightTheme -ne $AppsUseLightTheme -or
            $appliedSettings.SystemUsesLightTheme -ne $SystemUsesLightTheme) {
            throw 'Windows nu a confirmat valorile temei in registru.'
        }

        if ($null -eq ('WindowsToolkitThemeRefresh' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class WindowsToolkitThemeRefresh
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern IntPtr SendMessageTimeout(
        IntPtr hWnd,
        uint msg,
        UIntPtr wParam,
        string lParam,
        uint flags,
        uint timeout,
        out UIntPtr result);
}
'@ -ErrorAction Stop
        }

        $messageResult = [UIntPtr]::Zero
        $broadcastResult = [WindowsToolkitThemeRefresh]::SendMessageTimeout(
            [IntPtr]0xffff,
            0x001A,
            [UIntPtr]::Zero,
            'ImmersiveColorSet',
            0x0002,
            5000,
            [ref]$messageResult
        )
        if ($broadcastResult -eq [IntPtr]::Zero) {
            $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            throw "Windows nu a propagat schimbarea temei (cod $nativeError)."
        }

        Show-Status "Tema $ThemeName a fost aplicata. Redeschide aplicatiile care nu si-au actualizat aspectul."
    }
    catch {
        Show-Status "Aplicarea temei $ThemeName a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

$darkThemeButton = New-Object System.Windows.Forms.Button
$darkThemeButton.Text = 'Dark - tot'
$darkThemeButton.Location = New-Object System.Drawing.Point(10, 25)
$darkThemeButton.Size = New-Object System.Drawing.Size(250, 32)
$themeGroup.Controls.Add($darkThemeButton)
$darkThemeButton.Add_Click({
    Set-WindowsTheme -ThemeName 'Dark' -AppsUseLightTheme 0 -SystemUsesLightTheme 0
})

$lightThemeButton = New-Object System.Windows.Forms.Button
$lightThemeButton.Text = 'Light - tot'
$lightThemeButton.Location = New-Object System.Drawing.Point(275, 25)
$lightThemeButton.Size = New-Object System.Drawing.Size(250, 32)
$themeGroup.Controls.Add($lightThemeButton)
$lightThemeButton.Add_Click({
    Set-WindowsTheme -ThemeName 'Light' -AppsUseLightTheme 1 -SystemUsesLightTheme 1
})

$darkAppsThemeButton = New-Object System.Windows.Forms.Button
$darkAppsThemeButton.Text = 'Dark apps / Light Windows'
$darkAppsThemeButton.Location = New-Object System.Drawing.Point(10, 64)
$darkAppsThemeButton.Size = New-Object System.Drawing.Size(250, 32)
$themeGroup.Controls.Add($darkAppsThemeButton)
$darkAppsThemeButton.Add_Click({
    Set-WindowsTheme -ThemeName 'Dark apps / Light Windows' -AppsUseLightTheme 0 -SystemUsesLightTheme 1
})

$darkSystemThemeButton = New-Object System.Windows.Forms.Button
$darkSystemThemeButton.Text = 'Light apps / Dark Windows'
$darkSystemThemeButton.Location = New-Object System.Drawing.Point(275, 64)
$darkSystemThemeButton.Size = New-Object System.Drawing.Size(250, 32)
$themeGroup.Controls.Add($darkSystemThemeButton)
$darkSystemThemeButton.Add_Click({
    Set-WindowsTheme -ThemeName 'Light apps / Dark Windows' -AppsUseLightTheme 1 -SystemUsesLightTheme 0
})

# ==============================
# Meniu contextual Windows 11
# ==============================

$oldMenuSubKey = 'Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
$oldMenuInprocSubKey = "$oldMenuSubKey\InprocServer32"
$windowsBuild = 0
[void][int]::TryParse([string]$os.BuildNumber, [ref]$windowsBuild)

$oldMenuLabel = New-Object System.Windows.Forms.Label
$oldMenuLabel.Text = 'Windows 11 context menu:'
$oldMenuLabel.Location = New-Object System.Drawing.Point(25, 425)
$oldMenuLabel.AutoSize = $true
$tabPerformance.Controls.Add($oldMenuLabel)

$oldMenuInfoLabel = New-Object System.Windows.Forms.Label
$oldMenuInfoLabel.Text = if ($windowsBuild -ge 22000) {
    'Explorer se va reporni. Politicile Windows pot bloca modificarea.'
}
else {
    'Optiunile sunt doar pentru Windows 11; Windows 10 foloseste deja meniul clasic.'
}
$oldMenuInfoLabel.Location = New-Object System.Drawing.Point(25, 445)
$oldMenuInfoLabel.AutoSize = $true
$tabPerformance.Controls.Add($oldMenuInfoLabel)

function Restart-ExplorerForMenuChange {
    $currentSessionId = (Get-Process -Id $PID -ErrorAction Stop).SessionId
    $explorerProcesses = @(
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )
    foreach ($explorerProcess in $explorerProcesses) {
        Stop-Process -Id $explorerProcess.Id -Force -ErrorAction Stop
    }

    foreach ($explorerProcess in $explorerProcesses) {
        try {
            Wait-Process -Id $explorerProcess.Id -Timeout 10 -ErrorAction Stop
        }
        catch {
            if (Get-Process -Id $explorerProcess.Id -ErrorAction SilentlyContinue) {
                throw "Explorer (PID $($explorerProcess.Id)) nu s-a inchis."
            }
        }
    }

    if (-not (
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )) {
        Start-Process -FilePath "$env:WINDIR\explorer.exe" -ErrorAction Stop
    }

    $deadline = (Get-Date).AddSeconds(15)
    while (-not (
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )) {
        if ((Get-Date) -ge $deadline) {
            throw 'Explorer nu a repornit in intervalul asteptat.'
        }
        Start-Sleep -Milliseconds 250
    }
}

function Set-Windows11ContextMenu {
    param(
        [Parameter(Mandatory = $true)]
        [bool]$UseClassicMenu
    )

    if ($windowsBuild -lt 22000) {
        throw 'Aceasta setare este doar pentru Windows 11. Windows 10 foloseste deja meniul contextual clasic.'
    }

    $registryKey = $null
    try {
        $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $UseClassicMenu)
        $currentlyClassic = $false
        $hasDefaultValue = $false
        if ($null -ne $registryKey) {
            $hasDefaultValue = $registryKey.GetValueNames() -contains ''
            if ($hasDefaultValue) {
                $defaultValue = $registryKey.GetValue('', $null)
                $currentlyClassic = ($defaultValue -is [string] -and $defaultValue -eq '')
            }
            $registryKey.Close()
            $registryKey = $null
        }

        if ($currentlyClassic -eq $UseClassicMenu) {
            return $false
        }

        if ($UseClassicMenu) {
            if ($hasDefaultValue) {
                throw 'Cheia meniului contextual este folosita deja de alta configuratie. Nu am modificat-o.'
            }

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($oldMenuInprocSubKey)
            if ($null -eq $registryKey) {
                throw 'Nu s-a putut crea cheia de registru pentru meniul clasic.'
            }

            $registryKey.SetValue('', '', [Microsoft.Win32.RegistryValueKind]::String)
            $registryKey.Flush()
        }
        else {
            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $true)
            if ($null -eq $registryKey) {
                throw 'Nu s-a mai gasit cheia meniului contextual pentru restaurare.'
            }
            $registryKey.DeleteValue('', $false)
            $registryKey.Flush()
            $registryKey.Close()
            $registryKey = $null

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $false)
            $inprocIsEmpty = $null -ne $registryKey -and
                $registryKey.GetValueNames().Length -eq 0 -and
                $registryKey.GetSubKeyNames().Length -eq 0
            if ($null -ne $registryKey) {
                $registryKey.Close()
                $registryKey = $null
            }
            if ($inprocIsEmpty) {
                [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($oldMenuInprocSubKey, $false)
            }

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuSubKey, $false)
            $rootIsEmpty = $null -ne $registryKey -and
                $registryKey.GetValueNames().Length -eq 0 -and
                $registryKey.GetSubKeyNames().Length -eq 0
            if ($null -ne $registryKey) {
                $registryKey.Close()
                $registryKey = $null
            }
            if ($rootIsEmpty) {
                [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($oldMenuSubKey, $false)
            }
        }

        $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $false)
        $classicMenuIsSet = $false
        if ($null -ne $registryKey) {
            if ($registryKey.GetValueNames() -contains '') {
                $defaultValue = $registryKey.GetValue('', $null)
                $classicMenuIsSet = ($defaultValue -is [string] -and $defaultValue -eq '')
            }
            $registryKey.Close()
            $registryKey = $null
        }

        if ($classicMenuIsSet -ne $UseClassicMenu) {
            throw 'Verificarea setarii din registru nu a reusit.'
        }

        return $true
    }
    finally {
        if ($null -ne $registryKey) {
            $registryKey.Close()
        }
    }
}

$oldMenuButton = New-Object System.Windows.Forms.Button
$oldMenuButton.Text = 'Activeaza meniul clasic'
$oldMenuButton.Location = New-Object System.Drawing.Point(25, 465)
$oldMenuButton.Size = New-Object System.Drawing.Size(165, 38)
$oldMenuButton.Enabled = $windowsBuild -ge 22000
$tabPerformance.Controls.Add($oldMenuButton)

$oldMenuButton.Add_Click({
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        'Se va activa meniul contextual clasic si se va reporni Explorer. Ferestrele File Explorer deschise se pot inchide. Continui?',
        'Confirmare - Meniu clasic',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    $oldMenuButton.Enabled = $false
    $restoreMenuButton.Enabled = $false
    try {
        Show-Status 'Se activeaza meniul contextual clasic...'
        $changed = Set-Windows11ContextMenu -UseClassicMenu $true
        if ($changed) {
            Restart-ExplorerForMenuChange
            Show-Status 'Meniul contextual clasic este activ. Explorer a repornit.'
        }
        else {
            Show-Status 'Meniul contextual clasic este deja activ.'
        }
    }
    catch {
        Show-Status 'Activarea meniului contextual clasic a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la activarea meniului contextual clasic:`r`n$($_.Exception.Message)",
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        $oldMenuButton.Enabled = $true
        $restoreMenuButton.Enabled = $true
    }
})

$restoreMenuButton = New-Object System.Windows.Forms.Button
$restoreMenuButton.Text = 'Meniu nou Windows 11'
$restoreMenuButton.Location = New-Object System.Drawing.Point(190, 465)
$restoreMenuButton.Size = New-Object System.Drawing.Size(175, 38)
$restoreMenuButton.Enabled = $windowsBuild -ge 22000
$tabPerformance.Controls.Add($restoreMenuButton)

$restoreMenuButton.Add_Click({
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        'Se va elimina modificarea meniului clasic si se va reporni Explorer. Ferestrele File Explorer deschise se pot inchide. Continui?',
        'Confirmare - Meniu Windows 11',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    $oldMenuButton.Enabled = $false
    $restoreMenuButton.Enabled = $false
    try {
        Show-Status 'Se restaureaza meniul contextual Windows 11...'
        $changed = Set-Windows11ContextMenu -UseClassicMenu $false
        if ($changed) {
            Restart-ExplorerForMenuChange
            Show-Status 'Meniul contextual Windows 11 este activ. Explorer a repornit.'
        }
        else {
            Show-Status 'Meniul contextual Windows 11 este deja activ.'
        }
    }
    catch {
        Show-Status 'Restaurarea meniului contextual Windows 11 a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la restaurarea meniului contextual Windows 11:`r`n$($_.Exception.Message)",
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        $oldMenuButton.Enabled = $true
        $restoreMenuButton.Enabled = $true
    }
})




# Performance and system controls share the Tweaks tab.

$performanceLabel = New-Object System.Windows.Forms.Label
$performanceLabel.Text = 'Tweaks pentru performanta, alimentare si baterie:'
$performanceLabel.Location = New-Object System.Drawing.Point(25, 25)
$performanceLabel.AutoSize = $true
$tabPerformance.Controls.Add($performanceLabel)

$performanceInfoLabel = New-Object System.Windows.Forms.Label
$performanceInfoLabel.Text = 'Maximum Performance activeaza planul Ultimate (poate consuma mai multa baterie). Never modifica doar setarile la priza.'
$performanceInfoLabel.Location = New-Object System.Drawing.Point(25, 45)
$performanceInfoLabel.Size = New-Object System.Drawing.Size(530, 32)
$tabPerformance.Controls.Add($performanceInfoLabel)

# ==================================================
# Backup si utilitare pentru setarile de alimentare
# ==================================================

$powerBackupPath = 'HKCU:\Software\WindowsToolkit\PowerBackup'

function Test-HasBattery {
    $batteries = @(
        Get-CimInstance `
            -ClassName Win32_Battery `
            -ErrorAction Stop
    )
    return ($batteries.Count -gt 0)
}

function Get-ActiveSchemeGuid {
    $out = (powercfg /getactivescheme 2>$null) -join ' '
    if ($out -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        return $Matches[1]
    }
    return $null
}

function Refresh-PowerSettingsPage {
    $activeScheme = Get-ActiveSchemeGuid
    if (-not $activeScheme) {
        throw 'Nu s-a putut identifica planul de alimentare activ pentru actualizarea setarilor Windows.'
    }

    & powercfg /setactive $activeScheme | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Nu s-a putut reactiva planul de alimentare pentru actualizarea setarilor Windows (cod $LASTEXITCODE)."
    }

    Start-Process `
        -FilePath 'ms-settings:powersleep' `
        -ErrorAction Stop
}

function Get-PowerTimeouts {
    $map = @{
        Monitor   = @('SUB_VIDEO', 'VIDEOIDLE')
        Standby   = @('SUB_SLEEP', 'STANDBYIDLE')
        Disk      = @('SUB_DISK', 'DISKIDLE')
        Hibernate = @('SUB_SLEEP', 'HIBERNATEIDLE')
    }

$result = @{}

foreach ($key in $map.Keys) {
        $out = (& powercfg /q SCHEME_CURRENT $map[$key][0] $map[$key][1] 2>$null) -join ' '
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-au putut citi valorile de alimentare pentru $key (cod $LASTEXITCODE)."
        }

        if ($out -notmatch 'AC.*?(0x[0-9a-fA-F]+)') {
            throw "Valoarea AC pentru $key nu a putut fi citita din powercfg."
        }
        $ac = $Matches[1]

        if ($out -notmatch 'DC.*?(0x[0-9a-fA-F]+)') {
            throw "Valoarea DC pentru $key nu a putut fi citita din powercfg."
        }
        $dc = $Matches[1]

        $result[$key] = @($ac, $dc)
    }

return $result
}

function Save-PowerBackup {
    if (Test-Path -LiteralPath $powerBackupPath) {
        $existingBackup = Get-ItemProperty `
            -Path $powerBackupPath `
            -ErrorAction Stop

        $requiredValues = @(
            'ActiveScheme', 'MonitorAC', 'MonitorDC',
            'StandbyAC', 'StandbyDC', 'DiskAC', 'DiskDC',
            'HibernateAC', 'HibernateDC'
        )
        $isComplete = $null -ne $existingBackup
        foreach ($name in $requiredValues) {
            if ($null -eq $existingBackup -or
                $null -eq $existingBackup.PSObject.Properties[$name] -or
                $null -eq $existingBackup.PSObject.Properties[$name].Value) {
                $isComplete = $false
                break
            }
        }

        if ($isComplete) {
            return
        }

        Remove-Item `
            -LiteralPath $powerBackupPath `
            -Recurse `
            -Force `
            -ErrorAction Stop
    }

    New-Item `
        -Path $powerBackupPath `
        -Force `
        -ErrorAction Stop | Out-Null

    $scheme = Get-ActiveSchemeGuid
    if (-not $scheme) {
        throw 'Nu s-a putut salva planul de alimentare activ.'
    }
    Set-ItemProperty `
        -Path $powerBackupPath `
        -Name 'ActiveScheme' `
        -Value $scheme `
        -ErrorAction Stop

    $timeouts = Get-PowerTimeouts

    $backupValues = @{
        MonitorAC   = $timeouts.Monitor[0]
        MonitorDC   = $timeouts.Monitor[1]
        StandbyAC   = $timeouts.Standby[0]
        StandbyDC   = $timeouts.Standby[1]
        DiskAC      = $timeouts.Disk[0]
        DiskDC      = $timeouts.Disk[1]
        HibernateAC = $timeouts.Hibernate[0]
        HibernateDC = $timeouts.Hibernate[1]
    }

    foreach ($name in $backupValues.Keys) {
        Set-ItemProperty `
            -Path $powerBackupPath `
            -Name $name `
            -Value $backupValues[$name] `
            -ErrorAction Stop
    }
}

function Set-PowerTimeouts {
    param([hashtable]$Minutes)

    $settings = @(
        [PSCustomObject]@{ Name = 'monitor-timeout-ac'; Value = $Minutes.Monitor[0] }
        [PSCustomObject]@{ Name = 'monitor-timeout-dc'; Value = $Minutes.Monitor[1] }
        [PSCustomObject]@{ Name = 'standby-timeout-ac'; Value = $Minutes.Standby[0] }
        [PSCustomObject]@{ Name = 'standby-timeout-dc'; Value = $Minutes.Standby[1] }
        [PSCustomObject]@{ Name = 'disk-timeout-ac'; Value = $Minutes.Disk[0] }
        [PSCustomObject]@{ Name = 'disk-timeout-dc'; Value = $Minutes.Disk[1] }
        [PSCustomObject]@{ Name = 'hibernate-timeout-ac'; Value = $Minutes.Hibernate[0] }
        [PSCustomObject]@{ Name = 'hibernate-timeout-dc'; Value = $Minutes.Hibernate[1] }
    )

    foreach ($setting in $settings) {
        & powercfg /change $setting.Name $setting.Value | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "powercfg nu a putut modifica setarea $($setting.Name) (cod $LASTEXITCODE)."
        }
    }
}

function Set-PowerTimeoutsNeverOnAc {
    $settings = @(
        'monitor-timeout-ac'
        'standby-timeout-ac'
        'hibernate-timeout-ac'
    )

    foreach ($setting in $settings) {
        & powercfg /change $setting 0 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "powercfg nu a putut seta $setting la Never (cod $LASTEXITCODE)."
        }
    }
}

function Restore-PowerTimeoutValues {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Backup
    )

    $settings = @(
        [PSCustomObject]@{ Name = 'Monitor'; Subgroup = 'SUB_VIDEO'; Setting = 'VIDEOIDLE' }
        [PSCustomObject]@{ Name = 'Standby'; Subgroup = 'SUB_SLEEP'; Setting = 'STANDBYIDLE' }
        [PSCustomObject]@{ Name = 'Disk'; Subgroup = 'SUB_DISK'; Setting = 'DISKIDLE' }
        [PSCustomObject]@{ Name = 'Hibernate'; Subgroup = 'SUB_SLEEP'; Setting = 'HIBERNATEIDLE' }
    )

    foreach ($setting in $settings) {
        foreach ($powerType in @('AC', 'DC')) {
            $propertyName = '{0}{1}' -f $setting.Name, $powerType
            $rawValue = [string]$Backup.$propertyName
            if ($rawValue -notmatch '^0x[0-9a-fA-F]{1,8}$') {
                throw "Valoarea salvata pentru $propertyName nu este valida."
            }

            $seconds = [Convert]::ToUInt64($rawValue.Substring(2), 16)
            $command = if ($powerType -eq 'AC') { '/setacvalueindex' } else { '/setdcvalueindex' }
            & powercfg $command $Backup.ActiveScheme $setting.Subgroup $setting.Setting $seconds | Out-Null
            if ($LASTEXITCODE -ne 0) {
                throw "Nu s-a putut restaura valoarea $propertyName (cod $LASTEXITCODE)."
            }
        }
    }

    & powercfg /setactive $Backup.ActiveScheme | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Nu s-au putut aplica setarile de alimentare restaurate (cod $LASTEXITCODE)."
    }
}

function Get-Or-Create-UltimateScheme {
    if (Test-Path $powerBackupPath) {
        $existing = (Get-ItemProperty -Path $powerBackupPath -ErrorAction Stop).UltimateGuid
        if ($existing) { return $existing }
    }

$ultimateSource = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    $dupOut = (powercfg /duplicatescheme $ultimateSource 2>$null) -join ' '
if ($LASTEXITCODE -ne 0) {
    throw "Nu s-a putut crea planul Ultimate Performance (cod $LASTEXITCODE)."
}

if ($dupOut -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        $guid = $Matches[1]

if (Test-Path $powerBackupPath) {
            Set-ItemProperty -Path $powerBackupPath -Name 'UltimateGuid' -Value $guid
        }

return $guid
    }

return $null
}

function Restore-PowerBackup {
    if (-not (Test-Path -LiteralPath $powerBackupPath)) { return $false }

    $props = Get-ItemProperty `
        -Path $powerBackupPath `
        -ErrorAction Stop

    if (-not $props.ActiveScheme) {
        throw 'Backup-ul nu contine planul de alimentare initial.'
    }

Restore-PowerTimeoutValues -Backup $props

    if ($props.UltimateGuid -and $props.UltimateGuid -ne $props.ActiveScheme) {
        & powercfg /delete $props.UltimateGuid | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Setarile au fost restaurate, dar planul Ultimate creat de toolkit nu a putut fi sters (cod $LASTEXITCODE)."
        }
    }

    Remove-Item `
        -LiteralPath $powerBackupPath `
        -Recurse `
        -Force `
        -ErrorAction Stop

    return $true
}

# ==================================================
# Maximum Performance
# ==================================================

$maxButton = New-Object System.Windows.Forms.Button
$maxButton.Text = 'Maximum Performance'
$maxButton.Location = New-Object System.Drawing.Point(25, 85)
$maxButton.Size = New-Object System.Drawing.Size(190, 40)
$tabPerformance.Controls.Add($maxButton)

$maxButton.Add_Click({
    try {
        Show-Status 'Se aplica performanta maxima...'

Save-PowerBackup

$ultimate = Get-Or-Create-UltimateScheme

if ($ultimate) {
            & powercfg /setactive $ultimate | Out-Null
    $activePerformancePlan = 'Ultimate Performance'
}
else {
    & powercfg /setactive SCHEME_MIN | Out-Null
    $activePerformancePlan = 'High Performance'
}

        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul de performanta (cod $LASTEXITCODE)."
        }

if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(0, 5)
                Standby   = @(0, 15)
                Disk      = @(0, 10)
                Hibernate = @(0, 180)
            }

Show-Status "$activePerformancePlan este activ. La priza nu se opreste ecranul sau PC-ul; pe baterie, oprirea automata ramane activa."
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(0, 0)
                Standby   = @(0, 0)
                Disk      = @(0, 0)
                Hibernate = @(0, 0)
            }

Show-Status "$activePerformancePlan este activ. Oprirea automata a ecranului si a PC-ului este dezactivata."
        }

        Refresh-PowerSettingsPage
    }
    catch {
        Show-Status 'Activarea performantei maxime a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

# ==================================================
# Recommended Settings (Balanced)
# ==================================================

$balancedButton = New-Object System.Windows.Forms.Button
$balancedButton.Text = 'Recommended Settings'
$balancedButton.Location = New-Object System.Drawing.Point(230, 85)
$balancedButton.Size = New-Object System.Drawing.Size(190, 40)
$tabPerformance.Controls.Add($balancedButton)

$balancedButton.Add_Click({
    try {
        Show-Status 'Se aplica setarile recomandate...'

Save-PowerBackup

        & powercfg /setactive SCHEME_BALANCED | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul Balanced (cod $LASTEXITCODE)."
        }

if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(10, 5)
                Standby   = @(30, 15)
                Disk      = @(20, 10)
                Hibernate = @(360, 180)
            }
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(10, 10)
                Standby   = @(30, 30)
                Disk      = @(20, 20)
                Hibernate = @(360, 360)
            }
        }

        Refresh-PowerSettingsPage
        Show-Status 'Planul Balanced si setarile recomandate au fost activate. Pagina Power & battery a fost actualizata.'
    }
    catch {
        Show-Status 'Activarea planului Balanced a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

# ==================================================
# Never turn off while plugged in
# ==================================================

$pluggedNeverButton = New-Object System.Windows.Forms.Button
$pluggedNeverButton.Text = 'Never (plugged in only)'
$pluggedNeverButton.Location = New-Object System.Drawing.Point(25, 140)
$pluggedNeverButton.Size = New-Object System.Drawing.Size(190, 40)
$tabPerformance.Controls.Add($pluggedNeverButton)

$pluggedNeverInfo = New-Object System.Windows.Forms.Label
$pluggedNeverInfo.Text = 'La priza: ecranul, sleep-ul si hibernarea nu se activeaza automat. Pe baterie nu se schimba nimic.'
$pluggedNeverInfo.Location = New-Object System.Drawing.Point(230, 145)
$pluggedNeverInfo.Size = New-Object System.Drawing.Size(330, 40)
$tabPerformance.Controls.Add($pluggedNeverInfo)

$pluggedNeverButton.Add_Click({
    try {
        Show-Status 'Se dezactiveaza oprirea automata doar la priza...'
        Save-PowerBackup
        Set-PowerTimeoutsNeverOnAc
        Refresh-PowerSettingsPage
        Show-Status 'La priza: ecranul, sleep-ul si hibernarea sunt pe Never. Bateria nu a fost modificata; pagina Power & battery a fost actualizata.'
    }
    catch {
        Show-Status 'Setarea Never pentru alimentarea la priza a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})

# ==================================================
# Restore Initial Settings
# ==================================================

$restorePowerButton = New-Object System.Windows.Forms.Button
$restorePowerButton.Text = 'Restore Initial Settings'
$restorePowerButton.Location = New-Object System.Drawing.Point(25, 195)
$restorePowerButton.Size = New-Object System.Drawing.Size(190, 40)
$tabPerformance.Controls.Add($restorePowerButton)

$restorePowerButton.Add_Click({
    try {
        Show-Status 'Se restaureaza setarile initiale...'

$restored = Restore-PowerBackup

if ($restored) {
            Refresh-PowerSettingsPage
            Show-Status 'Setarile initiale au fost restaurate. Pagina Power & battery a fost actualizata.'
        }
        else {
            [System.Windows.Forms.MessageBox]::Show(
                'Nu exista setari salvate. Nu ai folosit inca Maximum Performance sau Recommended Settings.',
                'Windows Toolkit'
            )

Show-Status 'Nu exista setari salvate de restaurat.'
        }
    }
    catch {
        Show-Status 'Restaurarea setarilor initiale a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

$powerSaverButton = New-Object System.Windows.Forms.Button
$powerSaverButton.Text = 'Power Saver'
$powerSaverButton.Location = New-Object System.Drawing.Point(25, 250)
$powerSaverButton.Size = New-Object System.Drawing.Size(190, 40)
$tabPerformance.Controls.Add($powerSaverButton)

$powerSaverInfo = New-Object System.Windows.Forms.Label
$powerSaverInfo.Text = 'Foloseste Balanced si opriri mai rapide ale ecranului/sleep-ului; economiseste bateria.'
$powerSaverInfo.Location = New-Object System.Drawing.Point(230, 250)
$powerSaverInfo.Size = New-Object System.Drawing.Size(330, 48)
$tabPerformance.Controls.Add($powerSaverInfo)

$powerSaverButton.Add_Click({
    try {
        Show-Status 'Se aplica profilul Power Saver...'
        Save-PowerBackup
        & powercfg /setactive SCHEME_BALANCED | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul Balanced pentru Power Saver (cod $LASTEXITCODE)."
        }

        if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(10, 5)
                Standby   = @(30, 15)
                Disk      = @(20, 10)
                Hibernate = @(180, 60)
            }
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(10, 10)
                Standby   = @(30, 30)
                Disk      = @(20, 20)
                Hibernate = @(180, 180)
            }
        }

        Refresh-PowerSettingsPage
        Show-Status 'Profilul Power Saver este activ. Poti restaura setarile initiale din aceasta pagina.'
    }
    catch {
        Show-Status 'Aplicarea profilului Power Saver a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})

# ==================================================
# 4. Windows / Office
# ==================================================

$tabService = New-Object System.Windows.Forms.TabPage
$tabService.Text = 'Service'
$tabService.AutoScroll = $true
[void]$tabs.TabPages.Add($tabService)

$serviceInfoLabel = New-Object System.Windows.Forms.Label
$serviceInfoLabel.Text = 'Verificare, reparare si mentenanta Windows. Deruleaza pentru actiunile suplimentare; comenzile se deschid intr-o fereastra separata.'
$serviceInfoLabel.Location = New-Object System.Drawing.Point(20, 20)
$serviceInfoLabel.Size = New-Object System.Drawing.Size(535, 38)
$tabService.Controls.Add($serviceInfoLabel)

function Start-ServiceCheck {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [string]$CommandScript,

        [Parameter(Mandatory = $true)]
        [string]$Confirmation,

        [bool]$RequiresAdministrator = $false
    )

    $confirmationResult = [System.Windows.Forms.MessageBox]::Show(
        $Confirmation,
        "Windows Toolkit - $Title",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmationResult -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    try {
        $isAdministrator = [Security.Principal.WindowsPrincipal]::new(
            [Security.Principal.WindowsIdentity]::GetCurrent()
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

        $consoleScript = @"
`$ErrorActionPreference = 'Stop'
`$Host.UI.RawUI.WindowTitle = 'Windows Toolkit - $Title'
Write-Host 'Windows Toolkit - $Title' -ForegroundColor Cyan
Write-Host 'La final, apasa Enter pentru a inchide aceasta fereastra.'
Write-Host ''
try {
$CommandScript
}
catch {
    Write-Host ("`r`nOperatiunea a esuat: " + `$_.Exception.Message) -ForegroundColor Red
}
Write-Host ''
Read-Host 'Gata'
"@
        $encodedCommand = [Convert]::ToBase64String(
            [Text.Encoding]::Unicode.GetBytes($consoleScript)
        )
        $arguments = @(
            '-NoProfile'
            '-ExecutionPolicy'
            'Bypass'
            '-EncodedCommand'
            $encodedCommand
        )

        $startParameters = @{
            FilePath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
            ArgumentList = $arguments
            ErrorAction = 'Stop'
        }
        if ($RequiresAdministrator -and -not $isAdministrator) {
            $startParameters.Verb = 'RunAs'
        }

        Start-Process @startParameters | Out-Null
        Show-Status "$Title a fost pornit intr-o fereastra separata."
    }
    catch {
        Show-Status "Nu s-a putut porni $Title."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

$dismButton = New-Object System.Windows.Forms.Button
$dismButton.Text = 'Reparare Windows (DISM)'
$dismButton.Location = New-Object System.Drawing.Point(20, 75)
$dismButton.Size = New-Object System.Drawing.Size(245, 42)
$tabService.Controls.Add($dismButton)
$dismButton.Add_Click({
    Start-ServiceCheck `
        -Title 'DISM RestoreHealth' `
        -CommandScript '& dism.exe /Online /Cleanup-Image /RestoreHealth; if ($LASTEXITCODE -ne 0) { throw "DISM s-a incheiat cu codul $LASTEXITCODE." }' `
        -Confirmation 'DISM va verifica si repara imaginea Windows folosind Windows Update. Poate dura mult. Continui?' `
        -RequiresAdministrator $true
})

$sfcButton = New-Object System.Windows.Forms.Button
$sfcButton.Text = 'Verificare fisiere (SFC)'
$sfcButton.Location = New-Object System.Drawing.Point(290, 75)
$sfcButton.Size = New-Object System.Drawing.Size(245, 42)
$tabService.Controls.Add($sfcButton)
$sfcButton.Add_Click({
    Start-ServiceCheck `
        -Title 'SFC Scannow' `
        -CommandScript '& sfc.exe /scannow; if ($LASTEXITCODE -ne 0) { throw "SFC s-a incheiat cu codul $LASTEXITCODE." }' `
        -Confirmation 'SFC va verifica si incerca sa repare fisierele de sistem Windows. Operatiunea poate dura. Continui?' `
        -RequiresAdministrator $true
})

$diskCheckButton = New-Object System.Windows.Forms.Button
$diskCheckButton.Text = 'Verificare disc (CHKDSK)'
$diskCheckButton.Location = New-Object System.Drawing.Point(20, 135)
$diskCheckButton.Size = New-Object System.Drawing.Size(245, 42)
$tabService.Controls.Add($diskCheckButton)
$diskCheckButton.Add_Click({
    $systemDriveForCheck = $env:SystemDrive
    $diskCommand = '& chkdsk.exe "{0}" /scan; if ($LASTEXITCODE -ne 0) {{ throw "CHKDSK s-a incheiat cu codul $LASTEXITCODE." }}' -f $systemDriveForCheck
    Start-ServiceCheck `
        -Title 'CHKDSK Scan' `
        -CommandScript $diskCommand `
        -Confirmation "CHKDSK va scana discul $systemDriveForCheck online fara reparare automata sau programare la repornire. Continui?" `
        -RequiresAdministrator $true
})

$windowsUpdateButton = New-Object System.Windows.Forms.Button
$windowsUpdateButton.Text = 'Verificare Windows Update'
$windowsUpdateButton.Location = New-Object System.Drawing.Point(290, 135)
$windowsUpdateButton.Size = New-Object System.Drawing.Size(245, 42)
$tabService.Controls.Add($windowsUpdateButton)
$windowsUpdateButton.Add_Click({
    $updateSearchScript = @'
$session = New-Object -ComObject Microsoft.Update.Session
$searcher = $session.CreateUpdateSearcher()
Write-Host 'Se cauta actualizari disponibile. Aceasta operatiune poate dura...' -ForegroundColor Yellow
$result = $searcher.Search("IsInstalled=0 and Type='Software'")
Write-Host ("Actualizari disponibile: {0}" -f $result.Updates.Count) -ForegroundColor Green
for ($index = 0; $index -lt $result.Updates.Count; $index++) {
    Write-Host ("- {0}" -f $result.Updates.Item($index).Title)
}
'@
    Start-ServiceCheck `
        -Title 'Windows Update' `
        -CommandScript $updateSearchScript `
        -Confirmation 'Se va cauta actualizari Windows disponibile, fara a le instala. Continui?' `
        -RequiresAdministrator $false
})

$wingetListButton = New-Object System.Windows.Forms.Button
$wingetListButton.Text = 'Aplicatii instalate (winget)'
$wingetListButton.Location = New-Object System.Drawing.Point(20, 195)
$wingetListButton.Size = New-Object System.Drawing.Size(245, 42)
$tabService.Controls.Add($wingetListButton)
$wingetListButton.Add_Click({
    $wingetCommand = Get-Command -Name 'winget.exe' -ErrorAction SilentlyContinue
    if ($null -eq $wingetCommand) {
        [System.Windows.Forms.MessageBox]::Show(
            'winget nu este disponibil. Foloseste mai intai Install Apps pentru a configura Microsoft App Installer.',
            'Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        return
    }

    $wingetListScript = '& winget.exe list --accept-source-agreements; if ($LASTEXITCODE -ne 0) { throw "winget list s-a incheiat cu codul $LASTEXITCODE." }'
    Start-ServiceCheck `
        -Title 'Aplicatii instalate' `
        -CommandScript $wingetListScript `
        -Confirmation 'Se va afisa lista aplicatiilor instalate recunoscute de winget. Continui?' `
        -RequiresAdministrator $false
})

$serviceNoteLabel = New-Object System.Windows.Forms.Label
$serviceNoteLabel.Text = 'Recomandare: ruleaza DISM inainte de SFC daca Windows are probleme. Unele comenzi cer confirmarea UAC.'
$serviceNoteLabel.Location = New-Object System.Drawing.Point(20, 255)
$serviceNoteLabel.Size = New-Object System.Drawing.Size(535, 42)
$tabService.Controls.Add($serviceNoteLabel)

function Start-ServiceUtility {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [string]$Confirmation,

        [string[]]$ArgumentList = @()
    )

    $confirmationResult = [System.Windows.Forms.MessageBox]::Show(
        $Confirmation,
        "Windows Toolkit - $Title",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmationResult -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    try {
        $startParameters = @{
            FilePath = $FilePath
            ErrorAction = 'Stop'
        }
        if ($ArgumentList.Count -gt 0) {
            $startParameters.ArgumentList = $ArgumentList
        }
        Start-Process @startParameters | Out-Null
        Show-Status "$Title a fost pornit."
    }
    catch {
        Show-Status "Nu s-a putut porni $Title."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

$networkResetScript = @'
& "$env:SystemRoot\System32\ipconfig.exe" /flushdns
if ($LASTEXITCODE -ne 0) { throw "ipconfig /flushdns s-a incheiat cu codul $LASTEXITCODE." }
& "$env:SystemRoot\System32\netsh.exe" winsock reset
if ($LASTEXITCODE -ne 0) { throw "netsh winsock reset s-a incheiat cu codul $LASTEXITCODE." }
& "$env:SystemRoot\System32\netsh.exe" int ip reset
if ($LASTEXITCODE -ne 0) { throw "netsh int ip reset s-a incheiat cu codul $LASTEXITCODE." }
Write-Host 'Resetarea s-a incheiat. Reporneste Windows pentru aplicarea tuturor modificarilor.' -ForegroundColor Yellow
'@

$wifiProfilesScript = @'
$output = & "$env:SystemRoot\System32\netsh.exe" wlan show profiles
if ($LASTEXITCODE -ne 0) { throw "netsh wlan show profiles s-a incheiat cu codul $LASTEXITCODE." }
$profiles = @($output | ForEach-Object {
    if ($_ -match '^\s*[^:]*?(?:profile|profil)[^:]*:\s*(.+?)\s*$') {
        $Matches[1]
    }
})
if ($profiles.Count -eq 0) {
    Write-Host 'Nu au fost gasite profiluri Wi-Fi salvate sau Windows nu a raportat niciun profil.'
}
else {
    Write-Host 'Profiluri Wi-Fi salvate (fara parole):' -ForegroundColor Cyan
    $profiles | ForEach-Object { Write-Host "- $_" }
}
'@

$batteryReportScript = @'
$reportPath = Join-Path $env:TEMP 'battery-report.html'
& "$env:SystemRoot\System32\powercfg.exe" /batteryreport /output $reportPath
if ($LASTEXITCODE -ne 0) { throw "powercfg /batteryreport s-a incheiat cu codul $LASTEXITCODE." }
if (-not (Test-Path -LiteralPath $reportPath -PathType Leaf)) { throw "Raportul nu a fost creat: $reportPath" }
Start-Process -FilePath $reportPath -ErrorAction Stop
Write-Host "Raport baterie: $reportPath" -ForegroundColor Green
'@

$energyReportScript = @'
$reportPath = Join-Path $env:TEMP 'energy-report.html'
& "$env:SystemRoot\System32\powercfg.exe" /energy /duration 60 /output $reportPath
if ($LASTEXITCODE -ne 0) { throw "powercfg /energy s-a incheiat cu codul $LASTEXITCODE." }
if (-not (Test-Path -LiteralPath $reportPath -PathType Leaf)) { throw "Raportul nu a fost creat: $reportPath" }
Start-Process -FilePath $reportPath -ErrorAction Stop
Write-Host "Raport energie: $reportPath" -ForegroundColor Green
'@

$tempCleanupScript = @'
$paths = @($env:TEMP, (Join-Path $env:SystemRoot 'Temp')) | Where-Object { $_ } | Select-Object -Unique
$removed = 0
$failures = New-Object System.Collections.Generic.List[string]
foreach ($path in $paths) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { continue }
    try {
        $items = @(Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop)
    }
    catch {
        $failures.Add("$path : $($_.Exception.Message)")
        continue
    }
    foreach ($item in $items) {
        try {
            Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
            $removed++
        }
        catch {
            $failures.Add("$($item.FullName) : $($_.Exception.Message)")
        }
    }
}
Write-Host "Elemente temporare sterse: $removed"
if ($failures.Count -gt 0) {
    Write-Host 'Unele fisiere nu au putut fi sterse (posibil folosite de Windows sau de aplicatii):' -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host "- $_" -ForegroundColor Yellow }
}
'@

$windowsUpdateResetScript = @'
$serviceNames = @('wuauserv', 'bits')
$runningServices = @()
$softwareDistribution = Join-Path $env:SystemRoot 'SoftwareDistribution'
$backupName = 'SoftwareDistribution.toolkit-{0}' -f (Get-Date -Format 'yyyyMMdd-HHmmss')
$backupPath = Join-Path $env:SystemRoot $backupName
try {
    foreach ($name in $serviceNames) {
        $service = Get-Service -Name $name -ErrorAction Stop
        if ($service.Status -eq 'Running') {
            $runningServices += $name
            Stop-Service -Name $name -Force -ErrorAction Stop
        }
    }
    if (Test-Path -LiteralPath $softwareDistribution -PathType Container) {
        Rename-Item -LiteralPath $softwareDistribution -NewName $backupName -ErrorAction Stop
        Write-Host "Cache-ul Windows Update a fost mutat in: $backupPath" -ForegroundColor Green
    }
    else {
        Write-Host 'Folderul SoftwareDistribution nu exista; nu a fost nevoie de redenumire.'
    }
}
finally {
    $startFailures = New-Object System.Collections.Generic.List[string]
    foreach ($name in $runningServices) {
        try {
            Start-Service -Name $name -ErrorAction Stop
        }
        catch {
            $startFailures.Add("$name : $($_.Exception.Message)")
        }
    }
    if ($startFailures.Count -gt 0) {
        throw "Nu au putut fi repornite toate serviciile: $($startFailures -join '; ')"
    }
}
'@

$componentCleanupScript = @'
& "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /StartComponentCleanup
if ($LASTEXITCODE -ne 0) { throw "DISM StartComponentCleanup s-a incheiat cu codul $LASTEXITCODE." }
'@

$restorePointScript = @'
Checkpoint-Computer -Description 'Toolkit Backup' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
Write-Host 'Punctul de restaurare a fost creat.' -ForegroundColor Green
'@

$serviceActionGroups = @(
    [PSCustomObject]@{
        Title = 'Retea si Internet'
        Actions = @(
            [PSCustomObject]@{ Name = 'Resetare retea & DNS'; Title = 'Resetare retea & DNS'; CommandScript = $networkResetScript; Confirmation = 'Se vor reseta cache-ul DNS, Winsock si configuratia TCP/IP. Conexiunile VPN si unele configurari de retea pot necesita refacere; este recomandata repornirea Windows. Continui?'; RequiresAdministrator = $true }
            [PSCustomObject]@{ Name = 'Profiluri Wi-Fi (fara parole)'; Title = 'Profiluri Wi-Fi salvate'; CommandScript = $wifiProfilesScript; Confirmation = 'Se va afisa lista profilurilor Wi-Fi salvate pe acest PC, fara parole. Continui?'; RequiresAdministrator = $false }
        )
    }
    [PSCustomObject]@{
        Title = 'Baterie si energie'
        Actions = @(
            [PSCustomObject]@{ Name = 'Raport baterie'; Title = 'Raport baterie'; CommandScript = $batteryReportScript; Confirmation = 'Se va genera raportul bateriei in folderul temporar si se va deschide in browser. Continui?'; RequiresAdministrator = $false }
            [PSCustomObject]@{ Name = 'Raport energie (60 sec.)'; Title = 'Raport energie'; CommandScript = $energyReportScript; Confirmation = 'Windows va monitoriza sistemul timp de 60 de secunde si va genera un raport HTML. Salveaza-ti lucrul inainte. Continui?'; RequiresAdministrator = $true }
        )
    }
    [PSCustomObject]@{
        Title = 'Curatare si reparare sistem'
        Actions = @(
            [PSCustomObject]@{ Name = 'Curatare fisiere temporare'; Title = 'Curatare fisiere temporare'; CommandScript = $tempCleanupScript; Confirmation = 'Se vor sterge continuturile folderelor temporare ale utilizatorului si Windows. Fisierele folosite vor fi pastrate si raportate. Continui?'; RequiresAdministrator = $true }
            [PSCustomObject]@{ Name = 'Resetare Windows Update'; Title = 'Resetare Windows Update'; CommandScript = $windowsUpdateResetScript; Confirmation = 'Serviciile Windows Update si BITS aflate in executie vor fi oprite temporar, iar cache-ul SoftwareDistribution va fi redenumit. Windows il va recrea; backup-ul ramane pe disc. Continui?'; RequiresAdministrator = $true }
            [PSCustomObject]@{ Name = 'Curatare componente DISM'; Title = 'Curatare componente DISM'; CommandScript = $componentCleanupScript; Confirmation = 'DISM va elimina versiunile inlocuite ale componentelor Windows. Dupa curatare, unele actualizari vechi nu vor mai putea fi dezinstalate. Continui?'; RequiresAdministrator = $true }
        )
    }
    [PSCustomObject]@{
        Title = 'Mentenanta rapida'
        Actions = @(
            [PSCustomObject]@{ Name = 'Creare punct restaurare'; Title = 'Punct de restaurare'; CommandScript = $restorePointScript; Confirmation = 'Se va incerca crearea punctului de restaurare „Toolkit Backup”. Este necesar ca System Protection sa fie activata; Windows poate limita crearea la un punct la 24 de ore. Continui?'; RequiresAdministrator = $true }
            [PSCustomObject]@{ Name = 'Testare memorie la restart'; Title = 'Windows Memory Diagnostic'; LaunchPath = 'mdsched.exe'; Confirmation = 'Windows Memory Diagnostic va oferi optiuni pentru testarea memoriei la urmatoarea repornire. Salveaza-ti lucrul inainte. Continui?' }
            [PSCustomObject]@{ Name = 'Device Manager'; Title = 'Device Manager'; LaunchPath = 'devmgmt.msc'; Confirmation = 'Se va deschide Device Manager. Continui?' }
            [PSCustomObject]@{ Name = 'Disk Management'; Title = 'Disk Management'; LaunchPath = 'diskmgmt.msc'; Confirmation = 'Se va deschide Disk Management. Nu modifica partitii sau volume daca nu esti sigur de efecte. Continui?' }
            [PSCustomObject]@{ Name = 'Event Viewer'; Title = 'Event Viewer'; LaunchPath = 'eventvwr.msc'; Confirmation = 'Se va deschide Event Viewer. Continui?' }
            [PSCustomObject]@{ Name = 'Curatare Disk (C:)'; Title = 'Curatare Disk'; LaunchPath = 'cleanmgr.exe'; LaunchArguments = @('/d', 'C:'); Confirmation = 'Se va deschide Disk Cleanup pentru unitatea C:. Verifica optiunile inainte de stergere. Continui?' }
        )
    }
)

$serviceGroupY = 305
foreach ($groupDefinition in $serviceActionGroups) {
    $groupBox = New-Object System.Windows.Forms.GroupBox
    $groupBox.Text = $groupDefinition.Title
    $groupBox.Location = New-Object System.Drawing.Point(20, $serviceGroupY)
    $groupHeight = 42 + ([int][Math]::Ceiling($groupDefinition.Actions.Count / 2) * 40)
    $groupBox.Size = New-Object System.Drawing.Size(535, $groupHeight)
    $tabService.Controls.Add($groupBox)

    for ($actionIndex = 0; $actionIndex -lt $groupDefinition.Actions.Count; $actionIndex++) {
        $action = $groupDefinition.Actions[$actionIndex]
        $buttonAction = $action
        $button = New-Object System.Windows.Forms.Button
        $button.Text = $buttonAction.Name
        $buttonX = 12 + (($actionIndex % 2) * 260)
        $buttonY = 22 + ([int][Math]::Floor($actionIndex / 2) * 38)
        $button.Location = New-Object System.Drawing.Point($buttonX, $buttonY)
        $button.Size = New-Object System.Drawing.Size(250, 32)
        $groupBox.Controls.Add($button)
        $appToolTip.SetToolTip($button, $buttonAction.Confirmation)
        $button.Add_Click({
            $selectedAction = $buttonAction
            if ($selectedAction.CommandScript) {
                Start-ServiceCheck `
                    -Title $selectedAction.Title `
                    -CommandScript $selectedAction.CommandScript `
                    -Confirmation $selectedAction.Confirmation `
                    -RequiresAdministrator $selectedAction.RequiresAdministrator
            }
            else {
                $launchArguments = @()
                if ($selectedAction.LaunchArguments) {
                    $launchArguments = $selectedAction.LaunchArguments
                }
                Start-ServiceUtility `
                    -Title $selectedAction.Title `
                    -FilePath $selectedAction.LaunchPath `
                    -Confirmation $selectedAction.Confirmation `
                    -ArgumentList $launchArguments
            }
        }.GetNewClosure())
    }
    $serviceGroupY += $groupBox.Height + 8
}

$tabAppService = New-Object System.Windows.Forms.TabPage
$tabAppService.Text = 'App Service'
[void]$tabs.TabPages.Add($tabAppService)

$appServiceInfo = New-Object System.Windows.Forms.Label
$appServiceInfo.Text = 'Unelte diagnostic si mentenanta PC. Toate actiunile vizeaza doar aplicatiile bifate; unele descarcari manuale necesita pasi manuali.'
$appServiceInfo.Location = New-Object System.Drawing.Point(20, 18)
$appServiceInfo.Size = New-Object System.Drawing.Size(535, 36)
$tabAppService.Controls.Add($appServiceInfo)

$appServiceNote = New-Object System.Windows.Forms.Label
$appServiceNote.Text = 'Treci cu mouse-ul peste o aplicatie pentru a vedea ce face.'
$appServiceNote.Location = New-Object System.Drawing.Point(20, 350)
$appServiceNote.Size = New-Object System.Drawing.Size(535, 45)
$tabAppService.Controls.Add($appServiceNote)

$serviceAppList = @(
    [PSCustomObject]@{ Name = 'Hard Disk Sentinel Standard'; Id = 'JanosMathe.HardDiskSentinel.Standard'; Architecture = ''; CleanupPaths = @('Hard Disk Sentinel', 'HDSentinel'); Description = 'Monitorizeaza sanatatea si performanta HDD-urilor si SSD-urilor folosind date SMART si teste de diagnostic. Versiunea Standard este shareware.' },
    [PSCustomObject]@{ Name = 'CrystalDiskInfo'; Id = 'CrystalDewWorld.CrystalDiskInfo'; Architecture = ''; CleanupPaths = @('CrystalDiskInfo', 'Crystal Dew World\CrystalDiskInfo'); Description = 'Afiseaza starea de sanatate, temperatura si informatiile SMART ale HDD-urilor si SSD-urilor.' },
    [PSCustomObject]@{ Name = 'HWiNFO'; Id = 'REALiX.HWiNFO'; Architecture = ''; CleanupPaths = @('HWiNFO64', 'HWiNFO'); Description = 'Afiseaza informatii detaliate despre componente si senzori, inclusiv temperaturi, tensiuni si turatii.' },
    [PSCustomObject]@{ Name = 'CPU-Z'; Id = 'CPUID.CPU-Z'; Architecture = ''; CleanupPaths = @('CPU-Z', 'CPUID\CPU-Z'); Description = 'Identifica procesorul, placa de baza si memoria RAM; poate afisa frecvente si temporizari.' },
    [PSCustomObject]@{ Name = 'GPU-Z'; Id = ''; Architecture = ''; CleanupPaths = @('GPU-Z', 'TechPowerUp\GPU-Z'); Kind = 'DownloadPage'; Url = 'https://www.techpowerup.com/download/techpowerup-gpu-z/'; Description = 'Pagina oficiala de descarcare GPU-Z. Linkul automat din winget nu mai functioneaza; descarca versiunea curenta de pe pagina oficiala.' },
    [PSCustomObject]@{ Name = 'CrystalDiskMark'; Id = 'CrystalDewWorld.CrystalDiskMark'; Architecture = ''; CleanupPaths = @('CrystalDiskMark', 'Crystal Dew World\CrystalDiskMark'); Description = 'Masuratori de viteza pentru HDD-uri si SSD-uri. Testele pot solicita discul; evita-le pe dispozitive cu probleme sau date nesalvate.' },
    [PSCustomObject]@{ Name = 'Rufus'; Id = 'Rufus.Rufus'; Architecture = ''; CleanupPaths = @('Rufus'); Description = 'Creeaza stick-uri USB bootabile pentru instalarea sau recuperarea sistemelor. Scrierea imaginii sterge continutul stick-ului selectat.' },
    [PSCustomObject]@{ Name = 'Everything'; Id = 'voidtools.Everything'; Architecture = ''; CleanupPaths = @('Everything', 'voidtools\Everything'); Description = 'Cauta rapid fisiere si foldere dupa nume pe volumele NTFS indexate.' },
    [PSCustomObject]@{ Name = 'TreeSize Free'; Id = 'JAMSoftware.TreeSize.Free'; Architecture = ''; CleanupPaths = @('TreeSize Free', 'JAM Software\TreeSize Free'); Description = 'Analizeaza utilizarea spatiului pe disc si arata folderele si fisierele care ocupa cel mai mult.' },
    [PSCustomObject]@{ Name = 'Revo Uninstaller'; Id = 'RevoUninstaller.RevoUninstaller'; Architecture = ''; CleanupPaths = @('Revo Uninstaller', 'VS Revo Group\Revo Uninstaller'); Description = 'Dezinstaleaza aplicatii si poate cauta fisiere si intrari de registru ramase dupa dezinstalare.' },
    [PSCustomObject]@{ Name = 'BlueScreenView'; Id = 'NirSoft.BlueScreenView'; Architecture = ''; CleanupPaths = @('BlueScreenView'); Kind = 'Winget'; Url = ''; Description = 'Citeste fisierele crash dump si afiseaza ora, codul de eroare si driverul implicat intr-un BSOD.' },
    [PSCustomObject]@{ Name = 'OCCT Personal Edition'; Id = 'OCBase.OCCT.Personal'; Architecture = ''; CleanupPaths = @('OCCT'); Kind = 'Winget'; Url = ''; Description = 'Teste de stres pentru CPU, GPU, RAM si sursa de alimentare, cu monitorizare in timp real.' },
    [PSCustomObject]@{ Name = 'MemTest86+'; Id = ''; Architecture = ''; CleanupPaths = @('MemTest86+', 'MemTest86Plus'); Kind = 'DownloadPage'; Url = 'https://www.memtest.org/'; Description = 'Utilitar bootabil pentru diagnosticarea erorilor fizice ale memoriei RAM. Se descarca o imagine ISO sau ZIP.' },
    [PSCustomObject]@{ Name = 'FurMark 2'; Id = 'Geeks3D.FurMark.2'; Architecture = ''; CleanupPaths = @('FurMark 2', 'Geeks3D\FurMark2'); Kind = 'Winget'; Url = ''; Description = 'Testeaza stabilitatea, temperatura si viteza placii video sub sarcina extrema.' },
    [PSCustomObject]@{ Name = 'Cinebench R23'; Id = 'Maxon.CinebenchR23'; Architecture = ''; CleanupPaths = @('Cinebench R23', 'MAXON\Cinebench R23'); Kind = 'Winget'; Url = ''; Description = 'Masoara performanta procesorului la un singur fir si la toate firele disponibile.' },
    [PSCustomObject]@{ Name = 'Autoruns'; Id = 'Microsoft.Sysinternals.Autoruns'; Architecture = ''; CleanupPaths = @('Autoruns'); Kind = 'Winget'; Url = ''; Description = 'Afiseaza programele, serviciile, extensiile si driverele care pornesc automat cu Windows.' },
    [PSCustomObject]@{ Name = 'Process Explorer'; Id = 'Microsoft.Sysinternals.ProcessExplorer'; Architecture = ''; CleanupPaths = @('Process Explorer'); Kind = 'Winget'; Url = ''; Description = 'Monitorizeaza procesele si identificarea DLL-urilor, handle-urilor si resurselor blocate.' },
    [PSCustomObject]@{ Name = 'Malwarebytes AdwCleaner'; Id = 'Malwarebytes.AdwCleaner'; Architecture = ''; CleanupPaths = @('AdwCleaner', 'Malwarebytes\AdwCleaner'); Kind = 'Winget'; Url = ''; Description = 'Scaneaza si indeparteaza adware-ul, bloatware-ul si programele nedorite din sistem.' },
    [PSCustomObject]@{ Name = 'Snappy Driver Installer'; Id = 'samlab-ws.SnappyDriverInstaller'; Architecture = ''; CleanupPaths = @('Snappy Driver Installer', 'SDI'); Kind = 'Winget'; Url = ''; Description = 'Descarca driverele lipsa sau depasite si le poate instala si fara o conexiune permanenta la internet.' },
    [PSCustomObject]@{ Name = 'Ultimate Windows Tweaker'; Id = ''; Architecture = ''; CleanupPaths = @('Ultimate Windows Tweaker'); Kind = 'DownloadPage'; Url = 'https://www.thewindowsclub.com/downloads/UWT5.zip'; Description = 'Pachet ZIP portabil descarcat direct de la publicatia oficiala; nu necesita instalare. Creeaza un punct de restaurare inainte de a aplica modificari.' },
    [PSCustomObject]@{ Name = 'Rescuezilla'; Id = ''; Architecture = ''; CleanupPaths = @('Rescuezilla'); Kind = 'DownloadPage'; Url = 'https://rescuezilla.com/download.html'; Description = 'Imagine bootabila pentru backup, clonare de discuri si recuperare de date. Se ruleaza de pe un stick USB.' },
    [PSCustomObject]@{ Name = 'Clonezilla'; Id = ''; Architecture = ''; CleanupPaths = @('Clonezilla'); Kind = 'DownloadPage'; Url = 'https://clonezilla.org/downloads.php'; Description = 'Clonare open-source pe parti utilizate sau sector cu sector, cu interfață text. Se ruleaza de pe USB/CD.' }
)
$serviceAppChecks = @()
$serviceAppColumnCount = 3
$serviceAppRowCount = [int][Math]::Ceiling($serviceAppList.Count / $serviceAppColumnCount)
for ($i = 0; $i -lt $serviceAppList.Count; $i++) {
    $column = [int][Math]::Floor($i / $serviceAppRowCount)
    $row = $i % $serviceAppRowCount
    $columnX = 20 + ($column * 190)

    $check = New-Object System.Windows.Forms.CheckBox
    $check.Text = $serviceAppList[$i].Name
    $check.Tag = $serviceAppList[$i]
    $check.Location = New-Object System.Drawing.Point($columnX, (55 + ($row * 30)))
    $check.Size = New-Object System.Drawing.Size(185, 24)
    $check.UseVisualStyleBackColor = $true
    $tabAppService.Controls.Add($check)
    $appToolTip.SetToolTip($check, $serviceAppList[$i].Description)
    $descriptionLabel = $appServiceNote
    $description = $serviceAppList[$i].Description
    $check.Add_MouseEnter({
        $descriptionLabel.Text = $description
    }.GetNewClosure())
    $check.Add_MouseLeave({
        $descriptionLabel.Text = 'Treci cu mouse-ul peste o aplicatie pentru a vedea ce face.'
    }.GetNewClosure())
    $serviceAppChecks += $check
}

function Get-ServiceAppCleanupAliases {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $aliases = @($App.Name)
    foreach ($relativePath in @($App.CleanupPaths)) {
        $leaf = Split-Path -Path $relativePath -Leaf
        if ($leaf) {
            $aliases += $leaf
        }
    }

    return @($aliases | Where-Object { $_ } | Select-Object -Unique)
}

function Test-ServiceAppNameMatchesAlias {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Alias
    )

    if ($Name.Equals($Alias, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    if (-not $Name.StartsWith($Alias, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $false
    }

    $suffix = $Name.Substring($Alias.Length)
    return $suffix -match '^\s*(\(|v?\d|x(?:86|64)(?:\b|$))'
}

function Get-ServiceAppCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $userProfile = [Environment]::GetFolderPath([Environment+SpecialFolder]::UserProfile)
    $roots = @(
        $env:ProgramFiles
        ${env:ProgramFiles(x86)}
        $env:ProgramData
        $env:LOCALAPPDATA
        $env:APPDATA
        (Join-Path -Path $userProfile -ChildPath 'AppData\LocalLow')
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique

    $candidates = @()
    foreach ($root in $roots) {
        $rootPath = [System.IO.Path]::GetFullPath($root).TrimEnd('\')
        $relativePaths = @($App.CleanupPaths) + (Get-ServiceAppCleanupAliases -App $App)
        foreach ($relativePath in ($relativePaths | Select-Object -Unique)) {
            if ([System.IO.Path]::IsPathRooted($relativePath) -or
                $relativePath -match '(^|[\\/])\.\.?([\\/]|$)') {
                continue
            }

            $candidatePath = [System.IO.Path]::GetFullPath(
                (Join-Path -Path $rootPath -ChildPath $relativePath)
            )
            if (-not $candidatePath.StartsWith(
                ($rootPath + '\'),
                [System.StringComparison]::OrdinalIgnoreCase
            )) {
                continue
            }

            if (-not (Test-Path -LiteralPath $candidatePath -PathType Container)) {
                continue
            }

            $directory = Get-Item -LiteralPath $candidatePath -Force -ErrorAction Stop
            if (($directory.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                continue
            }

            $candidates += [PSCustomObject]@{
                AppName = $App.Name
                Kind = 'Folder'
                Path = $candidatePath
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-ServiceAppRegistryCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $aliases = Get-ServiceAppCleanupAliases -App $App
    $softwareRoots = @(
        'Registry::HKEY_CURRENT_USER\Software'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node'
    )
    $uninstallRoots = @(
        'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    $candidates = @()

    foreach ($root in $softwareRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        $relativePaths = @($App.CleanupPaths) + $aliases
        foreach ($relativePath in ($relativePaths | Select-Object -Unique)) {
            if ([System.IO.Path]::IsPathRooted($relativePath) -or
                $relativePath -match '(^|[\\/])\.\.?([\\/]|$)') {
                continue
            }

            $candidatePath = Join-Path -Path $root -ChildPath $relativePath
            if (Test-Path -LiteralPath $candidatePath -PathType Container) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Registry'
                    Path = $candidatePath
                }
            }
        }
    }

    foreach ($root in $uninstallRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        foreach ($entry in (Get-ChildItem -LiteralPath $root -ErrorAction Stop)) {
            $properties = Get-ItemProperty -LiteralPath $entry.PSPath -ErrorAction Stop
            $displayName = [string]$properties.DisplayName
            if (-not $displayName) {
                continue
            }

            $matchesApp = $false
            foreach ($alias in $aliases) {
                if (Test-ServiceAppNameMatchesAlias -Name $displayName -Alias $alias) {
                    $matchesApp = $true
                    break
                }
            }

            if ($matchesApp) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Registry'
                    Path = $entry.PSPath
                }
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-ServiceAppShortcutCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $shortcutRoots = @(
        [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
        (Join-Path -Path $env:PUBLIC -ChildPath 'Desktop')
        (Join-Path -Path $env:APPDATA -ChildPath 'Microsoft\Windows\Start Menu\Programs')
        (Join-Path -Path $env:ProgramData -ChildPath 'Microsoft\Windows\Start Menu\Programs')
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique
    $aliases = Get-ServiceAppCleanupAliases -App $App
    $candidates = @()

    foreach ($root in $shortcutRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        foreach ($shortcut in (Get-ChildItem -LiteralPath $root -Filter '*.lnk' -File -Recurse -Force -ErrorAction Stop)) {
            $matchesApp = $false
            foreach ($alias in $aliases) {
                if (Test-ServiceAppNameMatchesAlias -Name $shortcut.BaseName -Alias $alias) {
                    $matchesApp = $true
                    break
                }
            }

            if ($matchesApp -and
                (($shortcut.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Shortcut'
                    Path = $shortcut.FullName
                }
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Invoke-AppServiceWingetQuery {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$Operation
    )

    $wingetPath = Ensure-WingetAvailable
    Show-Status "$Operation..."
    $output = @(
        & $wingetPath @Arguments 2>&1 |
            ForEach-Object { $_.ToString() }
    )
    $exitCode = $LASTEXITCODE
    $details = $output -join [Environment]::NewLine

    if ($exitCode -ne 0) {
        throw "$Operation a esuat. Cod winget: $exitCode.`r`n$details"
    }
    if ($details -match '(?i)failed in attempting to update the source|failed to update source|failed when searching source') {
        throw "$Operation nu a putut verifica sursele winget. Reincearca dupa ce verifici conexiunea la internet.`r`n$details"
    }

    return [PSCustomObject]@{
        Output = [string[]]$output
    }
}

function Test-AppServiceWingetOutputContainsId {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Output,

        [Parameter(Mandatory = $true)]
        [string]$Id
    )

    $pattern = '(?i)(?<![A-Za-z0-9_.-])' + [regex]::Escape($Id) + '(?![A-Za-z0-9_.-])'
    foreach ($line in $Output) {
        if ($line -match $pattern) {
            return $true
        }
    }

    return $false
}

function Get-ServiceAppWingetPackageCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    if ([string]::IsNullOrWhiteSpace($App.Id) -or
        [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        return @()
    }

    $packagesRoot = Join-Path `
        -Path $env:LOCALAPPDATA `
        -ChildPath 'Microsoft\WinGet\Packages'
    if (-not (Test-Path -LiteralPath $packagesRoot -PathType Container)) {
        return @()
    }

    $packagePrefix = $App.Id + '_'
    $candidates = @()
    foreach ($directory in (Get-ChildItem -LiteralPath $packagesRoot -Directory -Force -ErrorAction Stop)) {
        if (-not $directory.Name.StartsWith(
            $packagePrefix,
            [System.StringComparison]::OrdinalIgnoreCase
        )) {
            continue
        }
        if (($directory.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            continue
        }

        $candidates += [PSCustomObject]@{
            AppName = $App.Name
            Kind = 'WinGet package'
            Path = $directory.FullName
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-AppServiceWingetSnapshot {
    $installedQuery = Invoke-AppServiceWingetQuery `
        -Arguments @('list', '--accept-source-agreements', '--disable-interactivity') `
        -Operation 'Se verifica aplicatiile instalate'
    $upgradeQuery = Invoke-AppServiceWingetQuery `
        -Arguments @('list', '--upgrade-available', '--accept-source-agreements', '--disable-interactivity') `
        -Operation 'Se verifica actualizarile disponibile'

    return [PSCustomObject]@{
        InstalledOutput = [string[]]$installedQuery.Output
        UpgradeOutput = [string[]]$upgradeQuery.Output
    }
}

function Remove-ServiceAppRemnants {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $candidates = @()
    $failures = @()
    try {
        $candidates += @(Get-ServiceAppCleanupCandidates -App $App)
    }
    catch {
        $failures += "Folderele pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppWingetPackageCleanupCandidates -App $App)
    }
    catch {
        $failures += "Pachetul WinGet pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppRegistryCleanupCandidates -App $App)
    }
    catch {
        $failures += "Registry pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppShortcutCleanupCandidates -App $App)
    }
    catch {
        $failures += "Shortcut-urile pentru $($App.Name): $($_.Exception.Message)"
    }

    $removed = @()
    foreach ($candidate in ($candidates | Sort-Object Path -Unique)) {
        if (-not (Test-Path -LiteralPath $candidate.Path)) {
            continue
        }

        try {
            if ($candidate.Kind -in @('Folder', 'WinGet package') -and
                -not (Test-ServiceAppCleanupFolderSafe -Path $candidate.Path)) {
                throw 'Folderul contine un junction sau link simbolic; stergerea recursiva a fost oprita.'
            }

            Remove-Item `
                -LiteralPath $candidate.Path `
                -Recurse `
                -Force `
                -ErrorAction Stop

            if (Test-Path -LiteralPath $candidate.Path) {
                throw 'Calea exista in continuare dupa stergere.'
            }
            $removed += "$($candidate.Kind): $($candidate.Path)"
        }
        catch {
            $failures += "Nu s-a putut sterge $($candidate.Path): $($_.Exception.Message)"
        }
    }

    return [PSCustomObject]@{
        Removed = [string[]]$removed
        Failures = [string[]]$failures
    }
}

function Test-ServiceAppCleanupFolderSafe {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($Path)
    while ($pending.Count -gt 0) {
        $currentPath = $pending.Pop()
        foreach ($item in (Get-ChildItem -LiteralPath $currentPath -Force -ErrorAction Stop)) {
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                return $false
            }
            if ($item.PSIsContainer) {
                $pending.Push($item.FullName)
            }
        }
    }

    return $true
}

function Invoke-AppServiceWinget {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$Operation
    )

    $wingetPath = Ensure-WingetAvailable

    Show-Status "$Operation..."
    $output = @(
        & $wingetPath @Arguments 2>&1 |
            ForEach-Object { $_.ToString() }
    )
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -and $exitCode -ne 3010) {
        $details = $output -join [Environment]::NewLine
        throw "$Operation a esuat. Cod winget: $exitCode.`r`n$details"
    }
    return $exitCode
}

function Get-SelectedServiceApps {
    return @(
        $serviceAppChecks |
            Where-Object { $_.Checked } |
            ForEach-Object { $_.Tag }
    )
}

$appServiceInstallButton = New-Object System.Windows.Forms.Button
$appServiceInstallButton.Text = 'Install'
$appServiceInstallButton.Location = New-Object System.Drawing.Point(20, 295)
$appServiceInstallButton.Size = New-Object System.Drawing.Size(100, 38)
$tabAppService.Controls.Add($appServiceInstallButton)

function Set-AppServiceActionsEnabled {
    param(
        [Parameter(Mandatory = $true)]
        [bool]$Enabled
    )

    foreach ($button in @(
        $script:appServiceInstallButton
        $script:appServiceCheckUpdatesButton
        $script:appServiceUpdateAllButton
        $script:appServiceRepairButton
        $script:appServiceUninstallButton
    )) {
        if ($null -ne $button) {
            $button.Enabled = $Enabled
        }
    }
}

$appServiceInstallButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza cel putin o aplicatie.',
            'App Service'
        ) | Out-Null
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    $installedApps = @()
    $openedLinks = @()
    $failed = @()
    try {
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $wingetReady = $true
        if ($wingetApps.Count -gt 0) {
            try {
                Ensure-WingetAvailable | Out-Null
            }
            catch {
                $wingetReady = $false
                foreach ($app in $wingetApps) {
                    $failed += "$($app.Name): $($_.Exception.Message)"
                }
            }
        }

        foreach ($app in $selectedApps) {
            if ($app.Kind -eq 'DownloadPage') {
                try {
                    Start-Process -FilePath $app.Url -ErrorAction Stop
                    $openedLinks += $app.Name
                }
                catch {
                    $failed += "$($app.Name): $($_.Exception.Message)"
                }
                continue
            }
            if (-not $wingetReady) {
                continue
            }

            try {
                $failureReason = $null
                if (Install-WingetPackage `
                    -Id $app.Id `
                    -Name $app.Name `
                    -Architecture $app.Architecture `
                    -FailureReason ([ref]$failureReason)) {
                    $installedApps += $app.Name
                }
                else {
                    $failed += "$($app.Name): $failureReason"
                }
            }
            catch {
                $failed += "$($app.Name): $($_.Exception.Message)"
            }
        }

        $report = @()
        if ($installedApps.Count -gt 0) {
            $report += "Instalate:`r`n$($installedApps -join [Environment]::NewLine)"
        }
        if ($openedLinks.Count -gt 0) {
            $report += "Linkuri oficiale deschise (nu reprezinta instalare automata):`r`n$($openedLinks -join [Environment]::NewLine)"
        }
        if ($failed.Count -gt 0) {
            $report += "Esuate:`r`n$($failed -join [Environment]::NewLine)"
        }

        Show-Status "Install: $($installedApps.Count) instalate, $($openedLinks.Count) linkuri deschise, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($report -join "`r`n`r`n"),
            'App Service - Rezultatul instalarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    finally {
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceCheckUpdatesButton = New-Object System.Windows.Forms.Button
$appServiceCheckUpdatesButton.Text = 'Check Updates'
$appServiceCheckUpdatesButton.Location = New-Object System.Drawing.Point(130, 295)
$appServiceCheckUpdatesButton.Size = New-Object System.Drawing.Size(105, 38)
$tabAppService.Controls.Add($appServiceCheckUpdatesButton)
$appServiceCheckUpdatesButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pentru care vrei sa verifici actualizarile.',
            'App Service'
        ) | Out-Null
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $results = @()
        $updatesAvailable = 0
        foreach ($app in @($selectedApps | Where-Object { $_.Kind -eq 'DownloadPage' })) {
            $results += "$($app.Name): gestionare manuala; nu poate fi verificata prin winget."
        }

        if ($wingetApps.Count -gt 0) {
            $snapshot = Get-AppServiceWingetSnapshot
            foreach ($app in $wingetApps) {
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.InstalledOutput -Id $app.Id)) {
                    if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                        $results += "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                    }
                    else {
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget."
                    }
                }
                elseif (Test-AppServiceWingetOutputContainsId -Output $snapshot.UpgradeOutput -Id $app.Id) {
                    $results += "$($app.Name): exista o actualizare."
                    $updatesAvailable++
                }
                else {
                    $results += "$($app.Name): este la zi."
                }
            }
        }

        Show-Status "Check Updates: $updatesAvailable actualizari disponibile pentru selectia curenta."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Actualizari pentru selectia curenta',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        Show-Status 'Verificarea actualizarilor a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceUpdateAllButton = New-Object System.Windows.Forms.Button
$appServiceUpdateAllButton.Text = 'Update Selected'
$appServiceUpdateAllButton.Location = New-Object System.Drawing.Point(245, 295)
$appServiceUpdateAllButton.Size = New-Object System.Drawing.Size(110, 38)
$tabAppService.Controls.Add($appServiceUpdateAllButton)
$appServiceUpdateAllButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa le actualizezi.',
            'App Service'
        ) | Out-Null
        return
    }

    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se vor actualiza numai aplicatiile winget bifate. Aplicatiile descarcate manual nu pot fi actualizate de acest buton.`r`n`r`n$((@($selectedApps | ForEach-Object { $_.Name }) -join ', '))`r`n`r`nContinui?",
        'Confirma actualizarea selectiei',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $results = @()
        $failed = @()
        $updated = 0
        foreach ($app in @($selectedApps | Where-Object { $_.Kind -eq 'DownloadPage' })) {
            $results += "$($app.Name): descarcare/manual; omisa."
        }

        if ($wingetApps.Count -gt 0) {
            $snapshot = Get-AppServiceWingetSnapshot
            foreach ($app in $wingetApps) {
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.InstalledOutput -Id $app.Id)) {
                    if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                        $results += "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                    }
                    else {
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget."
                    }
                    continue
                }
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.UpgradeOutput -Id $app.Id)) {
                    $results += "$($app.Name): este deja la zi."
                    continue
                }

                try {
                    $exitCode = Invoke-AppServiceWinget `
                        -Arguments @('upgrade', '--id', $app.Id, '--exact', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') `
                        -Operation "Se actualizeaza $($app.Name)"
                    $updated++
                    $restartNote = if ($exitCode -eq 3010) { ' (este necesara repornirea)' } else { '' }
                    $results += "$($app.Name): actualizata$restartNote."
                }
                catch {
                    $message = "$($app.Name): $($_.Exception.Message)"
                    $failed += $message
                    $results += $message
                }
            }
        }

        Show-Status "Update Selected: $updated actualizate, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul actualizarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    catch {
        Show-Status 'Actualizarea selectiei a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceRepairButton = New-Object System.Windows.Forms.Button
$appServiceRepairButton.Text = 'Repair'
$appServiceRepairButton.Location = New-Object System.Drawing.Point(365, 295)
$appServiceRepairButton.Size = New-Object System.Drawing.Size(90, 38)
$tabAppService.Controls.Add($appServiceRepairButton)
$appServiceRepairButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa incerci repararea.',
            'App Service'
        ) | Out-Null
        return
    }

    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        'Winget poate repara doar instalatoarele care implementeaza aceasta functie. Se incearca repararea numai pentru aplicatiile winget bifate. Continui?',
        'Reparare aplicatii selectate',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $results = @()
        $failed = @()
        $repaired = 0
        $manualOnly = 0
        foreach ($app in $selectedApps) {
            if ($app.Kind -eq 'DownloadPage') {
                $manualOnly++
                $results += "$($app.Name): manual/bootabila; repararea nu este gestionata de winget."
                continue
            }
            if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                $message = "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                $failed += $message
                $results += $message
                continue
            }
            try {
                $exitCode = Invoke-AppServiceWinget `
                    -Arguments @('repair', '--id', $app.Id, '--exact', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') `
                    -Operation "Se repara $($app.Name)"
                $repaired++
                $restartNote = if ($exitCode -eq 3010) { ' (este necesara repornirea)' } else { '' }
                $results += "$($app.Name): reparare terminata$restartNote."
            }
            catch {
                $message = "$($app.Name): $($_.Exception.Message)"
                $failed += $message
                $results += $message
            }
        }
        Show-Status "Repair: $repaired reparate, $manualOnly manuale, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul repararii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    finally {
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceUninstallButton = New-Object System.Windows.Forms.Button
$appServiceUninstallButton.Text = 'Uninstall'
$appServiceUninstallButton.Location = New-Object System.Drawing.Point(465, 295)
$appServiceUninstallButton.Size = New-Object System.Drawing.Size(100, 38)
$tabAppService.Controls.Add($appServiceUninstallButton)
$appServiceUninstallButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa le dezinstalezi.',
            'App Service'
        ) | Out-Null
        return
    }

    $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
    if ($wingetApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Aplicatiile selectate sunt descarcari manuale sau imagini bootabile; nu au fost instalate si nu pot fi dezinstalate de winget.',
            'App Service - Gestionare manuala',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
        return
    }

    $names = ($wingetApps | ForEach-Object { $_.Name }) -join ', '
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se vor dezinstala aplicatiile winget bifate. Dupa dezinstalare se vor sterge folderele cunoscute ale aplicatiei, setarile/cache-ul specific, shortcut-urile si cheile registry identificate. Setarile personale din aceste foldere se vor pierde; datele comune si folderele din afara cailor cunoscute nu vor fi atinse. Aplicatiile descarcate manual nu vor fi dezinstalate.`r`n`r`nAplicatii winget selectate: $names`r`n`r`nContinui?",
        'Confirma dezinstalarea si curatarea profunda',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $results = @()
        $failed = @()
        $notInstalled = @()
        $uninstalledApps = @()
        $cleanedOrphanApps = @()

        foreach ($app in $selectedApps) {
            if ($app.Kind -eq 'DownloadPage') {
                $results += "$($app.Name): descarcare/manuala; dezinstalarea trebuie facuta manual."
                continue
            }

            try {
                Invoke-AppServiceWinget `
                    -Arguments @('uninstall', '--id', $app.Id, '--exact', '--silent', '--purge', '--accept-source-agreements', '--disable-interactivity') `
                    -Operation "Se dezinstaleaza $($app.Name)" | Out-Null
                $uninstalledApps += $app
            }
            catch {
                if ($_.Exception.Message -match '-1978335212|0x8A150014|No installed package found') {
                    $packageFolders = @(Get-ServiceAppWingetPackageCleanupCandidates -App $app)
                    if ($packageFolders.Count -gt 0) {
                        $cleanup = Remove-ServiceAppRemnants -App $app
                        if ($cleanup.Failures.Count -gt 0) {
                            foreach ($failure in $cleanup.Failures) {
                                $failed += $failure
                                $results += $failure
                            }
                            $results += "$($app.Name): winget nu a recunoscut aplicatia; s-au gasit urme in folderul exact al pachetului, dar curatarea a avut erori."
                        }
                        else {
                            $cleanedOrphanApps += $app.Name
                            $results += "$($app.Name): winget nu a recunoscut aplicatia, dar folderul exact al pachetului si urmele cunoscute au fost curatate."
                        }
                    }
                    else {
                        $notInstalled += $app.Name
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget; nu s-au sters fisiere."
                    }
                }
                else {
                    $message = "$($app.Name): dezinstalarea a esuat. $($_.Exception.Message)"
                    $failed += $message
                    $results += $message
                }
            }
        }

        foreach ($app in $uninstalledApps) {
            $cleanup = Remove-ServiceAppRemnants -App $app
            if ($cleanup.Failures.Count -gt 0) {
                foreach ($failure in $cleanup.Failures) {
                    $failed += $failure
                    $results += $failure
                }
            }
            $removedCount = $cleanup.Removed.Count
            if ($cleanup.Failures.Count -eq 0) {
                $results += "$($app.Name): dezinstalata; curatari specifice sterse: $removedCount."
            }
            else {
                $results += "$($app.Name): dezinstalata; unele urme nu au putut fi sterse ($($cleanup.Failures.Count) erori)."
            }
        }

        Show-Status "Uninstall: $($uninstalledApps.Count) dezinstalate, $($cleanedOrphanApps.Count) pachete orfane curatate, $($notInstalled.Count) negasite, $($failed.Count) erori."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul dezinstalarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0 -or $notInstalled.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    catch {
        Show-Status 'Dezinstalarea selectiei a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$tabActivation = New-Object System.Windows.Forms.TabPage
$tabActivation.Text = 'Windows / Office'
[void]$tabs.TabPages.Add($tabActivation)

$activationTitle = New-Object System.Windows.Forms.Label
$activationTitle.Text = 'Windows & Office'
$activationTitle.Location = New-Object System.Drawing.Point(20, 12)
$activationTitle.Size = New-Object System.Drawing.Size(520, 26)
$activationTitle.Font = New-Object System.Drawing.Font('Segoe UI', 13, [System.Drawing.FontStyle]::Bold)
$tabActivation.Controls.Add($activationTitle)

$activationInfo = New-Object System.Windows.Forms.Label
$activationInfo.Text = 'Activare si instalare • necesare drepturi de Administrator'
$activationInfo.Location = New-Object System.Drawing.Point(21, 38)
$activationInfo.Size = New-Object System.Drawing.Size(520, 20)
$activationInfo.ForeColor = [System.Drawing.Color]::DimGray
$tabActivation.Controls.Add($activationInfo)

$activationCard = New-Object System.Windows.Forms.GroupBox
$activationCard.Text = 'Activare Windows / Office'
$activationCard.Location = New-Object System.Drawing.Point(20, 62)
$activationCard.Size = New-Object System.Drawing.Size(545, 128)
$activationCard.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$tabActivation.Controls.Add($activationCard)

$hwidButton = New-Object System.Windows.Forms.Button
$hwidButton.Text = 'Activeaza Windows'
$hwidButton.Location = New-Object System.Drawing.Point(18, 28)
$hwidButton.Size = New-Object System.Drawing.Size(245, 38)
$hwidButton.FlatStyle = 'Flat'
$hwidButton.BackColor = [System.Drawing.Color]::WhiteSmoke
$activationCard.Controls.Add($hwidButton)

$ohookButton = New-Object System.Windows.Forms.Button
$ohookButton.Text = 'Activeaza Office'
$ohookButton.Location = New-Object System.Drawing.Point(282, 28)
$ohookButton.Size = New-Object System.Drawing.Size(245, 38)
$ohookButton.FlatStyle = 'Flat'
$ohookButton.BackColor = [System.Drawing.Color]::WhiteSmoke
$activationCard.Controls.Add($ohookButton)

$tsforgeButton = New-Object System.Windows.Forms.Button
$tsforgeButton.Text = 'Windows + Office'
$tsforgeButton.Location = New-Object System.Drawing.Point(18, 78)
$tsforgeButton.Size = New-Object System.Drawing.Size(245, 38)
$tsforgeButton.FlatStyle = 'Flat'
$tsforgeButton.BackColor = [System.Drawing.Color]::WhiteSmoke
$activationCard.Controls.Add($tsforgeButton)

$kmsButton = New-Object System.Windows.Forms.Button
$kmsButton.Text = 'Activare KMS'
$kmsButton.Location = New-Object System.Drawing.Point(282, 78)
$kmsButton.Size = New-Object System.Drawing.Size(245, 38)
$kmsButton.FlatStyle = 'Flat'
$kmsButton.BackColor = [System.Drawing.Color]::WhiteSmoke
$activationCard.Controls.Add($kmsButton)

$officeDownloadCard = New-Object System.Windows.Forms.GroupBox
$officeDownloadCard.Text = 'Instalare Microsoft Office'
$officeDownloadCard.Location = New-Object System.Drawing.Point(20, 202)
$officeDownloadCard.Size = New-Object System.Drawing.Size(545, 126)
$officeDownloadCard.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$tabActivation.Controls.Add($officeDownloadCard)

$officeDownloadLabel = New-Object System.Windows.Forms.Label
$officeDownloadLabel.Text = 'Alege varianta Office dorita'
$officeDownloadLabel.Location = New-Object System.Drawing.Point(18, 24)
$officeDownloadLabel.Size = New-Object System.Drawing.Size(500, 18)
$officeDownloadLabel.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$officeDownloadCard.Controls.Add($officeDownloadLabel)

$officeDownloadList = @(
    [PSCustomObject]@{ Name = 'Office LTSC 2024 Professional Plus - x64 (Volume)'; Product = 'ProPlus2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office LTSC 2024 Standard - x64 (Volume)'; Product = 'Standard2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office Home & Business 2024 - x64 (Retail)'; Product = 'HomeBusiness2024Retail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Project 2024 Professional - x64 (Volume)'; Product = 'ProjectPro2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Project 2024 Standard - x64 (Volume)'; Product = 'ProjectStd2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2024 Professional - x64 (Volume)'; Product = 'VisioPro2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2024 Standard - x64 (Volume)'; Product = 'VisioStd2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office LTSC 2021 Professional Plus - x64 (Volume)'; Product = 'ProPlus2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Office LTSC 2021 Standard - x64 (Volume)'; Product = 'Standard2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Office Home & Business 2021 - x64 (Retail)'; Product = 'HomeBusiness2021Retail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Project 2021 Professional - x64 (Volume)'; Product = 'ProjectPro2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Project 2021 Standard - x64 (Volume)'; Product = 'ProjectStd2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2021 Professional - x64 (Volume)'; Product = 'VisioPro2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2021 Standard - x64 (Volume)'; Product = 'VisioStd2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Apps for Enterprise (fara Teams) - x64'; Product = 'O365ProPlusEEANoTeamsRetail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Apps for Enterprise (fara Teams) - x86'; Product = 'O365ProPlusEEANoTeamsRetail'; Platform = 'x86'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Business Standard - x64'; Product = 'O365BusinessRetail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Family - x64'; Product = 'O365HomePremRetail'; Platform = 'x64'; Channel = 'Current' }
)

function New-OfficeInstallConfiguration {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Edition
    )

    $matchingEditions = @(
        $officeDownloadList |
            Where-Object {
                $_.Product -eq $Edition.Product -and
                $_.Platform -eq $Edition.Platform
            }
    )
    if ($matchingEditions.Count -ne 1) {
        throw "Editia Office selectata nu este in lista verificarilor permise: $($Edition.Name)."
    }

    $officeClientEdition = switch ($Edition.Platform) {
        'x64' { '64' }
        'x86' { '32' }
        default { throw "Arhitectura Office nu este acceptata: $($Edition.Platform)." }
    }

    if ($Edition.Product -notmatch '^[A-Za-z0-9]+$') {
        throw 'ID-ul produsului Office contine caractere neasteptate.'
    }
    if (@('PerpetualVL2021', 'PerpetualVL2024', 'Current') -notcontains $Edition.Channel) {
        throw "Canalul de instalare Office nu este acceptat: $($Edition.Channel)."
    }

    [xml]$configuration = @"
<Configuration>
  <Add OfficeClientEdition="$officeClientEdition" Channel="$($Edition.Channel)">
    <Product ID="$($Edition.Product)">
      <Language ID="MatchOS" />
    </Product>
  </Add>
  <Display Level="Full" AcceptEULA="TRUE" />
</Configuration>
"@

    return $configuration
}

function Install-OfficeEdition {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Edition
    )

    $workDirectory = Join-Path `
        -Path ([System.IO.Path]::GetTempPath()) `
        -ChildPath ('WindowsToolkit-Office-{0}' -f [Guid]::NewGuid().ToString('N'))
    $extractDirectory = Join-Path -Path $workDirectory -ChildPath 'ODT'
    $bootstrapperPath = Join-Path -Path $workDirectory -ChildPath 'OfficeDeploymentTool.exe'
    $configurationPath = Join-Path -Path $workDirectory -ChildPath 'OfficeConfiguration.xml'
    $odtUrl = 'https://download.microsoft.com/download/6c1eeb25-cf8b-41d9-8d0d-cc1dbc032140/officedeploymenttool_20527-20150.exe'

    try {
        $configuration = New-OfficeInstallConfiguration -Edition $Edition
        New-Item -Path $workDirectory -ItemType Directory -ErrorAction Stop | Out-Null
        New-Item -Path $extractDirectory -ItemType Directory -ErrorAction Stop | Out-Null
        $configuration.Save($configurationPath)

        Show-Status 'Se descarca Office Deployment Tool de la Microsoft...'
        Invoke-RemoteFileDownload `
            -Url $odtUrl `
            -Destination $bootstrapperPath | Out-Null

        $bootstrapperSignature = Get-AuthenticodeSignature `
            -FilePath $bootstrapperPath `
            -ErrorAction Stop
        if ($bootstrapperSignature.Status -ne [System.Management.Automation.SignatureStatus]::Valid -or
            $bootstrapperSignature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
            throw 'Semnatura Office Deployment Tool nu este valida sau nu apartine Microsoft. Fisierul nu va fi rulat.'
        }

        Show-Status 'Se pregateste installerul Office...'
        $extractArguments = '/quiet /extract:"{0}"' -f $extractDirectory
        $extractProcess = Start-Process `
            -FilePath $bootstrapperPath `
            -ArgumentList $extractArguments `
            -Wait `
            -PassThru `
            -WindowStyle Hidden `
            -ErrorAction Stop
        if ($extractProcess.ExitCode -ne 0) {
            throw "Extragerea Office Deployment Tool a esuat (cod $($extractProcess.ExitCode))."
        }

        $setupPath = Join-Path -Path $extractDirectory -ChildPath 'setup.exe'
        if (-not (Test-Path -LiteralPath $setupPath -PathType Leaf)) {
            throw 'Office Deployment Tool nu a extras setup.exe.'
        }

        $setupSignature = Get-AuthenticodeSignature `
            -FilePath $setupPath `
            -ErrorAction Stop
        if ($setupSignature.Status -ne [System.Management.Automation.SignatureStatus]::Valid -or
            $setupSignature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
            throw 'Semnatura setup.exe Office nu este valida sau nu apartine Microsoft. Fisierul nu va fi rulat.'
        }

        Show-Status "Se instaleaza $($Edition.Name). Nu inchide aplicatia pana la finalizare..."
        $configurationArguments = '/configure "{0}"' -f $configurationPath
        $installProcess = Start-Process `
            -FilePath $setupPath `
            -ArgumentList $configurationArguments `
            -Verb RunAs `
            -Wait `
            -PassThru `
            -ErrorAction Stop
        if ($installProcess.ExitCode -ne 0 -and $installProcess.ExitCode -ne 3010) {
            throw "Instalarea Office a esuat (cod ODT $($installProcess.ExitCode)). Verifica jurnalele Office din folderul TEMP."
        }

        $registryPaths = @(
            'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
            'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Office\ClickToRun\Configuration'
        )
        $productRegistered = $false
        for ($attempt = 0; $attempt -lt 10 -and -not $productRegistered; $attempt++) {
            foreach ($registryPath in $registryPaths) {
                if (-not (Test-Path -LiteralPath $registryPath)) {
                    continue
                }

                $officeConfiguration = Get-ItemProperty `
                    -LiteralPath $registryPath `
                    -ErrorAction Stop
                $installedProducts = @(
                    ([string]$officeConfiguration.ProductReleaseIds -split '[,;]') |
                        ForEach-Object { $_.Trim() }
                )
                if ($installedProducts -contains $Edition.Product) {
                    $productRegistered = $true
                    break
                }
            }

            if (-not $productRegistered) {
                Start-Sleep -Seconds 1
            }
        }

        if (-not $productRegistered) {
            throw "Office Deployment Tool s-a terminat, dar ID-ul $($Edition.Product) nu apare in configuratia Click-to-Run. Verifica jurnalele din folderul TEMP inainte sa incerci din nou."
        }

        return $installProcess.ExitCode
    }
    finally {
        if (Test-Path -LiteralPath $workDirectory -PathType Container) {
            try {
                $workItem = Get-Item -LiteralPath $workDirectory -Force -ErrorAction Stop
                if (($workItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'Folderul temporar Office a devenit un link; curatarea automata a fost oprita.'
                }
                Remove-Item `
                    -LiteralPath $workDirectory `
                    -Recurse `
                    -Force `
                    -ErrorAction Stop
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Nu s-a putut curata folderul temporar Office $workDirectory :`r`n$($_.Exception.Message)",
                    'Office - Curatare temporara',
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                ) | Out-Null
            }
        }
    }
}

$officeEditionCombo = New-Object System.Windows.Forms.ComboBox
$officeEditionCombo.Location = New-Object System.Drawing.Point(18, 48)
$officeEditionCombo.Size = New-Object System.Drawing.Size(365, 24)
$officeEditionCombo.DropDownStyle = 'DropDownList'
$officeEditionCombo.Font = New-Object System.Drawing.Font('Segoe UI', 9)
foreach ($officeEdition in $officeDownloadList) {
    [void]$officeEditionCombo.Items.Add($officeEdition)
}
$officeEditionCombo.DisplayMember = 'Name'
$defaultOfficeEdition = $officeDownloadList |
    Where-Object { $_.Product -eq 'ProPlus2024Volume' -and $_.Platform -eq 'x64' } |
    Select-Object -First 1
if ($null -eq $defaultOfficeEdition) {
    throw 'Editia implicita Office LTSC 2024 Professional Plus Volume nu este disponibila in lista.'
}
$officeEditionCombo.SelectedItem = $defaultOfficeEdition
$officeDownloadCard.Controls.Add($officeEditionCombo)

$officeDownloadButton = New-Object System.Windows.Forms.Button
$officeDownloadButton.Text = 'Instaleaza'
$officeDownloadButton.Location = New-Object System.Drawing.Point(395, 46)
$officeDownloadButton.Size = New-Object System.Drawing.Size(132, 30)
$officeDownloadButton.FlatStyle = 'Flat'
$officeDownloadButton.BackColor = [System.Drawing.Color]::FromArgb(255, 255, 255)
$officeDownloadCard.Controls.Add($officeDownloadButton)

$officeDownloadInfo = New-Object System.Windows.Forms.Label
$officeDownloadInfo.Text = 'LTSC: Volume • Home & Business: Retail • Microsoft 365: abonament • suport Office 2021 incheiat 14.10.2026'
$officeDownloadInfo.Location = New-Object System.Drawing.Point(18, 82)
$officeDownloadInfo.Size = New-Object System.Drawing.Size(510, 24)
$officeDownloadInfo.Font = New-Object System.Drawing.Font('Segoe UI', 8)
$officeDownloadInfo.ForeColor = [System.Drawing.Color]::DimGray
$officeDownloadCard.Controls.Add($officeDownloadInfo)

$officeDownloadButton.Add_Click({
    $selectedOffice = $officeEditionCombo.SelectedItem
    if (-not $selectedOffice) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza o editie Office.',
            'Windows Toolkit'
        ) | Out-Null
        return
    }

    $licenseRequirement = if ($selectedOffice.Channel -like 'PerpetualVL*') {
        'Este necesara o licenta Volume valida pentru activare.'
    }
    elseif ($selectedOffice.Product -match '^HomeBusiness\d{4}Retail$') {
        'Este necesara licenta Office Home & Business corespunzatoare pentru activare.'
    }
    else {
        'Este necesar un abonament Microsoft 365 valid pentru activare.'
    }
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se va instala $($selectedOffice.Name). Operatiunea poate dura si poate modifica o editie Click-to-Run existenta. $licenseRequirement Continui?",
        'Confirma instalarea Microsoft Office',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    $officeDownloadButton.Enabled = $false
    try {
        $exitCode = Install-OfficeEdition -Edition $selectedOffice
        $restartNote = if ($exitCode -eq 3010) { ' Este necesara repornirea Windows.' } else { '' }
        Show-Status "$($selectedOffice.Name) instalat si confirmat in configuratia Office.$restartNote"
        [System.Windows.Forms.MessageBox]::Show(
            "$($selectedOffice.Name) a fost instalat si confirmat.$restartNote",
            'Windows Toolkit - Office instalat',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        Show-Status "Instalarea $($selectedOffice.Name) a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Instalare Office esuata',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        $officeDownloadButton.Enabled = $true
    }
})

$script:statusLabel = New-Object System.Windows.Forms.Label
$script:statusLabel.Text = 'Ready'
$script:statusLabel.Location = New-Object System.Drawing.Point(15, 560)
$script:statusLabel.Size = New-Object System.Drawing.Size(570, 25)
$form.Controls.Add($script:statusLabel)

function Invoke-MasActivation {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('HWID', 'Ohook', 'TSforge', 'OnlineKMS')]
        [string]$Method
    )

    $isAdmin = [Security.Principal.WindowsPrincipal]::new(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

    if (-not $isAdmin) {
        Show-Status 'Porneste scriptul din PowerShell cu drepturi de Administrator.'
        [System.Windows.Forms.MessageBox]::Show(
            'Pentru a rula in aceeasi consola, inchide aplicatia si porneste PowerShell cu Run as Administrator.',
            'Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        return
    }

    $activationArguments = @{
        HWID     = '/HWID'
        Ohook    = '/Ohook'
        TSforge  = '/Z-WindowsESUOffice'
        OnlineKMS = '/K-WindowsOffice'
    }
    $urls = @(
        'https://raw.githubusercontent.com/massgravel/Microsoft-Activation-Scripts/05c4f881efec946c0040cdd552d1afa9a519704b/MAS/All-In-One-Version-KL/MAS_AIO.cmd',
        'https://dev.azure.com/massgrave/Microsoft-Activation-Scripts/_apis/git/repositories/Microsoft-Activation-Scripts/items?path=/MAS/All-In-One-Version-KL/MAS_AIO.cmd&versionType=Commit&version=05c4f881efec946c0040cdd552d1afa9a519704b',
        'https://git.activated.win/Microsoft-Activation-Scripts/plain/MAS/All-In-One-Version-KL/MAS_AIO.cmd?id=05c4f881efec946c0040cdd552d1afa9a519704b'
    )
    $expectedHash = '850F979665FB93999ACAE93F4790C1FF8ED2041532060B7966A121C2D29A0BFA'
    $filePath = $null
    $downloadErrors = @()

    try {
        Show-Status "Se descarca scriptul pentru $Method..."
        $response = $null

        foreach ($url in $urls | Sort-Object { Get-Random }) {
            try {
                $response = Invoke-RestMethod -Uri $url -ErrorAction Stop
                if ($response) {
                    break
                }
            }
            catch {
                $downloadErrors += $_
            }
        }

        if (-not $response) {
            $errorDetails = ($downloadErrors | ForEach-Object { $_.Exception.Message }) -join [Environment]::NewLine
            throw "Nu s-a putut descarca scriptul MAS de la niciuna dintre surse. $errorDetails"
        }

        $stream = New-Object IO.MemoryStream
        $writer = New-Object IO.StreamWriter $stream
        $sha256 = [Security.Cryptography.SHA256]::Create()
        try {
            $writer.Write($response)
            $writer.Flush()
            $stream.Position = 0
            $hash = [BitConverter]::ToString(
                $sha256.ComputeHash($stream)
            ) -replace '-'
        }
        finally {
            $sha256.Dispose()
            $writer.Dispose()
            $stream.Dispose()
        }

        if ($hash -ne $expectedHash) {
            throw "Verificarea SHA-256 a esuat. Scriptul nu va fi executat. Hash primit: $hash"
        }

        $fileName = 'MAS_{0}.cmd' -f [Guid]::NewGuid().Guid
        $filePath = Join-Path -Path "$env:SystemRoot\Temp" -ChildPath $fileName
        [System.IO.File]::WriteAllText(
            $filePath,
            "@::: $([Guid]::NewGuid().Guid)`r`n$response",
            [System.Text.Encoding]::Default
        )

        if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
            throw 'Fisierul MAS nu a fost creat in folderul temporar.'
        }

        Show-Status "Ruleaza $Method in consola PowerShell curenta..."
        $script:statusLabel.Refresh()
        $form.Hide()

        $commandLine = '""{0}" -el -qedit {1}"' -f $filePath, $activationArguments[$Method]
        $process = Start-Process `
            -FilePath "$env:SystemRoot\System32\cmd.exe" `
            -ArgumentList "/d /c $commandLine" `
            -Wait `
            -PassThru `
            -NoNewWindow `
            -ErrorAction Stop
        $exitCode = $process.ExitCode

        if ($exitCode -ne 0) {
            throw "MAS s-a incheiat cu codul de iesire $exitCode."
        }

        Show-Status "Comanda $Method s-a incheiat (cod 0). Verifica starea activarii in Windows sau Office."
    }
    catch {
        Show-Status "Operatiunea $Method a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        if ($filePath -and (Test-Path -LiteralPath $filePath -PathType Leaf)) {
            try {
                Remove-Item -LiteralPath $filePath -Force -ErrorAction Stop
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Nu s-a putut sterge fisierul temporar ${filePath}:`r`n$($_.Exception.Message)",
                    'Windows Toolkit - Eroare',
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Error
                ) | Out-Null
            }
        }

        if (-not $form.Visible) {
            $form.Show()
            $form.Activate()
        }
    }
}

$hwidButton.Add_Click({ Invoke-MasActivation -Method 'HWID' })
$ohookButton.Add_Click({ Invoke-MasActivation -Method 'Ohook' })
$tsforgeButton.Add_Click({ Invoke-MasActivation -Method 'TSforge' })
$kmsButton.Add_Click({ Invoke-MasActivation -Method 'OnlineKMS' })

$form.ShowDialog() | Out-Null