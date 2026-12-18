# 零刻 GTi13 Ultra 折腾指南

记录一台零刻 GTi13 Ultra 在 Windows 11 下使用 EX 显卡扩展坞和 Intel Arc B580 的实际经历。这里有日常更新驱动的脚本、黑屏死机的排查过程，以及两次固件升级后的硬件读数。

## 按问题查找

| 我想做什么 | 从这里开始 |
| --- | --- |
| 不卸载旧驱动，直接更新 B580 | [驱动更新指南](docs/b580-driver.md) · [获取 Update-B580.cmd](Update-B580.cmd) |
| 排查安装驱动时的黑屏和整机卡死 | [EX 扩展坞与 PCIe 设备日志](docs/ex-dock-freeze.md) |
| 了解 T201 直升 T206 的过程，以及为什么单独更新了 ME | [BIOS 与 Intel ME 升级记录](docs/firmware.md) |
| 核对显卡驱动、Resizable BAR 和 PCIe 速率 | [B580 硬件检查](docs/b580-checks.md) |

## 只想更新显卡驱动？

在 Intel 驱动程序和支持助理中下载驱动包，先不要点击安装。将下载的 EXE 拖到 `Update-B580.cmd` 上，或双击脚本自动查找。首次使用请先看[运行条件和注意事项](docs/b580-driver.md)。

**更新驱动无需先刷 BIOS。** 这台机器在 GTiT201 下就已通过 PnPUtil 完成升级。后来更新了 BIOS 和 ME，尚未复测 Intel 完整安装器是否仍会卡死。

## 测试环境

2026 年 12 月 18 日记录。版本号仅代表这次实测。

| 项目 | 配置 |
| --- | --- |
| 主机 | 零刻 GTi13 Ultra · Core i9-13900HK · Iris Xe |
| 独显 | EX 扩展坞 · Intel Arc B580 · PCIe 4.0 ×8 |
| 显示驱动 | 32.0.101.9150 → 32.0.101.9261 |
| 主机固件 | BIOS GTiT201 → GTiT206 · Intel ME 16.1.25.2101 → 16.1.38.2676 |
