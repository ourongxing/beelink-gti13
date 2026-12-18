# 零刻 GTi13 Ultra 折腾指南

这台 GTi13 Ultra 搭载 i9-13900HK，通过零刻 EX 扩展坞连接 Intel Arc B580。这里记录了显卡驱动覆盖安装时的死机排查、可复用的更新脚本，以及 BIOS 和 Intel ME 分两次升级后的实测结果。

- [下载 B580 驱动更新脚本](Update-B580.cmd) · [使用方法](#使用方法)
- [查看 EX 扩展坞与显卡驱动的排查记录](#为什么采用这个方法)
- [查看 BIOS 和 Intel ME 升级过程](#两次重启后的版本记录) · [升级后复查 B580](#升级后复查-b580)

## Intel Arc B580 驱动更新脚本

在零刻 GTi + EX 显卡扩展坞上，Intel 安装器多次在覆盖更新 B580 驱动时导致整机无响应。这个 Windows 脚本从 Intel 官方安装包中解压显示驱动，交给系统自带的 PnPUtil 更新。无需先卸载旧驱动。

## 使用方法

适用于 Windows 11 和单张 Intel Arc B580（PCI 设备 ID 8086:E20B）。需要 Windows PowerShell、系统自带的 tar.exe 和 curl.exe，以及管理员授权。无需预装 Bandizip。请先保存工作，预留数 GB 临时空间。更新期间可能短暂黑屏，无法保证所有机器都能避免死机。

1. 下载仓库中的 [Update-B580.cmd](Update-B580.cmd)（在文件页选择 Download raw file）。
2. 在英特尔驱动程序和支持助理（DSA）中下载 Arc 驱动。下载完毕后，**不要在助理中点击安装**。
3. 双击脚本。也可以把指定的 Intel 驱动 EXE 拖到脚本上。
4. 检查窗口显示的包路径和版本。如果系统弹出 UAC，允许 PnPUtil 执行。按窗口提示确认结果，必要时手动重启。

脚本搜索自身目录、Windows 下载文件夹、用户主目录下的 Downloads 和 Intel DSA 下载缓存。自动模式按文件名中的 101.x 版本号选择最高的 gfx_win_*.exe。拖放可绕过文件名筛选。

脚本验证 Intel 安装包签名、驱动目录签名和设备匹配项，从 INF 读取实际版本。相同或更旧时直接跳过。新版执行的命令如下。

~~~powershell
pnputil.exe /add-driver "<解压目录>\Graphics\iigd_dch_d.inf" /install
~~~

脚本不执行 Intel 安装器，不自动重启。退出时清理本次解压目录。它没有修改 INF，也没有禁用签名检查。主 INF 仍引用其他 INF，Windows 可能同时安装匹配的音频等关联组件。此方法不保证更新完整的软件套件或固件。

## 解压方式

脚本先尝试 Windows 自带的 tar。若无法解压，再依次查找默认安装目录（%ProgramFiles%）中的 7-Zip、WinRAR（UnRAR.exe）和 Bandizip（bc.exe）。某个工具失败后会换用新的临时目录，避免混用不同工具提取的文件。

如果本机工具都不可用或解压失败，脚本会通过 HTTPS 从 [7-Zip 官方 GitHub 发布页](https://github.com/ip7z/7zip/releases/tag/26.06) 下载 7z2606-x64.exe，核对脚本中固定的 SHA-256，再用系统 tar 提取 7z.exe 和 7z.dll。不会运行下载的安装程序。校验失败时立即停止。临时工具和驱动文件在脚本退出时一并清理。

离线使用时，建议提前将 [7-Zip](https://www.7-zip.org/) 安装到默认目录。如果看到 tar 报错，请等待后续解压结果。

## 为什么采用这个方法

测试机为零刻 GTi（i9-13900HK）搭配 EX 扩展坞、Arc B580 和 Iris Xe 核显。过去覆盖更新会黑屏、整机无响应，需要强制重启。先卸载驱动再装通常能成功。

- 10 月 14 日三次、12 月 18 日一次，Windows 设备安装日志都在更新 B580 上游的 PCI Express Upstream Switch Port（8086:E2FF）时中断。下一段记录直接进入系统启动。
- 12 月 18 日的 Intel 日志显示，安装器对 memcntrl.inf 使用了 DIIRFLAG_FORCE_INF。当时系统已有的桥接驱动和 9261 包中的文件均为 1.1.1.1，SHA-256 完全一致。
- 据此怀疑，强制重装相同的 PCIe 桥接驱动触发了卡死。现有证据无法单独归因于显卡、扩展坞、BIOS 或安装器，也不能推断所有 B580 都有相同问题。

手动运行上面的 PnPUtil 命令后，B580 从 32.0.101.9150 升至 32.0.101.9261，设备状态正常，未卸载、未死机。桥接驱动仍为 1.1.1.1，核显仍为 32.0.101.7095。随后将流程封装为脚本，用 9261 和 8531 验证了同版及旧版跳过逻辑。脚本的新版安装分支尚待下一次升级验证。

## 如何确认更新成功

~~~powershell
Get-CimInstance Win32_VideoController |
    Select-Object Name, DriverVersion, ConfigManagerErrorCode
~~~

查看 B580 的版本号和设备状态码（正常为 0）。测试时 Windows 已运行 9261，DSA 仍显示 9150。重新扫描后显示恢复正常。遇到这种情况先核对系统版本，避免重复运行完整安装器。

若解压或校验失败，请检查 Bandizip、官方安装包及其目录结构。若安装失败，请查看 Windows 的 C:\Windows\INF\setupapi.dev.log 和 Intel 的 C:\ProgramData\Intel\GFXInstaller\Installer 日志。对外分享前请去除用户名、设备序列号等信息。

参考 [Microsoft PnPUtil](https://learn.microsoft.com/windows-hardware/drivers/devtest/pnputil-command-syntax) 和 [INF CopyINF](https://learn.microsoft.com/windows-hardware/drivers/install/inf-copyinf-directive)。

## 后续实测：GTi13 Ultra 的 BIOS 与 Intel ME 升级

2026 年 12 月 18 日，零刻 GTi13 Ultra（i9-13900HK + EX 扩展坞 + Arc B580）在 **GTiT201 下就已通过 PnPUtil 成功更新显卡驱动**。为排查 PCIe 兼容性，随后又单独更新了主机固件。使用本仓库的脚本无需先升级固件，脚本本身也不会刷写 BIOS 或 Intel ME。

### 两次重启后的版本记录

从[零刻官方 GTi13 BIOS 目录](https://dr.bee-link.cn/?dir=uploads%2FGTI%2FGTi13%2FBIOS%2F)获取并解压 `GTiT206_rom.tar`。包内两个 Windows 脚本同名，分别位于不同目录。下表记录本机实际操作顺序。

| 阶段 | 使用的脚本（相对解压目录） | BIOS | Intel ME 固件 |
| --- | --- | --- | --- |
| 升级前 | — | GTiT201（2025-02-20） | 16.1.25.2101 |
| 更新 BIOS，第一次重启 | `BIOS\BIOS_WinFlash.bat` | GTiT206（2026-03-31） | 16.1.25.2101 |
| 单独更新 Intel ME，第二次重启 | `intel_ME\BIOS_WinFlash.bat` | GTiT206（2026-03-31） | 16.1.38.2676 |

这台机器从 T201 直接升到了 T206，未经过 T204。第一次重启后 ME 版本保持不变，第二次重启后才与包内版本一致。两个批处理都会在刷写工具结束后显示 `Programming Ended`，即使工具报错也可能出现这行提示，因此每次重启后都重新读取了版本。

~~~powershell
Get-CimInstance Win32_BIOS | Select-Object SMBIOSBIOSVersion, ReleaseDate
Get-CimInstance -Namespace root\Intel_ME -ClassName ME_System | Select-Object FwVersion
~~~

第二条命令依赖本机提供的 Intel ME WMI 接口。如果系统找不到该命名空间或类，不能据此判断刷写失败。设备管理器中的 MEI 驱动版本也不能代替 ME 固件版本。

> **适用范围**：以上顺序仅在这台机器上验证过。其他主板批次能否直升、是否需要单独更新 ME，请先向[零刻技术支持](https://bbs.bee-link.com/d/12295-gti13-freezes-with-an-external-gpu-which-bios-should-i-upgrade-to)核对。两个脚本取得管理员权限后只倒计时 3 秒就开始写入，请勿双击试运行。

### 升级后复查 B580

| 检查项 | 实测结果 |
| --- | --- |
| B580 显示驱动 | 32.0.101.9261，Windows 设备状态码为 0 |
| Iris Xe 核显驱动 | 32.0.101.7095，Windows 设备状态码为 0 |
| Resizable BAR | 支持且已启用 |
| PCIe 链路 | 当前和最大均为 PCIe 4.0 ×8，符合 [B580 官方规格](https://www.intel.com/content/www/us/en/products/sku/241598/intel-arc-b580-graphics/specifications.html) |

ReBAR 和链路数据来自 Intel Level Zero Sysman。Windows 通用 PnP 属性在本机显示为 Gen1 ×1，与 Intel 接口读数不一致。表中采用 Intel 接口的报告值，未做吞吐量测试。

**原有死机问题是否解决仍待验证。** 固件更新后没有再次运行 Intel 完整安装器做覆盖升级，不能据此认定 BIOS 或 ME 修复了卡死问题。
