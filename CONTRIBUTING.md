# 参与 TouchWOW

欢迎反馈哪一步让你不得不按压触摸板，或哪个界面抢走了光标。请在 [Issues](https://github.com/Dendim0n/TouchWOW/issues) 写明游戏版本、插件版本和复现步骤。附上 `/tw status` 的相关输出即可，请勿上传完整游戏日志、账号目录或私人聊天。

## 代码入口

| 文件 | 职责 |
| --- | --- |
| `TouchWOW/Mode.lua` | 处理常驻偏好、临时切换和关窗后的等待时间 |
| `TouchWOW/Client.lua` | 查询游戏键位、窗口和光标状态 |
| `TouchWOW/Core.lua` | 处理事件、命令和鼠标视角的启停 |
| `TouchWOW/HUD.lua`、`Panel.lua` | 显示提示、准星和插件设置 |
| `TouchWOW/Bindings.xml` | 声明玩家可自行绑定的动作 |

游戏按 `TouchWOW.toc` 的顺序载入 Lua 文件，自动发现同目录的 `Bindings.xml`。开发时仅将仓库内的 `TouchWOW/` 子目录复制到测试客户端的 `Interface/AddOns/`，无需安装其他插件。

## 本地验证

在仓库根目录使用 Lua 5.1 和 Python 3.9 或更高版本运行以下命令。

```sh
lua5.1 Tests/ModeTest.lua
lua5.1 Tests/ClientTest.lua
python3 Tests/package.py
```

若 Lua 5.1 的可执行文件名是 `lua`，将命令里的 `lua5.1` 换成 `lua`。测试会模拟客户端并按实际加载顺序运行插件。打包脚本会检查版本号、绑定定义与归档层级，生成包含 MIT 许可证的安装包。以上命令都不会修改游戏目录。

## 提交前的游戏内检查

- 同时打开背包和地图，逐一关掉，确认只在最后一个窗口关闭后恢复转身。
- 在光标优先模式下按住临时切换键，进入聊天输入，再松开按键，确认光标不被抢走。
- 检查地面技能选点、物品拖放、战斗切换和系统菜单。按 Esc 应保留游戏原生行为。
- 重新登录，确认角色布局仍在，初始模式为光标优先。

请在合并请求里区分实际进游戏验证过的操作和只跑过的模拟测试。修改切换逻辑时，建议同时加入能复现旧问题的测试。

## 发布

维护者在 `TouchWOW.toc` 和 `Core.lua` 同步版本号，更新中英文下载链接，并在 `docs/releases/` 写好对应版本的说明。推送形如 `v0.1.1` 的版本标签后，GitHub Actions 会先测试，核对标签和版本号，再把可安装的 ZIP 发布到 Releases。

建议先推送主分支，再单独推送标签。若 GitHub 只运行了主分支检查，版本标签已存在而 Release 尚未创建，可用标题为 `Publish existing tag v0.1.1` 的主分支提交触发补发，版本号按实际标签替换。工作流会比对标签与主分支的源码、测试、许可和版本说明，任何差异都会阻止发布。
