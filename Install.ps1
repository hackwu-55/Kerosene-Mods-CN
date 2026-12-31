#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string[]] $Mods,
    [ValidateSet('All','NoFilter','EnhancedGore','GunFu')]
    [string] $Mod = 'All'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$selected = if ($Mod -eq 'All') { 'NoFilter','EnhancedGore','GunFu' } else { $Mod }
$locale = 'Kerosene\locales\zh-CN.ini'

function ResolveFolder([string] $Path, [switch] $RequireKerosene) {
    $path = [Environment]::ExpandEnvironmentVariables($Path.Trim().Trim('"', "'"))
    if (!$path) { throw '请输入目录或 Kerosene.asi 的路径。' }
    if ($path -match '^[a-z]:$') { $path += '\' }
    $item = Get-Item -LiteralPath $path -Force -ErrorAction Stop
    if ($item -is [IO.FileInfo] -and $item.Name -eq 'Kerosene.asi') {
        $item = $item.Directory
    }
    if ($item -isnot [IO.DirectoryInfo]) { throw "请选择文件夹或 Kerosene.asi 文件。收到 $path" }
    if ($RequireKerosene -and ![IO.File]::Exists([IO.Path]::Combine($item.FullName, 'Kerosene.asi'))) {
        throw "未找到 $($item.FullName)\Kerosene.asi。可用 S 搜索子目录。"
    }
    if ($item.Parent) { return $item.FullName.TrimEnd('\') }
    return $item.FullName
}

function FindKerosene([IO.DirectoryInfo] $Folder, $Found, [switch] $Quick) {
    $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $pending.Push($Folder)
    $progress = [Diagnostics.Stopwatch]::StartNew()
    $skipped = 0
    while ($pending.Count) {
        $current = $pending.Pop()
        if ($progress.Elapsed.TotalSeconds -ge 3) {
            Write-Host "正在搜索 $($current.FullName)  已找到 $($Found.Count) 处"
            $progress.Restart()
        }
        if ([IO.File]::Exists([IO.Path]::Combine($current.FullName, 'Kerosene.asi'))) {
            $Found[$current.FullName] = $true
        }
        # 快速查找只展开起点和它的直接子目录，最多检查两层。
        if ($Quick -and $current.FullName -ne $Folder.FullName -and $current.Parent.FullName -ne $Folder.FullName) {
            continue
        }
        try { $children = $current.GetDirectories() }
        catch [UnauthorizedAccessException] { $skipped++; continue }
        catch [IO.IOException] { $skipped++; continue }
        foreach ($child in $children) {
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($child.Name -in @('Kerosene-Mods-CN-Backup', '$RECYCLE.BIN', 'System Volume Information', '.git')) { continue }
            if ($Quick -and $child.Name -in @('Temp', 'Packages', 'Cache')) { continue }
            $pending.Push($child)
        }
    }
    if ($skipped) { Write-Host "已跳过 $skipped 个无法读取的目录。" }
}

function ReadPathChoice([string] $Prompt) {
    if (![Console]::IsInputRedirected) { return (Read-Host $Prompt).Trim() }
    Write-Host "$Prompt > " -NoNewline
    $answer = [Console]::ReadLine()
    if ($null -eq $answer) { return 'Q' }
    return $answer.Trim()
}

function SelectFolders {
    $found = [ordered]@{}
    Write-Host '正在快速查找 Kerosene.asi …'
    foreach ($root in @($env:LOCALAPPDATA, $env:APPDATA, $env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if ($root -and [IO.Directory]::Exists($root)) {
            FindKerosene ([IO.DirectoryInfo]::new($root)) $found -Quick
        }
    }
    while ($true) {
        $paths = @($found.Keys)
        Write-Host ''
        if ($paths.Count) {
            Write-Host '请选择要安装到的 Kerosene 目录'
            for ($i = 0; $i -lt $paths.Count; $i++) {
                Write-Host "[$($i+1)] $($paths[$i])"
            }
            Write-Host '输入编号并回车。多选示例 1,3   [A] 安装到以上全部目录'
        } else {
            Write-Host '暂未找到 Kerosene.asi，可搜索游戏库或手动添加。'
        }
        Write-Host '[S] 搜索指定目录或盘符   [M] 输入路径   [F] 浏览文件   [Q] 退出'
        $answer = ReadPathChoice '请选择'
        if (!$answer) { continue }
        if ($answer -eq 'Q') { return }
        if ($answer -in @('M','S','F')) {
            try {
                if ($answer -eq 'F') {
                    Add-Type -AssemblyName System.Windows.Forms
                    $dialog = [Windows.Forms.OpenFileDialog]::new()
                    try {
                        $dialog.Title = '选择要添加的 Kerosene.asi'
                        $dialog.Filter = 'Kerosene.asi|Kerosene.asi'
                        if ($dialog.ShowDialog() -ne 'OK') { continue }
                        $path = $dialog.FileName
                    } finally { $dialog.Dispose() }
                } elseif ($answer -eq 'S') {
                    $path = ReadPathChoice '输入搜索起点（如 D:\Games 或 D:\），回车返回'
                } else {
                    $path = ReadPathChoice '粘贴或拖入目录、Kerosene.asi 文件，回车返回'
                }
                if (!$path) { continue }
                if ($answer -eq 'S') {
                    $root = ResolveFolder $path
                    Write-Host "正在搜索 $root 及其子目录 …"
                    $before = $found.Count
                    FindKerosene ([IO.DirectoryInfo]::new($root)) $found
                    Write-Host "本次新增 $($found.Count - $before) 处。"
                } else {
                    $folder = ResolveFolder $path -RequireKerosene
                    $found[$folder] = $true
                    Write-Host "列表已包含 $folder"
                }
            } catch { Write-Host $_.Exception.Message -ForegroundColor Yellow }
            continue
        }
        if ($answer -eq 'A' -and $paths.Count) { return $paths }
        $indices = $answer -split '[,，\s]+'
        $chosen = [ordered]@{}
        foreach ($number in $indices) {
            $index = 0
            if (![int]::TryParse($number, [ref]$index) -or $index -lt 1 -or $index -gt $paths.Count) {
                $chosen.Clear()
                break
            }
            $chosen[$paths[$index - 1]] = $true
        }
        if ($chosen.Count) { return $chosen.Keys }
        Write-Host '选择无效，请按列表中的编号或字母重新输入。' -ForegroundColor Yellow
    }
}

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
    if ((FileHash $original) -eq $Info.originalSHA256) { return $original }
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
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $original, $true)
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
    $stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8)
    $parent = [IO.Directory]::GetParent($Mods)
    $baseDir = if ($parent) { $parent.FullName } else { $Mods }
    $backup = Join-Path $baseDir "Kerosene-Mods-CN-Backup\$stamp"
    [IO.Directory]::CreateDirectory($backup) | Out-Null
    [IO.File]::WriteAllText((Join-Path $backup 'target.txt'), $Mods, $utf8)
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

function InstallFolder([string] $Mods) {
    $changes = [ordered]@{}
    if ('GunFu' -in $selected -and (Test-Path -LiteralPath "$Mods\GunFuBeta.asi")) {
        throw '请先移出 GunFuBeta.asi，避免重复加载。'
    }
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
}

$targets = $Mods
if (!$PSBoundParameters.ContainsKey('Mods')) {
    $targets = @(SelectFolders)
    if (!$targets.Count) { return }
}
$processed = @{}
$failures = [Collections.Generic.List[string]]::new()
$success = 0
$temp = Join-Path ([IO.Path]::GetTempPath()) ("Kerosene-CN-" + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temp) | Out-Null
try {
    foreach ($path in $targets) {
        try {
            $folder = ResolveFolder $path -RequireKerosene
            if ($processed.ContainsKey($folder)) { continue }
            $processed[$folder] = $true
            Write-Host "目标目录 $folder"
            InstallFolder $folder
            $success++
        } catch {
            $failures.Add($path)
            Write-Host "安装失败 [$path] $($_.Exception.Message)" -ForegroundColor Red
        }
    }
} finally {
    [IO.Directory]::Delete($temp,$true)
}
Write-Host "成功 $success 处，失败 $($failures.Count) 处。"
if ($success) { Write-Host '请在 Kerosene 中选择简体中文，打开「扩展」。' }
if ($failures.Count) {
    foreach ($path in $failures) { Write-Host "未完成 $path" -ForegroundColor Yellow }
    exit 1
}
