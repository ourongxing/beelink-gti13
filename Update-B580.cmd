@echo off
setlocal DisableDelayedExpansion
set PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules
set "B580_SELF=%~f0"
set "B580_FILE=%~1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$src=[IO.File]::ReadAllText($env:B580_SELF); & ([scriptblock]::Create($src.Substring($src.LastIndexOf('# PowerShell body'))))"
set "rc=%errorlevel%"
pause
exit /b %rc%
# PowerShell body
$ErrorActionPreference='Stop'
$work=$null
function Read-B580 {
    $gpu=@(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match '\bB580\b' -and $_.PNPDeviceID -like 'PCI\VEN_8086&DEV_E20B*' })
    if ($gpu.Count -ne 1) { throw '未找到唯一的 Intel Arc B580，已停止。' }
    return $gpu[0]
}
try {
    $gpu=Read-B580
    $current=[version]$gpu.DriverVersion
    Write-Host "Intel Arc B580    当前驱动 $current"
    $bc="$env:ProgramFiles\Bandizip\bc.exe"
    if (!(Test-Path -LiteralPath $bc)) { throw "找不到 Bandizip 命令行工具 $bc" }
    if ($env:B580_FILE) {
        $file=Get-Item -LiteralPath $env:B580_FILE
    } else {
        $downloads=(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
        if (!$downloads) { $downloads="$HOME\Downloads" }
        $dirs=@((Split-Path -LiteralPath $env:B580_SELF), [Environment]::ExpandEnvironmentVariables($downloads), "$HOME\Downloads", "$env:ProgramData\Intel\DSA\Downloads") | Select-Object -Unique
        $file=Get-ChildItem -LiteralPath $dirs -Filter 'gfx_win_*.exe' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^gfx_win_(?:32\.0\.)?101\.\d+' } |
            Sort-Object { [int]([regex]::Match($_.Name,'101\.(\d+)').Groups[1].Value) },LastWriteTime -Descending |
            Select-Object -First 1
    }
    if (!$file -or $file.Extension -ne '.exe') { throw '找不到驱动包，请把 Intel 驱动 EXE 拖到此脚本上。' }
    Write-Host "正在验证 $($file.FullName)"
    $sig=Get-AuthenticodeSignature -LiteralPath $file.FullName
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch '^CN=Intel Corporation,') { throw '安装包未通过 Intel 签名验证。' }
    $path=Join-Path ([IO.Path]::GetTempPath()) ('B580-'+[guid]::NewGuid().ToString('N'))
    $work=(New-Item -ItemType Directory -Path $path).FullName
    Write-Host '正在解压 Graphics，请稍候...'
    & $bc x "-o:$work" $file.FullName 'Graphics\*'
    if ($LASTEXITCODE -ne 0) { throw "解压失败，Bandizip 返回 $LASTEXITCODE" }
    $inf=Join-Path $work 'Graphics\iigd_dch_d.inf'
    $data=Get-Content -LiteralPath $inf -Raw
    $subsys=[regex]::Match($gpu.PNPDeviceID,'(?i)SUBSYS_[0-9a-f]{8}').Value
    if ($data -notmatch '(?im)^Class\s*=\s*Display\s*$' -or $data -notmatch "(?im)^[^;\r\n]+,\s*PCI\\VEN_8086&DEV_E20B(?:&$subsys)?\s*$") { throw '显示驱动与本机 B580 不匹配。' }
    if ($data -notmatch '(?im)^CatalogFile\s*=\s*([\w.-]+\.cat)\s*$') { throw '未找到驱动签名目录。' }
    $cat=Join-Path (Split-Path -LiteralPath $inf) $Matches[1]
    if ((Get-AuthenticodeSignature -LiteralPath $cat).Status -ne 'Valid') { throw '驱动目录签名无效。' }
    if ($data -notmatch '(?im)^DriverVer\s*=[^,\r\n]+,\s*(\d+\.\d+\.\d+\.\d+)\s*$') { throw '无法读取驱动版本。' }
    $new=[version]$Matches[1]
    Write-Host "安装包驱动 $new"
    if ($new -le $current) {
        Write-Host '版本相同或更旧，已跳过安装。' -ForegroundColor Green
    } else {
        Write-Host '正在更新，屏幕可能短暂变黑。请勿关机。'
        $proc=Start-Process -FilePath "$env:SystemRoot\System32\pnputil.exe" -ArgumentList ('/add-driver "'+$inf+'" /install') -Verb RunAs -PassThru -Wait
        if ($proc.ExitCode -notin 0,3010) { throw "PnPUtil 返回 $($proc.ExitCode)，请查看 C:\Windows\INF\setupapi.dev.log" }
        if ($proc.ExitCode -eq 3010) { Write-Warning '安装程序要求重启，请保存工作后手动重启。' }
        else {
            Start-Sleep -Seconds 3
            $after=Read-B580
            if ([version]$after.DriverVersion -lt $new -or $after.ConfigManagerErrorCode -ne 0) { throw "尚未确认新版生效，当前版本 $($after.DriverVersion)，设备代码 $($after.ConfigManagerErrorCode)。请重启后复查。" }
            Write-Host "更新成功，B580 当前驱动 $($after.DriverVersion)" -ForegroundColor Green
        }
    }
} catch {
    Write-Host "操作未完成：$($_.Exception.Message)" -ForegroundColor Red
    exit 1
} finally {
    if ($work -and $work -eq [IO.Path]::GetFullPath($path) -and (Split-Path $work -Leaf) -match '^B580-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction Continue
    }
}
exit 0