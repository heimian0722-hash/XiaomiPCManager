param(
    [ValidateSet('', '1', '2', '3', '4', '5')]
    [string]$Choice = '',
    [switch]$Elevated,
    [switch]$NoPause
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$ToolsDir = $PSScriptRoot
$RootDir = Split-Path -Parent $ToolsDir
$CliExe = Join-Path $ToolsDir 'MiPCM_CLI_v2.0.9.exe'
$UnlockPs1 = Join-Path $ToolsDir 'unlock.ps1'
$OfficialZipUrl = 'https://cdn.cnbj1.fds.api.mi-img.com/website-storage/P58_P59/APP/XiaomiPCManager/XiaomiPCManager.zip'

function Pause-IfNeeded {
    if (-not $NoPause) {
        Write-Host ''
        Read-Host '按回车键退出' | Out-Null
    }
}

function Find-Installer {
    $candidates = @(Get-ChildItem -LiteralPath $RootDir -Filter 'XiaomiPCManager*.exe' -File -ErrorAction SilentlyContinue)
    if (-not $candidates) { return $null }
    $sorted = $candidates | Sort-Object {
        if ($_.Name -match '(\d+\.\d+\.\d+\.\d+)') {
            try { [version]$Matches[1] } catch { [version]'0.0.0.0' }
        } else {
            [version]'0.0.0.0'
        }
    }, LastWriteTime
    return ($sorted | Select-Object -Last 1).FullName
}

function Get-WindowsRegion {
    $val = (Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\International\Geo' -ErrorAction SilentlyContinue).Name
    if ($val) { return $val }
    return '未知'
}

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]$id
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Find-Installed60Dir {
    $base = Join-Path $env:ProgramFiles 'MI\XiaomiPCManager'
    if (-not (Test-Path -LiteralPath $base)) { return $null }
    $dirs = @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -match '^6\.' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'XiaomiPCManager.dll'))
        } |
        Sort-Object {
            try { [version]$_.Name } catch { [version]'0.0.0.0' }
        })
    if ($dirs) { return ($dirs | Select-Object -Last 1).FullName }
    return $null
}

function Set-GeoOverridePreElevation([string]$region) {
    $geoUserKey = 'HKCU:\Software\MI\micont\GeoOverride'
    New-Item -Path $geoUserKey -Force | Out-Null
    New-ItemProperty -Path $geoUserKey -Name 'Name' -Value $region -PropertyType String -Force | Out-Null
}

function Download-OfficialInstaller {
    $zipPath = Join-Path $RootDir 'XiaomiPCManager.zip'
    Write-Host ''
    Write-Host '正在从小米官方 CDN 下载最新版安装包 (约 771 MB)...' -ForegroundColor Cyan
    & curl.exe -L -f -C - -o $zipPath $OfficialZipUrl
    if ($LASTEXITCODE -ne 0) {
        throw "下载失败 (curl 退出码 $LASTEXITCODE)，请检查网络后重试，或手动把 XiaomiPCManager*.exe 放到本目录。"
    }
    Write-Host '正在解压安装包...' -ForegroundColor Cyan
    & tar.exe -xf $zipPath -C $RootDir
    if ($LASTEXITCODE -ne 0) {
        throw "解压失败 (tar 退出码 $LASTEXITCODE)。"
    }
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
    $found = Find-Installer
    if (-not $found) {
        throw '解压完成但未找到 XiaomiPCManager*.exe，请手动将官方安装包放入本目录。'
    }
    Write-Host "已就绪：$found" -ForegroundColor Green
    return $found
}

$installer = Find-Installer
$winRegion = Get-WindowsRegion

if (-not $Choice) {
    while ($true) {
        Write-Host '============================================================' -ForegroundColor Cyan
        Write-Host '        小米电脑管家 6.0 非小米电脑 一键安装与解锁工具' -ForegroundColor Cyan
        Write-Host '============================================================' -ForegroundColor Cyan
        if ($installer) {
            Write-Host "  检测到安装包 : $(Split-Path -Leaf $installer)" -ForegroundColor Green
        } else {
            Write-Host '  检测到安装包 : 未找到 (可将任意 XiaomiPCManager*.exe 放到本目录，或选 1/2 自动下载)' -ForegroundColor Yellow
        }
        Write-Host "  当前系统地区 : $winRegion"
        Write-Host ''
        Write-Host '  [1] 一键安装小米电脑管家 6.0 + 解锁机型白名单（推荐，系统地区为 CN）'
        Write-Host '  [2] 一键安装小米电脑管家 6.0 + 解锁机型白名单 + 固定互联地区为 CN（非 CN 系统地区用）'
        Write-Host '  [3] 仅打 Gosoki 补丁（管家升级新版本后重新解锁）'
        Write-Host '  [4] 查看当前安装与补丁状态'
        Write-Host '  [5] 还原原版（卸载 Gosoki 补丁）'
        Write-Host '  [0] 退出'
        Write-Host ''
        $inputChoice = (Read-Host '请输入选项编号 [0-5]').Trim()
        if ($inputChoice -eq '0') {
            return
        }
        if ($inputChoice -in @('1', '2', '3', '4', '5')) {
            $Choice = $inputChoice
            break
        }
        Write-Host '无效选项，请输入 0 到 5 之间的数字。' -ForegroundColor Yellow
        Write-Host ''
    }
}

if (-not (Test-Path -LiteralPath $UnlockPs1)) {
    Write-Host "错误：找不到 $UnlockPs1" -ForegroundColor Red
    Pause-IfNeeded
    exit 1
}

if ($Choice -eq '4') {
    & $UnlockPs1 -Action Status
    Pause-IfNeeded
    return
}

if ($Choice -eq '2' -and -not $Elevated) {
    Set-GeoOverridePreElevation 'CN'
}

if (-not (Test-IsAdmin)) {
    Write-Host '需要管理员权限，正在请求 UAC 提权...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Choice', $Choice, '-Elevated')
    if ($NoPause) { $argList += '-NoPause' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
    return
}

try {
    switch ($Choice) {
        { $_ -in @('1', '2') } {
            if (-not $installer) {
                $ans = (Read-Host '当前目录未找到 XiaomiPCManager*.exe，是否从小米官方下载 6.0.0.39 安装包？(Y/N)').Trim()
                if ($ans -match '^[Yy]$') {
                    $installer = Download-OfficialInstaller
                } else {
                    Write-Host '已取消。请将官方 XiaomiPCManager*.exe 放到本目录后重新运行。' -ForegroundColor Yellow
                    break
                }
            }

            if (-not (Test-Path -LiteralPath $CliExe)) {
                throw "找不到 $CliExe。如果被 Windows Defender 隔离，请打开「Windows 安全中心 -> 病毒和威胁防护 -> 保护历史记录」将其允许并还原后重试。"
            }

            $tmpx = Join-Path $env:LOCALAPPDATA 'Temp\Timi Personal Computing\XiaomiPCManagerTMPX'
            if (Test-Path -LiteralPath $tmpx) {
                Remove-Item -LiteralPath $tmpx -Recurse -Force -ErrorAction SilentlyContinue
            }

            Write-Host ''
            Write-Host "[1/3] 正在通过 MiPCM_CLI 启动安装包：$(Split-Path -Leaf $installer)" -ForegroundColor Cyan
            & $CliExe install --installer $installer
            if ($LASTEXITCODE -ne 0) {
                throw "MiPCM_CLI 启动失败（退出码 $LASTEXITCODE）。若触发 Windows Defender 拦截，请在「保护历史记录」中允许并还原 MiPCM_CLI_v2.0.9.exe 和 msimg32.dll 后重试。"
            }

            $procName = [IO.Path]::GetFileNameWithoutExtension($installer)
            $proc = $null
            for ($i = 0; $i -lt 30; $i++) {
                $proc = Get-Process -Name $procName -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($proc) { break }
                Start-Sleep -Milliseconds 500
            }
            if (-not $proc) {
                throw "未检测到安装程序进程 ($procName) 运行。"
            }

            Write-Host ''
            Write-Host '请在弹出的安装界面点击「立即安装」，安装完成后会自动打补丁，请勿关闭此窗口...' -ForegroundColor Green
            $proc.WaitForExit()
            Write-Host "安装程序已退出（退出码：$($proc.ExitCode)）。"

            foreach ($tempName in @('msimg32.dll', 'msimg32.dll.orig.bak')) {
                $tempFile = Join-Path $RootDir $tempName
                if (Test-Path -LiteralPath $tempFile) {
                    Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue
                }
            }

            $installedDir = Find-Installed60Dir
            if (-not $installedDir) {
                throw '未在 C:\Program Files\MI\XiaomiPCManager 下检测到 6.x 版本，安装可能已取消或未完成，已中止打补丁。'
            }

            Write-Host ''
            Write-Host "[2/3] 已检测到安装目录：$installedDir，正在应用 Gosoki 补丁..." -ForegroundColor Cyan
            if ($Choice -eq '2') {
                & $UnlockPs1 -Region CN
            } else {
                & $UnlockPs1
            }

            Write-Host ''
            Write-Host '[3/3] 最终状态校验：' -ForegroundColor Cyan
            & $UnlockPs1 -Action Status

            $running = Get-Process -Name 'XiaomiPCManager' -ErrorAction SilentlyContinue
            if (-not $running) {
                $exePath = Join-Path $installedDir 'XiaomiPCManager.exe'
                if (Test-Path -LiteralPath $exePath) {
                    Start-Process explorer.exe -ArgumentList "`"$exePath`""
                    Write-Host '已启动小米电脑管家。' -ForegroundColor Green
                }
            }
        }
        '3' {
            & $UnlockPs1
            Write-Host ''
            & $UnlockPs1 -Action Status
        }
        '5' {
            & $UnlockPs1 -Action Restore
        }
    }
} catch {
    Write-Host ''
    Write-Host "失败：$($_.Exception.Message)" -ForegroundColor Red
}

Pause-IfNeeded