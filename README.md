# 松一下

松一下是一个轻量、原生的 macOS 菜单栏休息提醒应用（Swift 6 + SwiftUI），覆盖 **眼睛远眺（20-20-20 / 番茄钟）**、**站立活动** 与 **打卡强提醒**。

## 核心能力

- **独立双计时节奏**：眼睛休息（20-20-20、番茄 25/5、自定义）与站立活动（4 套动作组合 + 3 档强度 + 自定义阶段）分别计时；完成站立后自动重置眼休计时，避免站立刚结束立刻补弹眼休。
- **提前预告浮窗**：休息前 10 秒（可调 5–60 秒）在右上角滑入不抢焦点的毛玻璃倒计时浮窗，方便收尾手头输入或一键推迟 5 分钟 / 跳过 / 立即开始。
- **多显示器全覆盖 + 防误触保护**：支持双屏/多屏同步遮罩（主屏交互卡片 + 副屏氛围倒计时），带柔和淡入淡出与呼吸感动画；弹窗前 2 秒自动屏蔽回车 / Esc 防止打字误关。
- **离座空闲自动感知**：无键鼠操作达到阈值（默认 5 分钟）时自动暂停计时，回到工位自动重置护眼计时（离座足够长时同步重置站立计时）。
- **休息结束轻提示音**：远眺 6 米外时无需紧盯倒计时，听见轻提示音再回到屏幕。
- **菜单栏 Popover + 快捷右键**：左键打开简洁双计时卡片与今日统计，右键快速触发常用操作，支持 5 种菜单栏显示模式（含极简图标与智能轮换）。
- **智能免打扰**：按「应用忽略 > 应用/日程自动暂停 > 手动轻打扰 / 全屏演示 / 安静时段 / 日历会议 / 轻打扰应用」自动决策，并支持 `songyixia://` 外部自动化链接。
- **定时眼保健操**：默认每天 `11:00` 与 `16:00` 提醒，内置四节穴位引导（攒竹穴 → 睛明穴 → 四白穴 → 太阳穴·刮眼眶），切节自动播放轻提示音，支持全程闭眼跟做，完成后自动重置普通护眼计时。
- **打卡强提醒**：到点弹出覆盖全屏演示的每日打卡强提醒（错过不补）。
- **本地 30 天统计与备份**：内置近 7 天柱状趋势、近 30 天悬停热力图，支持 CSV 导出与 JSON 备份/恢复。

## 构建、测试与安装

```bash
# 运行核心单元测试
scripts/test_core.sh

# 构建 outputs/EyeRest.app
scripts/build_app.sh

# 构建并覆盖安装到 /Applications/松一下.app（同时重启生效）
scripts/install_app.sh

# 打包发布 zip + sha256
scripts/package_app.sh
```

## 常用自动化链接

| 用途 | URL |
| --- | --- |
| 开启 / 关闭 / 切换轻打扰 | `songyixia://focus/on` · `off` · `toggle` |
| 暂停 30 分钟 / 今天不提醒 / 恢复 | `songyixia://pause/30m` · `today` · `songyixia://resume` |
| 立即眼睛休息 / 立即站立 / 眼保健操 | `songyixia://rest/eye` · `songyixia://rest/stand` · `songyixia://exercise` |
| 预览打卡页 | `songyixia://checkin` |
| 打开设置指定页 | `songyixia://settings/eye` · `stand` · `display` · `automation` · `stats` |
| 应急关闭所有浮层 | `songyixia://emergency` |

## 项目结构

```text
Sources/
  EyeRestCore/      # 纯逻辑核心：模型、UserDefaults 合约、统计与备份、自动化策略、主题
  EyeRest/          # 运行时与界面：AppEngine、CalendarMonitor、OverlayCoordinator、SwiftUI Views
Tests/
  EyeRestCoreTests/ # 核心单元测试
scripts/            # 构建、测试、安装、打包与图标生成脚本
```

版本变更详见 [CHANGELOG.md](CHANGELOG.md)。
