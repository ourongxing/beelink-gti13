# GTi13 Ultra 的 BIOS 与 Intel ME 升级记录

[返回首页](../README.md) · [升级后的 B580 检查](b580-checks.md)

2026 年 12 月 18 日，零刻 GTi13 Ultra（i9-13900HK + EX 扩展坞 + Arc B580）在 **GTiT201 下就已通过 PnPUtil 成功更新显卡驱动**。为排查 PCIe 兼容性，随后又单独更新了主机固件。使用本仓库的脚本无需先升级固件，脚本本身也不会刷写 BIOS 或 Intel ME。

> **适用范围**：以上顺序仅在这台机器上验证过。其他主板批次能否直升、是否需要单独更新 ME，请先向[零刻技术支持](https://bbs.bee-link.com/d/12295-gti13-freezes-with-an-external-gpu-which-bios-should-i-upgrade-to)核对。两个脚本取得管理员权限后只倒计时 3 秒就开始写入，请勿双击试运行。

## 两次重启后的版本记录

从[零刻官方 GTi13 BIOS 目录](https://dr.bee-link.cn/?dir=uploads%2FGTI%2FGTi13%2FBIOS%2F)获取并解压 `GTiT206_rom.tar`。包内两个 Windows 脚本同名，分别位于不同目录。下表记录本机实际操作顺序。

| 阶段 | 使用的脚本（相对解压目录） | BIOS | Intel ME 固件 |
| --- | --- | --- | --- |
| 升级前 | — | GTiT201（2025-02-20） | 16.1.25.2101 |
| 更新 BIOS，第一次重启 | `BIOS\BIOS_WinFlash.bat` | GTiT206（2026-03-31） | 16.1.25.2101 |
| 单独更新 Intel ME，第二次重启 | `intel_ME\BIOS_WinFlash.bat` | GTiT206（2026-03-31） | 16.1.38.2676 |

这台机器从 T201 直接升到了 T206，未经过 T204。第一次重启后 ME 版本保持不变，第二次重启后才与包内版本一致。两个批处理都会在刷写工具结束后显示 `Programming Ended`，即使工具报错也可能出现这行提示，因此每次重启后都重新读取了版本。

## 重启后核对版本

~~~powershell
Get-CimInstance Win32_BIOS | Select-Object SMBIOSBIOSVersion, ReleaseDate
Get-CimInstance -Namespace root\Intel_ME -ClassName ME_System | Select-Object FwVersion
~~~

第二条命令依赖本机提供的 Intel ME WMI 接口。如果系统找不到该命名空间或类，不能据此判断刷写失败。设备管理器中的 MEI 驱动版本也不能代替 ME 固件版本。

两次重启后均能进入 Windows。关于显卡链路是否降速，见 [ReBAR 与 PCIe 读数](b580-checks.md)。
