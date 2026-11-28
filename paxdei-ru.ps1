# Pax Dei RU — установка и удаление фанатского русского перевода.
# Запуск: install-windows.bat (установка) или uninstall-windows.bat (удаление).
# Требует только встроенный в Windows PowerShell, ничего доустанавливать не нужно.
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$base = Split-Path -Parent $MyInvocation.MyCommand.Path

function Find-Game {
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (-not $steam) { $steam = "${env:ProgramFiles(x86)}\Steam" }
    $libs = @($steam -replace '/', '\')
    $vdf = Join-Path $libs[0] 'steamapps\libraryfolders.vdf'
    if (Test-Path $vdf) {
        foreach ($line in (Get-Content $vdf)) {
            if ($line -match '"path"\s+"([^"]+)"') { $libs += ($Matches[1] -replace '\\\\', '\') }
        }
    }
    foreach ($l in $libs) {
        if (-not $l) { continue }
        $p = Join-Path (Join-Path $l 'steamapps\common') 'PaxDei'
        if (Test-Path (Join-Path $p 'PaxDei\Content')) { return $p }
    }
    return $null
}

function Get-IniEncoding($path) {
    # Возвращаем кодировку, в которой файл лежит на диске, чтобы дописать в него байты в той же кодировке.
    $bytes = [System.IO.File]::ReadAllBytes($path)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        return New-Object System.Text.UTF8Encoding($false)
    }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return [System.Text.Encoding]::Unicode
    }
    return [System.Text.Encoding]::Default
}

function Warn-VersionMismatch($game) {
    $gv = Join-Path $base 'game-version.json'
    if (-not (Test-Path $gv)) { return }
    $bi = Join-Path $game 'build_info.json'
    if (-not (Test-Path $bi)) { return }
    try {
        $want = [string](Get-Content $gv -Raw | ConvertFrom-Json).game_build_id
        $have = [string](Get-Content $bi -Raw | ConvertFrom-Json).build_id
        if ($want -and $have -and ($want -ne $have)) {
            Write-Host ''
            Write-Host "Внимание: перевод собран для build $want, у тебя build $have." -ForegroundColor Yellow
            Write-Host 'Часть текста может остаться английской. Проверь, не вышло ли обновление перевода.'
        }
    } catch { }
}

if ($Uninstall) {
    $game = Find-Game
    if (-not $game) {
        $game = (Read-Host 'Папка игры не найдена. Введи путь к ...steamapps\common\PaxDei').Trim('"')
    }
    if (-not (Test-Path (Join-Path $game 'PaxDei\Content'))) { Write-Host 'Путь неверный.'; exit 1 }

    $ru = Join-Path $game 'PaxDei\Content\Localization\PaxDei\ru'
    if (Test-Path $ru) { Remove-Item $ru -Recurse -Force; Write-Host 'Перевод удалён.' }
    else { Write-Host 'Перевод не найден.' }

    $ini = Join-Path "$env:LOCALAPPDATA\PaxDei\Saved\Config\WindowsClient" 'Engine.ini'
    $bak = "$ini.bak-paxdei-ru"
    if (Test-Path $bak) {
        Move-Item $bak $ini -Force
        Write-Host 'Конфиг восстановлен из бэкапа.'
    } elseif (Test-Path $ini) {
        $enc = Get-IniEncoding $ini
        $text = [System.IO.File]::ReadAllText($ini, $enc)
        $lines = $text -split "`r?`n" | Where-Object { $_ -notmatch '^\s*Culture\s*=\s*ru\s*$' }
        [System.IO.File]::WriteAllText($ini, ($lines -join "`r`n") + "`r`n", $enc)
        Write-Host 'Culture=ru убрана из конфига.'
    }
    exit 0
}

$game = Find-Game
if (-not $game) {
    $game = (Read-Host 'Папка игры не найдена. Введи путь к ...steamapps\common\PaxDei').Trim('"')
}
if (-not (Test-Path (Join-Path $game 'PaxDei\Content'))) { Write-Host 'Путь неверный.'; exit 1 }

# 1. Файл перевода
$dest = Join-Path $game 'PaxDei\Content\Localization\PaxDei\ru'
New-Item $dest -ItemType Directory -Force | Out-Null
Copy-Item (Join-Path $base 'PaxDei\Content\Localization\PaxDei\ru\PaxDei.locres') $dest -Force
Write-Host "Файл перевода: $dest"

# 2. Язык: Culture=ru в пользовательском конфиге (оригинал сохраняется рядом как .bak)
$iniDir = "$env:LOCALAPPDATA\PaxDei\Saved\Config\WindowsClient"
New-Item $iniDir -ItemType Directory -Force | Out-Null
$ini = Join-Path $iniDir 'Engine.ini'
if ((Test-Path $ini) -and -not (Test-Path "$ini.bak-paxdei-ru")) { Copy-Item $ini "$ini.bak-paxdei-ru" }
$cur = if (Test-Path $ini) { [System.IO.File]::ReadAllText($ini, (Get-IniEncoding $ini)) } else { '' }
if ($cur -notmatch '(?m)^\s*Culture\s*=\s*ru\s*$') {
    if (Test-Path $ini) {
        [System.IO.File]::AppendAllText($ini, "`r`n[Internationalization]`r`nCulture=ru`r`n", (Get-IniEncoding $ini))
    } else {
        [System.IO.File]::WriteAllText($ini, "[Internationalization]`r`nCulture=ru`r`n", (New-Object System.Text.UTF8Encoding($false)))
    }
}

Warn-VersionMismatch $game
Write-Host 'Готово. Запускай игру — язык будет русский.'
