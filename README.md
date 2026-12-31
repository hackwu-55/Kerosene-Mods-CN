# Kerosene 中文扩展合集

GTA VI 的三款中文扩展。**No Filter** 可以随时对比画面，**血腥增强** 提供独立菜单，**枪斗术** 支持键鼠、Xbox 和 PlayStation 手柄。可以全装，也可以只选一款。

**[下载 Windows 安装包 v1.0.0](https://github.com/hackwu-55/Kerosene-Mods-CN/releases/download/v1.0.0/Kerosene-Mods-CN-v1.0.0.zip)**　·　[版本说明与校验值](https://github.com/hackwu-55/Kerosene-Mods-CN/releases/tag/v1.0.0)　·　[反馈问题](https://github.com/hackwu-55/Kerosene-Mods-CN/issues)

| 扩展 | 版本 | 本项目提供 | 默认操作 |
| --- | --- | --- | --- |
| [No Filter · 去滤镜](#no-filter) | 1.0.0 | 从 Luau 移植到 Kerosene 的 C++ 扩展、中文菜单及源码 | `U` 对比原画面 |
| [Enhanced Gore · 血腥增强](#enhanced-gore) | 1.5.1 | 简体中文菜单、独立界面和配置说明 | `Delete` 打开独立菜单 |
| [Gun Fu · 枪斗术](#gun-fu) | 1.0.5 Kerosene 版 | 中文菜单、五套动作名称、状态和操作提示 | `G` 处决，`T` 摔投 |

## 安装

适用于 Windows x64。请先装好 [ViceHook](https://github.com/0x000NULL/vicehook) 和 [Kerosene](https://github.com/ACDevkit/Kerosene)，并确认游戏里能打开扩展菜单。三款一起使用时建议采用下方已测试的版本。安装包需要 Windows PowerShell 5.1，联网下载使用 Windows 自带的 `curl.exe`。

1. 退出游戏，下载上方的 **Kerosene-Mods-CN-v1.0.0.zip**。GitHub 自动生成的 Source code 压缩包供编译使用。
2. 将压缩包完整解压到一个独立文件夹，双击 **`Install.cmd`**。
3. 按 `A` 全部安装，或按 `1` 去滤镜、`2` 血腥增强、`3` 枪斗术。默认目标为 `%LOCALAPPDATA%\Suspect\mods`，可把这个路径粘贴到资源管理器地址栏检查。
4. 启动游戏，在 Kerosene 里选择「简体中文」。Suspect 测试环境按 `Home` 打开菜单，进入「扩展」。改过按键时以自己的设置为准。

> **枪斗术首次安装**　安装器优先使用已有的匹配版本。缺少原版时会从 Continental Mods 的 GitHub 下载 1.0.5 Kerosene 版，校验压缩包、原版文件及汉化结果。离线安装可把 [GunFu-1.0.5-Kerosene.zip](https://github.com/gunfumastered/gun-fu/releases/download/v1.0.5/GunFu-1.0.5-Kerosene.zip) 原样放在 `Install.cmd` 旁边。请只保留一份 Gun Fu，独立版和测试版会冲突。

### 自定义目录

在解压目录打开 PowerShell，给 `-Mods` 传入实际含有 `Kerosene.asi` 的文件夹。路径可以包含空格。

```powershell
.\Install.ps1 -Mods 'D:\Games\Suspect\mods' -Mod All
```

`-Mod` 支持 `All`、`NoFilter`、`EnhancedGore` 和 `GunFu`。若 Windows 因下载来源阻止运行，请先核对发布页的 SHA-256，确认来源后在 ZIP 属性中选择「解除锁定」，重新解压。

## No Filter

打开「扩展 → No Filter」调节五组效果的**保留比例**。设成 0% 会去除该效果，100% 交还游戏。默认去掉暗角、渐变和黄绿色调，保留胶片颗粒、镜头色差与畸变、热浪。

关闭菜单后按一次 `U` 查看原画面，再按一次恢复当前设置。原生 ViceHook 下使用中间比例时，可以在天气变化后用这组操作重新取样。默认设置的状态行应显示「已应用 13/13」。装过 `nofilter.luau` 的玩家请先停用原脚本，避免两份插件同时写入画面参数。

只想手动安装这一款时，将发行包中的 `NoFilter\NoFilter.asi` 复制到 `Kerosene.asi` 旁边即可。[参数、保存位置与编译说明](NoFilter/README.md)

## Enhanced Gore

在「扩展 → 血腥增强」里调整伤口、断肢、碎肉数量、保留时间和 NPC 血量。也可以按 `Delete` 或手柄 `RB + 方向键下` 进入独立菜单，按键可修改。

独立菜单的简体翻译使用原有的繁体中文语言槽，所以 `EnhancedGore.ini` 里的值是 `language=zh-TW`。安装器仅设置这一项，已有的玩法参数和按键会保留。游戏写回配置后，注释也会使用简体中文。

**Suspect Native 的显示限制**　测试环境的日志显示 `limbs and flesh only`，即当前只启用了断肢和碎肉。若躯干伤口缺失，请在 `ViceHook.log` 中搜索 `goreskin` 查看当前渲染支持情况。

## Gun Fu

手持手枪，在平坦地面靠近前方目标，或从「扩展 → 枪斗术」选择「用假人测试处决」。过肩摔需要在身后留出空间。默认键位如下。

| 动作 | 键鼠 | Xbox | PlayStation |
| --- | --- | --- | --- |
| 发动处决 | G | LB + R3 | L1 + R3 |
| 摔投并擒拿 | T | LB + L3 | L1 + L3 |
| 开枪 | 鼠标左键 | RT | R2 |
| 处决擒拿中的目标 | G | A | 叉键 |
| 转入地面压制 | T | 方向键下 | 方向键下 |
| 放开目标 | 空格 | B | 圆圈键 |
| 暂停并进入拍照模式 | Esc | Menu | Options |

每次开枪消耗一发自己的弹药。发动处决后约 8 秒未开枪会自动放开。可在菜单修改按键、镜头跟随、最后一枪慢动作和屏幕提示。

## 更新与还原

安装前会在 `mods` 的上一级创建 `Kerosene-Mods-CN-Backup\日期时间\`。里面按原目录结构保存本次覆盖的文件，`added.txt` 记录本次新增的文件。重复安装同一版本会跳过内容相同的文件。

- **恢复安装前状态**　退出游戏。打开要恢复的备份目录，先移走 `added.txt` 列出的新增文件，再把备份中的原文件按相对路径复制回 `mods`。如果安装后又改过配置或语言包，先另存这些改动。分多次安装时按时间从新到旧还原。
- **只卸载一款**　退出游戏，移走对应的 `NoFilter.asi`、`EnhancedGore.asi` 或 `GunFu.asi`。保留配置可供下次安装继续使用。
- **更新后菜单恢复英文**　Kerosene 更新可能替换 `Kerosene\locales\zh-CN.ini`，重新运行对应选项即可补回缺少的译文。安装器保留已有同名词条。
- **提示版本不符**　血腥增强和枪斗术的翻译按指定版本校验。先备份并移出其他版本，再安装表中版本。新版本需要单独适配。
- **找不到扩展**　确认三个文件与 `Kerosene.asi` 同级。在 `ViceHook.log` 搜索 `local.nofilter`、`io.github.chuanghoward902.enhanced-gore` 或 `continentalmods.gunfu`。反馈时附上加载器版本和相关几行日志，请先隐去个人目录。

## 兼容性与验证

| 项目 | 验证结果 |
| --- | --- |
| 游戏与加载环境 | GTA VI 1.0.2.1 对应构建 1794606036，Suspect Native，ViceHook 0.38.1，Kerosene 0.15.6-alpha，简体中文 |
| 扩展加载 | 游戏日志确认三款各注册了一个页面，No Filter 默认 13 项参数全部生效，Gun Fu 完成摔投、擒拿及地面动作 |
| 中文菜单 | 使用 Kerosene 语言加载代码离线核对 135 条文本和两个标题。游戏内逐屏排版及不同手柄显示仍待验证 |
| 版本要求 | No Filter 需要 Kerosene 0.15.0 起的扩展 API 1.4 与画面接口。Gun Fu 针对 1.0.2.1，选用 Kerosene 版 |

## 源码、作者与许可

- **No Filter**　原作 [keiranross/nofilter](https://github.com/keiranross/nofilter/tree/a7ced023550c1c0243bbf6e0ba3f56bf88daf377)，本项目将其移植到 C++，增加中文菜单、热键和保存功能。随附 [GPL-3.0 许可](NoFilter/LICENSE) 和 [Kerosene API 的 MIT 许可](NoFilter/src/LICENSE)。
- **Enhanced Gore**　原作 [ChuangHoward902](https://github.com/ChuangHoward902/gta6-enhanced-gore/tree/v1.5.1)，本项目修改界面文字。按 PolyForm Noncommercial 1.0.0 非商业使用与分享，随包保留[原许可及第三方声明](EnhancedGore/licences)。
- **Gun Fu**　原作 [Continental Mods](https://github.com/gunfumastered/gun-fu/tree/v1.0.5)，本项目提供中文文本和本地安装补丁。原版由作者发布。[第三方声明](GunFu/THIRD-PARTY-NOTICES.txt)
- **菜单与加载支持**　感谢 [ACDevkit/Kerosene](https://github.com/ACDevkit/Kerosene) 和 [ViceHook](https://github.com/0x000NULL/vicehook)。

Required Notice: Copyright (c) 2026 ChuangHoward902 (https://github.com/ChuangHoward902/gta6-enhanced-gore)

从源码安装时，先用 Visual Studio 2022 C++ 生成工具运行 `NoFilter\src\build.bat`，再运行 `Install.cmd`。源码中的 `menu.ini` 保存需补充的 Kerosene 词条，`zh-CN.json` 保存适配版本、校验值和内置中文文本。源码安装可自动获取两款上游原版，也可将 [EnhancedGore-1.5.1.zip](https://github.com/ChuangHoward902/gta6-enhanced-gore/releases/download/v1.5.1/EnhancedGore-1.5.1.zip) 和 Gun Fu 原版压缩包放在安装脚本旁。
