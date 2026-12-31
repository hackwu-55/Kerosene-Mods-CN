#Requires -Version 5.1
[CmdletBinding()]
param(
    [string] $Mods = (Join-Path $env:LOCALAPPDATA 'Suspect\mods'),
    [ValidateSet('All','NoFilter','EnhancedGore','GunFu')]
    [string] $Mod = 'All'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$Mods = (Get-Item -LiteralPath $Mods).FullName
$selected = if ($Mod -eq 'All') { 'NoFilter','EnhancedGore','GunFu' } else { $Mod }
$locale = 'Kerosene\locales\zh-CN.ini'
$changes = [ordered]@{}

function FileHash([string] $File) {
    if (!(Test-Path -LiteralPath $File -PathType Leaf)) { return 'missing' }
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $stream = [IO.File]::OpenRead($File)
        try { return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') }
        finally { $stream.Dispose() }
    } finally { $sha.Dispose() }
}

function StageFile([string] $Name, [string] $Source, [string] $Before) {
    if ($Before -ne (FileHash $Source)) {
        $changes[$Name] = @{ Source = $Source; Before = $Before }
    }
}

function DownloadOriginal($Info, [string] $Name) {
    $zip = Join-Path $temp "$Name.zip"
    $original = Join-Path $temp "$Name.original"
    $localZip = Join-Path $PSScriptRoot ([IO.Path]::GetFileName($Info.url))
    if (Test-Path -LiteralPath $localZip -PathType Leaf) {
        $zip = $localZip
    } else {
        Write-Host "正在下载原版 $($Info.url)"
        & "$env:SystemRoot\System32\curl.exe" -fLsS --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 15 --max-time 150 -o $zip $Info.url
        if ($LASTEXITCODE) { throw "下载失败。请手动把原版压缩包放到 $PSScriptRoot 后重试。" }
    }
    if ((FileHash $zip) -ne $Info.archiveSHA256) { throw "$Name 原版压缩包校验失败。" }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $entry = $archive.GetEntry("mods/$Name.asi")
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $original)
    } finally { $archive.Dispose() }
    return $original
}

function PrepareTranslation([string] $Name) {
    $info = Get-Content -LiteralPath "$PSScriptRoot\$Name\zh-CN.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $target = Join-Path $Mods "$Name.asi"
    $before = FileHash $target
    if ($before -eq $info.localizedSHA256) { return }
    if ($before -notin @('missing',$info.originalSHA256)) {
        throw "$Name.asi 与支持的 $($info.version) 版本不符。请先备份并移出其他版本。"
    }
    $included = Join-Path $PSScriptRoot "$Name\$Name.asi"
    if ((FileHash $included) -eq $info.localizedSHA256) {
        StageFile "$Name.asi" $included $before
        return
    }
    $source = if ($before -eq 'missing') { DownloadOriginal $info $Name } else { $target }
    if ((FileHash $source) -ne $info.originalSHA256) { throw "$Name 原版文件校验失败。" }
    $bytes = [IO.File]::ReadAllBytes($source)
    foreach ($row in $info.strings) {
        $text = $utf8.GetBytes($row.text)
        if ($text.Length -gt $row.bytes -or $bytes[$row.offset + $row.bytes] -ne 0) {
            throw "$Name 文本长度异常。"
        }
        [Array]::Clear($bytes, $row.offset, $row.bytes)
        [Array]::Copy($text, 0, $bytes, $row.offset, $text.Length)
    }
    $output = Join-Path $temp "$Name.asi"
    [IO.File]::WriteAllBytes($output,$bytes)
    if ((FileHash $output) -ne $info.localizedSHA256) { throw "$Name 汉化文件校验失败。" }
    StageFile "$Name.asi" $output $before
}

function PrepareMenu {
    $path = Join-Path $Mods $locale
    $before = FileHash $path
    if ($before -eq 'missing') { throw "未找到 $path，请安装 Kerosene 简体中文语言包。" }
    $content = $utf8.GetString([IO.File]::ReadAllBytes($path))
    $known = @{}
    foreach ($line in $content -split '\r?\n') {
        if ($line -match '^\s*(text\.[0-9A-F]+)\s*=') { $known[$Matches[1]] = $true }
    }
    foreach ($name in $selected) {
        if ($name -eq 'NoFilter') { continue }
        $extra = foreach ($line in Get-Content -LiteralPath "$PSScriptRoot\$name\menu.ini" -Encoding UTF8) {
            $key = ($line -split '=',2)[0]
            if ($key -and !$known.ContainsKey($key)) {
                $known[$key] = $true
                $line
            }
        }
        if ($extra) {
            $content += "`r`n# Kerosene-Mods-CN $name`r`n" + ($extra -join "`r`n") + "`r`n"
        }
    }
    $output = Join-Path $temp 'zh-CN.ini'
    [IO.File]::WriteAllBytes($output,$utf8.GetBytes($content))
    StageFile $locale $output $before
}

function PrepareLanguage {
    $name = 'EnhancedGore.ini'
    $path = Join-Path $Mods $name
    $before = FileHash $path
    $content = if ($before -eq 'missing') { '' } else { $utf8.GetString([IO.File]::ReadAllBytes($path)) }
    $pattern = '(?im)^(\uFEFF?[ \t]*language[ \t]*=[ \t]*)[^\r\n#; \t]*'
    if ($content -match $pattern) {
        $content = $content -replace $pattern, '$1zh-TW'
    } else {
        if ($content -and !$content.EndsWith("`n")) { $content += "`r`n" }
        $content += "language=zh-TW`r`n"
    }
    $output = Join-Path $temp $name
    [IO.File]::WriteAllBytes($output,$utf8.GetBytes($content))
    StageFile $name $output $before
}

function InstallChanges {
    if (!$changes.Count) { Write-Host '已是当前版本，无需更改。'; return }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $backup = Join-Path (Split-Path $Mods -Parent) "Kerosene-Mods-CN-Backup\$stamp"
    [IO.Directory]::CreateDirectory($backup) | Out-Null
    Write-Host "备份位置 $backup"
    $written = [Collections.Generic.Stack[string]]::new()
    $created = @()
    foreach ($name in $changes.Keys) {
        $target = Join-Path $Mods $name
        $copy = Join-Path $backup $name
        if ($changes[$name].Before -eq 'missing') { $created += $name; continue }
        [IO.Directory]::CreateDirectory((Split-Path $copy -Parent)) | Out-Null
        [IO.File]::Copy($target,$copy)
        if ((FileHash $copy) -ne $changes[$name].Before) { throw "文件已变化，请重试 $name" }
    }
    [IO.File]::WriteAllLines((Join-Path $backup 'added.txt'), [string[]]$created, $utf8)
    try {
        foreach ($name in $changes.Keys) {
            $target = Join-Path $Mods $name
            $plan = $changes[$name]
            $swap = "$target.$stamp.tmp"
            try {
                [IO.File]::Copy($plan.Source,$swap)
                if ((FileHash $target) -ne $plan.Before) { throw "安装期间文件已变化 $name" }
                if ($plan.Before -eq 'missing') {
                    [IO.File]::Move($swap,$target)
                } else {
                    [IO.File]::Replace($swap,$target,"$swap.old")
                }
                $written.Push($name)
                [IO.File]::Delete("$swap.old")
                if ((FileHash $target) -ne (FileHash $plan.Source)) { throw "写入校验失败 $name" }
                Write-Host "已安装 $name"
            } finally { [IO.File]::Delete($swap) }
        }
    } catch {
        foreach ($name in $written) {
            $target = Join-Path $Mods $name
            if ($name -in $created) { [IO.File]::Delete($target) }
            else { [IO.File]::Copy((Join-Path $backup $name),$target,$true) }
        }
        throw
    }
}

if (!(Test-Path -LiteralPath "$Mods\Kerosene.asi" -PathType Leaf)) { throw "未找到 $Mods\Kerosene.asi" }
if ('GunFu' -in $selected -and (Test-Path -LiteralPath "$Mods\GunFuBeta.asi")) {
    throw '请先移出 GunFuBeta.asi，避免重复加载。'
}
Write-Host "目标目录 $Mods"
$temp = Join-Path ([IO.Path]::GetTempPath()) ("Kerosene-CN-" + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temp) | Out-Null
try {
    if ('NoFilter' -in $selected) {
        $source = Join-Path $PSScriptRoot 'NoFilter\NoFilter.asi'
        if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw '请下载发行包，或先运行 NoFilter\src\build.bat。' }
        StageFile 'NoFilter.asi' $source (FileHash "$Mods\NoFilter.asi")
    }
    if ('EnhancedGore' -in $selected -or 'GunFu' -in $selected) { PrepareMenu }
    if ('EnhancedGore' -in $selected) {
        PrepareTranslation 'EnhancedGore'
        PrepareLanguage
    }
    if ('GunFu' -in $selected) { PrepareTranslation 'GunFu' }
    InstallChanges
    Write-Host '完成。请在 Kerosene 中选择简体中文，打开「扩展」。'
} finally {
    [IO.Directory]::Delete($temp,$true)
}
