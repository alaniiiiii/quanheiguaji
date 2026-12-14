# 息屏保速 (ScreenKeepAlive)

v1.6 插电 + AP 运行时，电源键息屏 → 直接写背光节点为 0（绕开系统最低亮度 4/4095），物理屏幕纯黑且硬件 vsync 持续，虚拟屏游戏满速（CL1 11.9s vs 真息屏 13.8s）。修复 v1.5 反复唤醒（补 stay_on=3）。ADB 投屏 / AP 截图画面正常。拔电或 AP 退出自动恢复亮度。disable 文件可停用。

## 原理

真息屏时显示硬件停止输出 vsync，Unity 渲染循环失去节拍，游戏降速约 14%。本模块在【插电 + AP 运行】时把「电源键息屏」转换为「display ON + 背光 0」：

- 背光直接写 `/sys/class/backlight/panel0-backlight/brightness = 0`（绕开系统最低亮度 4）
- 面板完全不发光，物理屏幕纯黑
- 硬件 vsync 持续输出，虚拟屏游戏保持满速
- ADB 截图 / AP 的 ImageReader 抓帧不受背光影响，画面正常

## 生效范围

仅在【插电 + AP 进程 `com.azurpilot.ghio` 存在】时生效。拔电或 AP 退出后立即恢复亮度并停止干预。

## 停止

在模块目录创建 `disable` 文件，或删除本模块目录。

## 文件

| 文件 | 作用 |
| --- | --- |
| `service.sh` | 主逻辑，开机后循环检测并控制背光 |
| `system.prop` | 回退 v1.4 无效的显示层改动（恢复系统默认值） |
| `module.prop` | 模块信息 |

运行日志写在模块目录下的 `ska.log`，超过 64 KB 自动轮转为 `ska.log.old`，不会进入本仓库。
