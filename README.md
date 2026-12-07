# Hellcard QOL

Hellcard 的本地易用性模组，适用于 Windows Steam 正式版 **1.1.260204**。启动器会校验原版游戏文件，再在游戏安装目录生成 `Hellcard_QOL.exe` 和配套资源。Steam 库里的原版仍可照常启动。

## 功能

### 视听提示与操作体验

- **副屏全屏**　原版在副屏切换全屏时会跳回主屏，选择无边框全屏也一样。装上模组后，把窗口移到副屏再切换全屏，游戏就会留在副屏。窗口横跨两屏时，以占用面积较大的屏幕为准。全屏退出后，下次启动会回到同一块屏幕。窗口模式退出会清除记录，屏幕断开时使用游戏默认设置。
- **战斗镜头缩放**　原版战斗视野固定。向下滚动滚轮，可以在原版镜头距离的基础上再拉远最多 5 档，让原本在画面外的怪物也进入视野。向上滚动可拉近镜头，按 `空格` 回到角色位置并保留当前缩放，按 `Home` 恢复原版视野。
- **悬停查看信息**　原版要把光标停在角色或怪物身上约半秒才弹出信息，现在移上去就会显示。
- **高亮所有角色和怪物**　原版只高亮光标下的单位。现在按住 `Alt` 可以同时看清所有角色和怪物的轮廓。按 `Alt + Shift` 可切换常驻高亮，下次启动也会保留这项设置。
- **连续发送信号**　原版连续标记几次后，需要等次数恢复才能再发。现在可以连续手动标记。
- **手牌可用状态**　原版能打出的牌亮蓝光，打不出的牌没有光效。现在打不出的牌亮红光，缺少的资源也会在牌面上标红。例如法力够、螺丝不够时，只有螺丝的费用数字变红。
- **伤害数字预览**　原版瞄准怪物时，怪物头顶的「−X」约需 330 毫秒才完全显现。现在淡入缩短到约 50 毫秒，移开时也会在约 50 毫秒内淡出。
- **卡牌效果触发预览**　用「魔法飞弹」「彩纸袋」等有击杀奖励的牌瞄准时，如果原版伤害预览显示足以击杀目标，卡牌和瞄准箭头就会一起变金。若伤害不足，箭头仍为红色，指向空地时为白色。范围牌只要覆盖一只符合条件的怪物，卡牌和范围轮廓就会一起变金。当范围内没有符合条件的怪物时，两者恢复原色。支持圆形、溅射圈、锥形和战场分区。「蝙蝠飞弹」要求击杀非召唤怪物，部分卡牌则按目标是否存活或持有格挡来判断。
- **拿起无法打出的牌**　原版无法拿起打不出的牌。现在红牌也支持按住左键拖动或单击拿起。卡牌会照常放大并跟随鼠标，拖到原版开始选目标的位置时弹回手牌。
- **出牌失败语音**　红牌弹回时，角色会用原版快捷语音回应。缺法力时说「我需要法力！」，其他情况随机说「我的锅！」「等下！」或「没牌可打了」。

### 解锁与成长速度

从 1.1.0 起，以下三项默认均为 1 倍，按原版规则结算。想加快某项进度，可以在游戏内打开「设置 → QOL」，在「内容解锁速度倍率调整」下拖动对应滑条，在 1 至 6 倍之间选择整数档位。每条滑条上方都会显示当前倍率。三项分别保存，对后续结算生效，已解锁的内容会保留。

- **苦痛等级解锁速度**　原版通关并达到解锁条件时开放下一等级。调为 3 倍时，一次可解锁 3 级，仍受游戏等级上限限制。
- **苦痛选项解锁速度**　原版触发随机苦痛奖励时最多获得 1 个选项。调为 3 倍时，从同一奖励池随机领取最多 3 个不同选项。安装模组或读档时不会额外发放。
- **职业经验解锁速度**　只调整结算时用于解锁职业卡牌和遗物的经验。例如原本获得 100 点，调为 3 倍后获得 300 点。对局得分照常计算。

## 启动与更新

1. [下载最新版启动器](https://github.com/Divank122/HellcardQOL/releases/latest/download/Hellcard.QOL.exe)，确认已安装 Windows Steam 版 Hellcard 1.1.260204 并退出游戏。
2. 双击 `Hellcard QOL.exe`。启动器会自动查找 Steam 游戏目录，生成并启动模组版。
3. 以后继续通过该启动器进入模组版。更新时，退出游戏后运行新版启动器即可，模组存档会继续使用。

分享给其他玩家时，只需要发送编译好的 `Hellcard QOL.exe`。对方需要有支持版本的 Steam 游戏，启动时会在自己的安装目录生成模组文件。

如果启动器提示「正式版文件与已验证版本不匹配」，说明本机的 `HELLCARD.exe` 与这个启动器支持的版本不一致。Steam 更新游戏后，需要使用与新版游戏匹配的启动器。

## 存档与联机

- 原版存档位于 `%APPDATA%\R2G_Hellcard`，模组存档位于 `%APPDATA%\R2G_HC_QOL`。首次启动时，模组会从现有原版存档复制进度，此后两边各自保存。从 Steam 启动原版时会读原版进度。
- 备份或迁移模组存档时，复制整个 `R2G_HC_QOL` 文件夹，保留模组标记 `hellcard-qol-v1.txt` 和调整倍率后生成的 `progress-rates.bin`。
- 红牌回弹语音走原版联机快捷语音流程，设计上同局队友可通过原版客户端接收气泡和语音。实际联机效果待双端实测。

## 从源码编译

仓库包含 C# 启动器和预编译的汇编模块。用 Windows PowerShell 在仓库根目录执行下方命令，生成可分发的 `Hellcard QOL.exe`。

```powershell
& "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe '/out:Hellcard QOL.exe' /resource:progress_settings.bin,progress_settings.bin /resource:victory.bin,victory.bin /resource:hand_feedback.bin,hand_feedback.bin /resource:camera.bin,camera.bin /resource:battle_input.bin,battle_input.bin /resource:fullscreen.bin,fullscreen.bin /resource:fullscreen_profile.bin,fullscreen_profile.bin /resource:conditional_glow.bin,conditional_glow.bin /resource:effects\qol_card_alert.cug,qol_card_alert.cug /resource:effects\qol_card_gold.cug,qol_card_gold.cug HellcardQol.cs ProgressMenu.cs
```

修改任一 `.asm` 文件后，需先重新汇编相应的 `.bin`，并核对 `HellcardQol.cs` 中的入口偏移，再重新编译启动器。

## 版权与署名

Hellcard QOL 是玩家独立制作的非官方模组。模组的原创代码和文档 © 2026 Divank122 及相应贡献者。

Hellcard 由 Thing Trunk 开发、Skystone Games 发行。游戏名称、原版程序、美术、音效、语音及其他原作内容的权利归各自权利人所有，包括模组特效引用或改编的原作素材。发布包提供模组启动器，使用时需自行安装正版游戏。[Hellcard 官方 Steam 页面](https://store.steampowered.com/app/1201540/HELLCARD/)
