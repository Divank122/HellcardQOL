# Hell Card QOL

HELLCARD 的本地易用性模组，适用于 Windows Steam 正式版 **1.1.260204**。启动器会校验原版游戏文件，再在游戏安装目录生成 `HELLCARD_QOL.exe` 和配套资源。Steam 库里的原版仍可照常启动。

## 功能

- **战场镜头**：战斗中直接向下滚动滚轮可拉远，向上滚动可拉近。按 Home 恢复原版视野。从原版视野向外可拉远 5 格。
- **怪物信息**：光标移到怪物身上时，立即显示其生命、当前意图等信息。移到另一只怪物上时，提示也会立即切换。

- **苦痛模式**：首次初始化模组存档时，至少解锁到苦痛等级 5，并额外解锁最多 5 个随机苦痛选项，已解锁的选项不会重复计算。成功通关苦痛模式时，苦痛等级上限提高 6 级，直至游戏上限，并按需补发苦痛选项。
- **苦痛随机奖励**：结算触发随机苦痛奖励时，从符合条件且尚未解锁的选项中随机获取最多 6 个，每个选项只抽取一次。剩余候选不足 6 个时全部获得。
- **角色内容解锁**：用于解锁卡牌和遗物的结算经验为原版的 5 倍。
- **出牌提示**：可打出的牌沿用原版蓝光，无法打出的牌显示红光。资源不足时，对应的费用数字变红，例如螺丝不足时标红螺丝数字。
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
& "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe '/out:Hell Card QOL.exe' /resource:victory.bin,victory.bin /resource:hand_feedback.bin,hand_feedback.bin /resource:camera.bin,camera.bin /resource:effects\qol_card_alert.cug,qol_card_alert.cug HellcardQol.cs
```

修改 `victory.asm`、`hand_feedback.asm` 或 `camera.asm` 后，需先重新汇编相应的 `.bin`，并核对 `HellcardQol.cs` 中的入口偏移，再重新编译启动器。
