# 不卸载旧驱动，更新 Intel Arc B580

[返回首页](../README.md) · [查看脚本](../Update-B580.cmd) · [安装卡死的排查记录](ex-dock-freeze.md)

脚本从 Intel 官方包中提取显示驱动，交给 Windows 自带的 PnPUtil 更新。无需先升级 BIOS 或 Intel ME。

## 运行前

适用于 Windows 11 和单张 Intel Arc B580（PCI 设备 ID 8086:E20B）。需要 Windows PowerShell、系统自带的 tar.exe 和 curl.exe，以及管理员授权。无需预装 Bandizip。请先保存工作，预留数 GB 临时空间。更新期间可能短暂黑屏，无法保证所有机器都能避免死机。

## 下载与运行

1. 下载仓库中的 [Update-B580.cmd](../Update-B580.cmd)（在文件页选择 Download raw file）。
2. 在英特尔驱动程序和支持助理（DSA）中下载 Arc 驱动。下载完毕后，**不要在助理中点击安装**。
3. 双击脚本。也可以把指定的 Intel 驱动 EXE 拖到脚本上。
4. 检查窗口显示的包路径和版本。如果系统弹出 UAC，允许 PnPUtil 执行。按窗口提示确认结果，必要时手动重启。

## 查看结果

~~~powershell
Get-CimInstance Win32_VideoController |
    Select-Object Name, DriverVersion, ConfigManagerErrorCode
~~~

查看 B580 的版本号和设备状态码（正常为 0）。测试时 Windows 已运行 9261，DSA 仍显示 9150。重新扫描后显示恢复正常。遇到这种情况先核对系统版本，避免重复运行完整安装器。

- **版本相同或更旧**：脚本会跳过安装。若选错了包，直接把目标 EXE 拖到脚本上。
- **返回 3010**：保存工作，手动重启，再检查驱动版本。
- **解压失败**：先看下方的备用解压方式。签名或设备匹配检查失败时，请重新核对官方包，勿绕过校验。
- **安装失败**：查看 [Windows 和 Intel 安装日志](ex-dock-freeze.md#如何对照日志)。

## 脚本如何选择和安装驱动

脚本搜索自身目录、Windows 下载文件夹、用户主目录下的 Downloads 和 Intel DSA 下载缓存。自动模式按文件名中的 101.x 版本号选择最高的 `gfx_win_*.exe`。拖放可绕过文件名筛选。

脚本验证 Intel 安装包签名、驱动目录签名和设备匹配项，从 INF 读取实际版本。相同或更旧时直接跳过。新版执行的命令如下。

~~~powershell
pnputil.exe /add-driver "<解压目录>\Graphics\iigd_dch_d.inf" /install
~~~

脚本不执行 Intel 安装器，不自动重启。退出时清理本次解压目录。它没有修改 INF，也没有禁用签名检查。主 INF 仍引用其他 INF，Windows 可能同时安装匹配的音频等关联组件。此方法不保证更新完整的软件套件或固件。

## 解压方式

脚本先尝试 Windows 自带的 tar。若无法解压，再依次查找默认安装目录（%ProgramFiles%）中的 7-Zip、WinRAR（UnRAR.exe）和 Bandizip（bc.exe）。某个工具失败后会换用新的临时目录，避免混用不同工具提取的文件。

如果本机工具都不可用或解压失败，脚本会通过 HTTPS 从 [7-Zip 官方 GitHub 发布页](https://github.com/ip7z/7zip/releases/tag/26.06) 下载 7z2606-x64.exe，核对脚本中固定的 SHA-256，再用系统 tar 提取 7z.exe 和 7z.dll。不会运行下载的安装程序。校验失败时立即停止。临时工具和驱动文件在脚本退出时一并清理。

离线使用时，建议提前将 [7-Zip](https://www.7-zip.org/) 安装到默认目录。如果看到 tar 报错，请等待后续解压结果。

## 验证范围

手动运行相同的 PnPUtil 命令完成了 9150 → 9261。脚本已验证 9261 同版跳过、8531 旧版跳过、6559 原生解压和 8531 便携版 7-Zip 解压。脚本自动安装更高版本的分支仍待实测。

参考 [Microsoft PnPUtil](https://learn.microsoft.com/windows-hardware/drivers/devtest/pnputil-command-syntax) 和 [INF CopyINF](https://learn.microsoft.com/windows-hardware/drivers/install/inf-copyinf-directive)。
