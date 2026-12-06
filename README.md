# Hell Card QOL

HELLCARD 的本地易用性模组，适用于 Windows Steam 正式版 **1.1.260204**。启动器会校验原版游戏文件，再在游戏安装目录生成 `HELLCARD_QOL.exe` 和配套资源。Steam 库里的原版仍可照常启动。

## 功能

- **多屏全屏**　把游戏窗口移到目标屏幕再选全屏，副屏会使用无边框全屏。窗口横跨两屏时，以占用面积较大的屏幕为准。正常退出时会记住全屏使用的显示器，下次启动直接在该屏全屏。以窗口模式退出会清除这条记录。如果显示器已断开，启动时使用游戏默认设置。
- **战场镜头**：滚轮向下拉远、向上拉近，最远可拉远 5 格。按空格以当前倍率回到角色位置，按 Home 恢复原版倍率。
- **悬停信息**　战斗中，光标移到角色或怪物身上，就会立即显示该目标的原版信息。
- **战场描边**　按住 Alt 可临时显示所有角色和怪物的原版悬停描边。按一次 Alt＋Shift 固定显示，再按一次关闭。这个开关同时控制角色和怪物，设置会保存在模组存档目录，下次启动时继续生效。
- **战场信号**：可以手动连续发送战场标记，取消了本地发送次数耗尽后的等待。

- **苦痛模式**：初始可选苦痛等级上限为 6，已有模组存档保留更高进度。首次初始化时随机发放 6 个尚未解锁的苦痛选项，剩余不足 6 个时全部发放。已有模组存档低于 6 级时补到 6 级，并按需补足选项点数。成功通关苦痛模式时，上限再提高 6 级，直至游戏上限。
- **苦痛随机奖励**：结算触发随机苦痛奖励时，从符合条件且尚未解锁的选项中随机获取最多 6 个，每个选项只抽取一次。剩余候选不足 6 个时全部获得。
- **角色内容解锁**：用于解锁卡牌和遗物的结算经验为原版的 6 倍。
- **出牌提示**：可打出的牌沿用原版蓝光，无法打出的牌显示红光。资源不足时，对应的费用数字变红，例如螺丝不足时标红螺丝数字。
- **条件金光**　在战斗中拿起「魔法飞弹」「彩纸袋」等带击杀条件的牌，瞄准原版伤害预览判定足以击杀的怪物，卡牌边缘会变为金色。范围牌的预览中有一个符合条件的目标即可触发。「蝙蝠飞弹」只对非召唤怪物提示。部分以目标存活或持有格挡为条件的牌也有对应提示。
- **拿起和回弹**：无法打出的牌也可以按住左键拖动，或单击一下拿起。卡牌使用原版拿牌倍率并跟随鼠标，达到原版开始选目标的边界时弹回手牌。
- **角色语音**：牌弹回时，通过游戏内置的快捷语音提示。法力不足时说「我需要法力！」，其他原因随机使用「我的锅！」「等下！」或「没牌可打了」。

## 启动与更新

1. 确认 Windows 上已通过 Steam 安装支持的 HELLCARD 版本，并退出正在运行的游戏。
2. 双击 `Hell Card QOL.exe`。启动器会自动查找 Steam 游戏目录，生成并启动模组版。
3. 以后继续通过该启动器进入模组版。更新时，退出游戏后运行新版启动器即可，模组存档会继续使用。

分享给其他玩家时，只需要发送编译好的 `Hell Card QOL.exe`。对方需要有支持版本的 Steam 游戏，启动时会在自己的安装目录生成模组文件。

如果启动器提示「正式版文件与已验证版本不匹配」，说明本机的 `HELLCARD.exe` 与这个启动器支持的版本不一致。Steam 更新游戏后，需要使用与新版游戏匹配的启动器。

## 存档与联机

- 原版存档位于 `%APPDATA%\R2G_Hellcard`，模组存档位于 `%APPDATA%\R2G_HC_QOL`。首次启动时，模组会从现有原版存档复制进度，此后两边各自保存。从 Steam 启动原版时会读原版进度。
- 备份或迁移模组存档时，复制整个 `R2G_HC_QOL` 文件夹，包括记录随机苦痛选项顺序的 `hellcard-qol-v1.txt`。
- 红牌回弹语音走原版联机快捷语音流程，设计上同局队友可通过原版客户端接收气泡和语音。实际联机效果待双端实测。

## 从源码编译

仓库包含 C# 启动器和预编译的汇编模块。用 Windows PowerShell 在仓库根目录执行下方命令，生成可分发的 `Hell Card QOL.exe`。

```powershell
& "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe '/out:Hell Card QOL.exe' /resource:victory.bin,victory.bin /resource:hand_feedback.bin,hand_feedback.bin /resource:camera.bin,camera.bin /resource:battle_input.bin,battle_input.bin /resource:fullscreen.bin,fullscreen.bin /resource:fullscreen_profile.bin,fullscreen_profile.bin /resource:conditional_glow.bin,conditional_glow.bin /resource:effects\qol_card_alert.cug,qol_card_alert.cug /resource:effects\qol_card_gold.cug,qol_card_gold.cug HellcardQol.cs
```

修改任一 `.asm` 文件后，需先重新汇编相应的 `.bin`，并核对 `HellcardQol.cs` 中的入口偏移，再重新编译启动器。
