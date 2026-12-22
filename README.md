# MHR KeyAltSetting

**Monster Hunter Rise / Sunbreak 键位注入 MOD（REFramework Lua 脚本）**

让游戏原生的按键设置可以绑定 **Alt** 以及任意游戏原本不让绑的键（例如波浪键 `` ` ``），并在游戏中真正生效。注入键原本显示的「？？？？」会被替换为跟随游戏显示语言的键名：简中/繁中客户端显示「波浪键」，其他语言客户端显示 `Tilde`。

**语言 / Language：** [中文说明](#中文说明) ｜ [English](#english)

## 仓库结构 / Repository layout

| 路径 | 说明 |
|---|---|
| [`MHR_KeyAltSetting.lua`](MHR_KeyAltSetting.lua) | MOD 本体，安装到 `reframework\autorun\` |
| [`MHR_KeyAltSetting.zip`](MHR_KeyAltSetting.zip) | 发布包：`README.txt` + `reframework/autorun/MHR_KeyAltSetting.lua`（同时附在 Releases） |
| [`README.md`](README.md) / [`README.txt`](README.txt) | 说明文档（`README.txt` 为随发布包的纯文本版） |
| [`LICENSE`](LICENSE) | MIT |

---

## 中文说明

### 版本信息

| 项目 | 内容 |
|---|---|
| MOD 名称 | MHR KeyAltSetting |
| 当前版本 | v1.5 |
| 适配环境 | Monster Hunter Rise / Sunbreak（Steam 16.0.2.0）<br>REFramework v1.5.6+（开发基线 v1.5.6 Build 26.05.2024；已实机验证 v1.5.9.1 nightly） |
| 制作方式 | 本 MOD 使用了 AI 进行制作 |

### 功能特性

- **绑定 Alt**：在游戏「按键设置」中绑定 Alt 键，并在游戏中真正触发对应操作。
- **注入任意键**：除 Alt 外，还可注入任意多个游戏内绑不了的键（每帧最多同时写入 12 个）。
- **当场解禁、正常保存**：注入后立即生效，无需重启游戏；保存按键设置时不会被判为「无效按键」弹窗。
- **键名跟随游戏语言**：原版只显示「？？？？」的注入键会按游戏显示语言显示键名——简中/繁中客户端显示中文（如「波浪键」「分号」），其他语言客户端显示英文短名（如 `Tilde`、`Semi`）。由面板开关「按键名跟随游戏语言（替代问号）」控制（默认开启）。
- **面板双语**：键码速查、添加新注入键、当前注入键列表里的按键名跟随「Language: CN/EN」切换——中文界面显示「波浪键-192」，英文界面显示「Tilde-192」。
- **排障日志**：内置调试日志（高级设置 → 排障 → 调试日志），默认关闭。

### 安装

**前置要求**：游戏已安装 [REFramework](https://github.com/praydog/REFramework)（v1.5.6+）。本项目不包含 REFramework 本体（`dinput8.dll`）。

**从 Release 安装（推荐）**

1. 在 [Releases](../../releases) 下载 `MHR_KeyAltSetting.zip`。
2. 打开游戏根目录：Steam 游戏列表 → 右键游戏 → 属性 → 管理 → 浏览本地文件。
3. 把压缩包里的 `reframework` 文件夹拖进游戏根目录，与已有的 `reframework` 文件夹合并覆盖。

**从源码安装**

把 [`MHR_KeyAltSetting.lua`](MHR_KeyAltSetting.lua) 放到 `reframework\autorun\`。

最终文件位置：

```text
<游戏根目录>\reframework\autorun\MHR_KeyAltSetting.lua
```

### 使用

1. 按 **Insert** 呼出 REFramework 菜单，展开 **KeyAltSetting**；确认「启用 Alt 注入」和「按键名跟随游戏语言（替代问号）」已勾选（「Language: CN/EN」只切换面板文字与面板内按键名，游戏内键名跟随游戏显示语言）。
2. 回到游戏「设置 → 操作 → 按键设置」，把动作绑到 Alt。
3. 保存按键后退出。

#### 面板主要选项

- **启用 Alt 注入**：总开关；取消勾选即恢复原版行为（不挂钩子）。
- **屏蔽设置校验提示框**：屏蔽保存按键时的「无效按键」弹窗（默认开）。
- **按键名跟随游戏语言（替代问号）**：游戏内注入键按游戏显示语言显示键名——简中/繁中显示中文，其他语言显示英文短名（默认开）。
- **高级设置**：添加新注入键 / 查询键码 / 恢复默认设置（需点两次确认）。
- **排障**：调试日志、注入点模式、立即执行解禁等。

#### 绑定其它游戏原本绑不了的键

1. 打开 REFramework → KeyAltSetting → 高级设置 →「添加新注入键」。
2. 在「键码 0~254」中直接填写键码，或点「查询键码」打开速查窗，点击分组中的按钮（中文界面如「波浪键-192」，英文界面如「Tilde-192」）自动填入，再点「＋ 添加」。
3. 需要多个键时重复添加；在「当前注入键」列表中点击已添加的键码即可移除（Alt 主体键不可移除）。
4. 回到游戏「设置 → 操作 → 按键设置」，把动作绑到这个键并保存。

#### 文件位置

- 配置：`reframework\data\MHR_KeyAltSetting.json`（删除即恢复默认）
- Debug 日志：`reframework\data\MHR_KeyAltSetting_debug.log`（开启调试日志后生成）
- REFramework 日志：游戏根目录 `re2_framework_log.txt`（每次重启重写）

### 常见问题

**Q：REFramework 菜单里没有 KeyAltSetting？**  
A：确认 REFramework 已正确安装（游戏根目录有 `dinput8.dll`，`re2_framework_log.txt` 开头有 `REFramework entry`），脚本位于 `reframework\autorun\MHR_KeyAltSetting.lua`；并在日志中搜索「MHR KeyAltSetting」或「INIT ERROR」。

**Q：面板文字显示成问号「?」？**  
A：旧版 REFramework（如 v1.5.6）的内嵌字体不含中文字形。点击面板顶部的「Language: CN」切到英文即可正常阅读；新版 nightly（如 v1.5.9.1）的默认字体已包含中文字形，可直接显示中文。

**Q：注入键在游戏按键设置里仍显示「？？？？」？**  
A：确认面板里的「按键名跟随游戏语言（替代问号）」已勾选，且该键在注入键列表中。取消勾选可恢复原版「？？？？」显示。

**Q：游戏内键名显示成方框、英文短名看不懂或被截断？**  
A：游戏内键名跟随游戏显示语言：简中/繁中客户端显示中文键名，其他语言客户端显示英文短名（如 `Tilde`）；读不到游戏语言时退回面板的 CN/EN 设置。可取消勾选「按键名跟随游戏语言（替代问号）」恢复原版显示；若行宽不足，可缩短脚本 `KEY_DISP` 表中对应语言的键名。

**Q：保存按键时弹出「无效按键」？**  
A：确认「屏蔽设置校验提示框」已勾选；仍不行时，在排障中开启调试日志，把 `reframework\data\MHR_KeyAltSetting_debug.log` 附在 Issue 中反馈。

### 卸载

删除 `reframework\autorun\MHR_KeyAltSetting.lua` 与 `reframework\data\MHR_KeyAltSetting.json`。

### 实现概览

- 在 `snow.gui.StmKeyInterpreter.Interpret` 的 post-hook 中，为原版没有键名的注入键返回自定义键名：简中/繁中返回中文名，其他语言返回英文短名，读不到游戏语言时退回面板 CN/EN 设置。
- 解除按键绑定禁用名单并屏蔽保存校验，使 Alt（键码 18）与其他注入键可以绑定和保存。
- 运行时每帧把注入键状态写入 `StmInputManager._InGameInputDevice._kbd_on`，让按键在游戏中真正生效。
- 完整原理与注释见 [`MHR_KeyAltSetting.lua`](MHR_KeyAltSetting.lua) 顶部。

---

## English

**A REFramework Lua mod for Monster Hunter Rise / Sunbreak.** It lets the game's native Key Settings bind **Alt** and any key the game normally refuses to bind (such as the tilde key `` ` ``), and makes them actually work in game. Injected keys that would normally show "？？？？" instead display a key name in the game's display language: Chinese on Simplified/Traditional Chinese clients, and English short names such as `Tilde` on all other languages.

### Version

| Field | Value |
|---|---|
| Mod name | MHR KeyAltSetting |
| Version | v1.5 |
| Tested on | Monster Hunter Rise / Sunbreak (Steam 16.0.2.0)<br>REFramework v1.5.6+ (baseline v1.5.6 Build 26.05.2024; verified on v1.5.9.1 nightly) |
| Made with | This MOD was made with the help of AI. |

### Features

- **Bind Alt**: bind Alt in the game's Key Settings, and pressing it actually triggers the bound action.
- **Inject any key**: besides Alt, inject any number of keys the game refuses to bind (up to 12 keys written per frame).
- **Instant unban, clean save**: injected keys work immediately without restarting the game and are not flagged as an "invalid key" when saving your settings.
- **Key names follow the game language**: injected keys that normally show "？？？？" display a name in the game's display language — Chinese on Simplified/Traditional Chinese clients (e.g. "波浪键", "分号"), English short names on other languages (e.g. `Tilde`, `Semi`). Controlled by the "Key names follow game language (replace ?)" checkbox (on by default).
- **Bilingual panel**: key names in the mod UI (key-code lookup, add injected key, current injected keys) follow the "Language: CN/EN" switch — "波浪键-192" in Chinese mode, "Tilde-192" in English mode.
- **Troubleshooting log**: built-in debug logging (Advanced -> Troubleshooting -> Debug log), off by default.

### Installation

**Requirement**: [REFramework](https://github.com/praydog/REFramework) v1.5.6+ must already be installed. This project does not include REFramework itself (`dinput8.dll`).

**From a Release (recommended)**

1. Download `MHR_KeyAltSetting.zip` from [Releases](../../releases).
2. Open your game root folder: Steam library -> right-click the game -> Properties -> Manage -> Browse local files.
3. Drag the `reframework` folder from the archive into the game root and merge/overwrite the existing `reframework` folder.

**From source**

Copy [`MHR_KeyAltSetting.lua`](MHR_KeyAltSetting.lua) into `reframework\autorun\`.

The final file path should be:

```text
<game root>\reframework\autorun\MHR_KeyAltSetting.lua
```

### Usage

1. Press **Insert** to open the REFramework menu and expand **KeyAltSetting**. Make sure "Enable Alt injection" and "Key names follow game language (replace ?)" are checked ("Language: CN/EN" only switches the panel text and the key names inside the panel; in-game key names follow the game's display language).
2. Back in game, go to "Settings -> Controls -> Key Settings" and bind an action to Alt.
3. Save and quit.

#### Main panel options

- **Enable Alt injection**: master switch; untick to restore vanilla behavior (no hooks).
- **Suppress config error popup**: hides the "invalid key" popup when saving key settings (on by default).
- **Key names follow game language (replace ?)**: injected keys in the game's Key Settings show names in the game's display language — Chinese for SC/TC clients, English short names for other languages (on by default).
- **Advanced**: Add injected key / Look up key code / Restore defaults (restore requires a second click to confirm).
- **Troubleshooting**: Debug log, inject point mode, Unban now, etc.

#### Binding other keys the game normally refuses

1. Open REFramework -> KeyAltSetting -> Advanced -> "Add injected key".
2. Type the key code into "Key code 0~254", or click "Look up key code" and click a button in the lookup window (e.g. "波浪键-192" in Chinese mode or "Tilde-192" in English mode) to fill it in, then click "+ Add".
3. Repeat to add more; click an added key in the "current injected keys" list to remove it (the Alt main key cannot be removed).
4. Back in game, go to "Settings -> Controls -> Key Settings", bind the action to the new key and save.

#### Files

- Config: `reframework\data\MHR_KeyAltSetting.json` (delete to reset to defaults)
- Debug log: `reframework\data\MHR_KeyAltSetting_debug.log` (created after enabling Debug log)
- REFramework log: `re2_framework_log.txt` in the game root (rewritten on every launch)

### FAQ

**Q: KeyAltSetting does not appear in the REFramework menu.**  
A: Make sure REFramework is installed correctly (`dinput8.dll` in the game root and "REFramework entry" at the top of `re2_framework_log.txt`) and the script is at `reframework\autorun\MHR_KeyAltSetting.lua`. Search the log for "MHR KeyAltSetting" or "INIT ERROR".

**Q: The panel text shows "?" instead of readable text.**  
A: Older REFramework builds (e.g. v1.5.6) embed a font without Chinese glyphs. Click "Language: CN" at the top of the panel to switch to English. Recent nightly builds (e.g. v1.5.9.1) include a CJK default font and show Chinese directly.

**Q: An injected key still shows "？？？？" in the game's Key Settings.**  
A: Make sure "Key names follow game language (replace ?)" is checked and the key is in the injected keys list. Untick the option to restore the original "？？？？" display.

**Q: In-game key names show as boxes, look unreadable or get clipped.**  
A: In-game key names follow the game's display language: SC/TC clients show Chinese names, other languages show English short names (e.g. `Tilde`); if the game language cannot be read, the panel's CN/EN setting is used. Untick "Key names follow game language (replace ?)" to restore the original display, or shorten the name in the `KEY_DISP` table in the script.

**Q: Saving key settings shows an "invalid key" popup.**  
A: Make sure "Suppress config error popup" is checked. If it still happens, enable Debug log in Troubleshooting and attach `reframework\data\MHR_KeyAltSetting_debug.log` to an issue.

### Uninstall

Delete `reframework\autorun\MHR_KeyAltSetting.lua` and `reframework\data\MHR_KeyAltSetting.json`.

---

## 声明 / Disclaimer

- 本 MOD 使用了 AI 进行制作。 / This MOD was made with the help of AI.
- 本 MOD 仅修改本地客户端的按键输入与按键设置界面显示，不包含任何游戏资源文件，也不附带 REFramework 本体。 / This MOD only modifies local key input and the key-settings UI display. It contains no game resource files and does not bundle REFramework.
- 本项目与 CAPCOM 无关；使用本 MOD 的风险由使用者自行承担，请遵守游戏服务条款。 / This project is not affiliated with CAPCOM. Use at your own risk and comply with the game's terms of service.

## License

[MIT](LICENSE) © 2026 ReEcstatic
