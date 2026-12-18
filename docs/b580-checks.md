# B580 硬件检查：驱动、Resizable BAR 与 PCIe

[返回首页](../README.md) · [固件升级记录](firmware.md) · [驱动更新指南](b580-driver.md)

2026 年 12 月 18 日，GTi13 Ultra 更新至 GTiT206 和 Intel ME 16.1.38.2676 后，在 Windows 11 下复查了 EX 扩展坞上的 B580。

## 检查显卡驱动

~~~powershell
Get-CimInstance Win32_VideoController |
    Select-Object Name, DriverVersion, ConfigManagerErrorCode
~~~

按名称找到 B580，核对 `DriverVersion` 和 `ConfigManagerErrorCode`。状态码 0 表示 Windows 未报告设备错误。该命令不显示 ReBAR 或 PCIe 速率。

## 实测结果

| 检查项 | 实测结果 |
| --- | --- |
| B580 显示驱动 | 32.0.101.9261，Windows 设备状态码为 0 |
| Iris Xe 核显驱动 | 32.0.101.7095，Windows 设备状态码为 0 |
| Resizable BAR | 支持且已启用 |
| PCIe 链路 | 当前和最大均为 PCIe 4.0 ×8，符合 [B580 官方规格](https://www.intel.com/content/www/us/en/products/sku/241598/intel-arc-b580-graphics/specifications.html) |

ReBAR 和链路数据来自 Intel Level Zero Sysman。Windows 通用 PnP 属性在本机显示为 Gen1 ×1，与 Intel 接口读数不一致。表中采用 Intel 接口的报告值，未做吞吐量测试。

**原有死机问题是否解决仍待验证。** 固件更新后没有再次运行 Intel 完整安装器做覆盖升级，不能据此认定 BIOS 或 ME 修复了卡死问题。

## 如何理解链路读数

本机通过 Intel Level Zero Sysman 的 `zesDevicePciGetProperties` 查询最大链路规格，通过 `zesDevicePciGetState` 查询当时的协商结果，通过 `zesDevicePciGetBars` 查询 ReBAR 支持和启用状态。检查时按 PCI 总线地址区分 B580 和 Iris Xe，避免读到核显数据。

Gen4 表示 PCIe 代际，×8 表示通道数。对这张 B580，Gen4 ×8 已达到标称链路规格。一次读数无法证明持续负载下的稳定性。
