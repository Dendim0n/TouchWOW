<p align="center"><img src="https://cdn.jsdelivr.net/gh/Dendim0n/TouchWOW@v0.1.1/docs/logo.png" width="104" height="104" alt="TouchWOW"></p>

# TouchWOW · 用 MacBook 触摸板爽玩魔兽世界

**左手按住 W 往前跑，右手单指一滑就转身。** 滑到触摸板边缘，抬手换个位置，接着转。不用一直按住右键。

[下载 TouchWOW v0.1.1](https://github.com/Dendim0n/TouchWOW/releases/download/v0.1.1/TouchWOW-0.1.1.zip) · [版本说明](https://github.com/Dendim0n/TouchWOW/releases) · [反馈问题](https://github.com/Dendim0n/TouchWOW/issues) · [English](README.en.md)

适配 **WoW Forever 1.60.1**（接口 `16001`），游戏内提示为简体中文。只需游戏插件，无需 Mac 后台程序或辅助功能权限。其他客户端版本尚未验证。

## 装好后，先跑一圈

1. 退出游戏，解压下载的 `TouchWOW-0.1.1.zip`。在 Finder 按 `⌘ ⇧ G`，前往 `/Applications/World of Warcraft/_forever_/Interface/AddOns/`，把解压出的 **TouchWOW** 文件夹放进去。路径应为 `AddOns/TouchWOW/TouchWOW.toc`。
2. 启动游戏，在角色选择界面确认插件已启用。进城后输入 **`/tw look`**，看到准星就试着边跑边转弯。
3. 试试打开背包，再打开地图。光标会自动出现。只关掉一扇窗口，光标还在。关掉最后一扇，约 0.2 秒后就能继续滑动转身。

想回到普通光标，随时输入 **`/tw cursor`**。输入 `/tw` 可以打开设置。

## 跑图和治疗，用同一套键位

输入 `/tw keys`，或在游戏快捷键设置里搜索 **TouchWOW**。建议把「切换转身与光标」绑到 **G**，把「按住临时切换」绑到 **V**。插件不会改动原有键位，绑定前请确认原功能。

| 场景 | 平时单指滑动 | 按住 V | 松开 V |
| --- | --- | --- | --- |
| 跑图、近战、拉怪 | 人物转身 | 点选指定目标 | 继续转身 |
| 治疗、操作队伍框体 | 移动光标 | 转身躲技能 | 回到队伍框体上操作 |

按 **G** 在这两种习惯间切换。打开聊天、拖动物品或为地面技能选落点时，插件会优先保留光标。按 **Esc** 照常由游戏处理。打开系统菜单会退出转身，关掉后用 G 或 `/tw look` 重新开启。

还想少点几次触摸板？可以在游戏选项里开启**交互键**，把它绑到 **F**。当游戏识别到附近的可交互对象时，准星旁会提示交互或拾取。长途跑图时，配合游戏自带的自动跑，右手只需轻滑修正路线。

## 不用背下所有快捷键

右下角列出背包、专业、地图、任务、法术和天赋。你的背包绑在 **B**、专业绑在 **K**，就会看到 **B 背包**、**K 专业**。改键后提示跟着变，未绑定的项目显示「—」。

中下方提示会随场景变化，进战斗默认收起两条提示栏。用 `/tw` 调整大小和显隐，或用 `/tw unlock` 拖到顺手的位置，再用 `/tw lock` 锁定。每个角色分别保存布局。

## 常用命令

| 命令 | 用途 |
| --- | --- |
| `/tw` · `/tw keys` | 打开插件面板或游戏快捷键设置 |
| `/tw look` · `/tw cursor` | 单指转身或光标优先 |
| `/tw reset` | 还原提示栏的位置和大小 |
| `/tw off` · `/tw on` | 暂停或启用插件 |
| `/tw status` | 查看版本、当前模式、键位和最近一次拦截信息 |

<details>
<summary>转身速度不合适、光标没有恢复，或想卸载？</summary>

- 如果转得太快或太慢，可以在游戏的控制选项里微调鼠标视角速度。
- 如果无法转身，关闭聊天框、背包等窗口，结束拖放或技能选点，再看 `/tw status`。第三方插件的自定义窗口可能无法识别。
- 要找回光标，输入 `/tw cursor` 或 `/tw off`，必要时输入 `/reload`。登录、读图、角色死亡后默认恢复光标。
- 若游戏报告受限操作，记下 `/tw status` 显示的函数名和操作步骤，在 [Issues](https://github.com/Dendim0n/TouchWOW/issues) 反馈。请省略角色名和账号信息。
- 卸载时先退出游戏，移走 `AddOns/TouchWOW`。手动改过的按键可在游戏设置中还原。

</details>

TouchWOW 使用游戏原生鼠标视角接口。点击、选目标和施法仍由玩家操作。它不会接管 macOS 手势、模拟系统鼠标左右键或自动施法。

[开发与测试](CONTRIBUTING.md) · [MIT 许可证](LICENSE)

本项目由玩家独立开发，与暴雪娱乐无隶属关系。
