# 全黑挂机防烧 (quanheiguaji)

插线后自动屏幕全黑，可以省电和防止烧屏，拔线后自动恢复，但 ADB 投屏不受影响。

## 原理

display 保持 ON + 背光写 `0`，物理屏幕纯黑不发光，但硬件 vsync 持续输出，游戏与自动化脚本保持满速，ADB 截图、scrcpy 投屏画面完全正常。

这与真息屏不同：真息屏会停掉显示输出，渲染循环失去节拍，游戏会掉速。

## 触发条件

只要插电就黑屏，拔电即恢复，不判断任何应用是否运行。

## 行为

| 状态 | 动作 |
| --- | --- |
| 插电 | 设 `stay_on_while_plugged_in=3` 保持 display 常亮，背光写 `0`，屏幕纯黑 |
| 拔电 | 背光恢复 `4`，亮度恢复，`stay_on_while_plugged_in=0` |

## 注意事项

- 开机后会把自动亮度关闭（`screen_brightness_mode 0`），避免系统把面板重新调亮
- 背光节点为 `/sys/class/backlight/panel0-backlight/brightness`，不同机型路径可能不同
- 运行日志写模块目录下的 `ska.log`，超过 64 KB 自动轮转为 `ska.log.old`，不进入本仓库

## 停止

在模块目录创建 `disable` 文件，脚本会恢复亮度并停止干预；或直接删除模块目录。

## 文件

| 文件 | 作用 |
| --- | --- |
| `service.sh` | 主逻辑，开机后循环检测插电状态并控制背光 |
| `system.prop` | 回显系统默认的显示层属性 |
| `module.prop` | 模块信息 |
| `META-INF/` | 标准 Magisk 安装器，供 Magisk / KernelSU / APatch 刷入 |
