# No Filter 1.0.0 · Kerosene 扩展

把 `NoFilter.asi` 放在 `Kerosene.asi` 所在目录。使用多个启动器时，分别找到各自加载的 `Kerosene.asi`，每处只需复制一份 `NoFilter.asi`。也可以在合集安装器中按 `1`，再按编号多选安装位置。要求 Kerosene 0.15.0 起的扩展 API 1.4 和可用的画面参数接口。若以前装过原版 `nofilter.luau`，请先停用原脚本，避免重复控制相同参数。

## 使用

1. 启动游戏，按 **Home → 扩展 → No Filter**。游戏已经运行时，可用 **Insert** 重新加载所有插件。
2. 默认去除暗角、画面渐变和黄绿色调。状态行应显示 **已应用 13/13**。分子是接口成功接受的参数数目。若数目偏少，在 `ViceHook.log` 搜索 `local.nofilter` 查看失败的参数名。错误 7 表示额度不足，10 表示当前无法找到参数。
3. 关闭菜单后按 **U** 显示原效果，再按一次恢复设置。可在扩展内改绑对比键，也可直接选择「切换原效果」。

| 保留比例 | 默认值 | 参数数 |
| --- | ---: | ---: |
| 暗角与渐变 | 0% | 11 |
| 黄绿色调 | 0% | 2 |
| 胶片颗粒 | 100% | 1 |
| 镜头色差与畸变 | 100% | 4 |
| 热浪 | 100% | 8 |

0% 去除效果，100% 交还游戏。Suspect 的原生 ViceHook 0.38.1 读回的是覆盖后的值，因此 1%～99% 使用应用前的原值作为基准。天气变化后可按 U 显示原效果，等画面更新后再按 U 重新取样。VISE 兼容层支持读取覆盖前的值，使用该层时中间比例每秒自动更新 10 次。

「恢复默认设置」会开启扩展并重置五个比例。开启 Kerosene 的扩展设置保存功能后，开关和比例由 Kerosene 保存到 `Kerosene\addons\local.nofilter\values.ini`。临时对比只在当前会话有效。使用 Kerosene 的全部关闭功能时，扩展也会关闭，之后可手动启用。

退出游戏后删除 `NoFilter.asi` 即可卸载。若要清除保留的比例和开关，可再删除上述 `values.ini`。

## 源码

2026-12-31 将 keiranross 的 [No Filter](https://github.com/keiranross/nofilter/tree/a7ced02) 从 Luau 移植到 C++，保留五组参数和默认值，增加 Kerosene 菜单、热键、保存与撤销。扩展按 GPL-3.0 发布，许可见根目录 LICENSE。随附的 [Kerosene](https://github.com/ACDevkit/Kerosene/tree/dc65520) API 头文件采用 MIT 许可，见 src/LICENSE。

安装 Visual Studio 2022 的「使用 C++ 的桌面开发」工具后运行 `src\build.bat`，会在本说明所在目录生成 x64 版 `NoFilter.asi`。编译所需头文件已随包提供。
