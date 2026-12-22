MHR KeyAltSetting
================================================================
Monster Hunter Rise / Sunbreak —— 键位注入 MOD


================================================================
【中文】
================================================================

一、版本信息
----------------------------------------------------------------
    MOD 名称　：MHR KeyAltSetting
    当前版本　：v1.5
    适配环境　：Monster Hunter Rise / Sunbreak Steam 16.0.2.0
                REFramework v1.5.6+（开发基线 v1.5.6 / Build 26.05.2024；
                实机验证 v1.5.9.1 nightly）
    制作方式　：本 MOD 使用了 AI 进行制作

二、功能介绍
----------------------------------------------------------------
    1) 让游戏的按键设置里能够绑定 Alt 键，并且在游戏中按 Alt 能真正触发对应操作；
    2) 除 Alt 之外也支持注入任意多个游戏内绑不了的键（每帧最多同时写入 12 个）；
    3) 注入的键会当场自动解禁，不需要重启游戏；保存按键设置时不会被判定为
       「无效按键」而弹窗；
    4) 游戏按键设置里，原版没有图标、只显示问号「？？？？」的注入键会按游戏显示
       语言显示键名：简中/繁中客户端显示中文（如波浪键显示为「波浪键」，分号显示为
       「分号」），其他语言客户端显示英文短名（如「Tilde」「Semi」）；由面板上的
       「按键名跟随游戏语言（替代问号）」开关控制（默认开启）；
    5) mod 面板里的按键名（键码速查、添加新注入键、当前注入键列表）跟随
       「Language: CN/EN」切换中英文：中文界面显示「波浪键-192」，英文界面显示
       「Tilde-192」；
    6) 带排障用调试日志（高级设置 → 排障 → 调试日志），默认关闭。

三、如何安装
----------------------------------------------------------------
    前置要求：游戏已安装 REFramework（v1.5.6+）。本压缩包只包含本 mod 脚本，
    不包含 REFramework 本体（dinput8.dll）。

    把压缩包里的 reframework 文件夹放到游戏根目录（Steam 游戏列表 → 右键游戏 →
    属性 → 管理 → 浏览本地文件），与已有的 reframework 文件夹合并覆盖；
    最终文件应位于：
        <游戏根目录>\reframework\autorun\MHR_KeyAltSetting.lua

四、如何使用
----------------------------------------------------------------
    1) 按键盘上的 Insert 键呼出 REFramework 菜单，展开 KeyAltSetting；
       确认「启用 Alt 注入」和「按键名跟随游戏语言（替代问号）」是勾上的；
       「Language: CN/EN」切换面板文字和面板内按键名；游戏内键名跟随游戏显示语言；
    2) 回游戏「设置 → 操作 → 按键设置」，把动作绑到 Alt 上；
    3) 保存按键后退出。

    面板主要选项
        - 启用 Alt 注入：总开关；取消勾选后恢复原版行为（不挂钩子）
        - 屏蔽设置校验提示框：屏蔽保存按键时的「无效按键」弹窗（默认开）
        - 按键名跟随游戏语言（替代问号）：游戏内注入键按游戏显示语言显示键名
          （简中/繁中显示中文，其他语言显示英文短名；默认开）
        - 高级设置 → 添加新注入键 / 查询键码 / 恢复默认设置（需点两次确认）
        - 排障：调试日志、注入点模式、立即执行解禁等

    想绑其它游戏里绑不了的键
        1) REFramework → KeyAltSetting → 高级设置 →「添加新注入键」，
           在「键码 0~254」里直接填写键码，或点「查询键码」打开速查窗，
           点分组里的按钮（如中文界面的「波浪键-192」/ 英文界面的「Tilde-192」）
           填入对应键码，再点「＋ 添加」；
        2) 需要多个键就重复添加，「当前注入键」界面里点击已经添加的键码即可移除该键
           （Alt 主体键不可移除）；
        3) 回游戏「设置 → 操作 → 按键设置」把动作绑到这个键，保存后生效。

    文件位置
        - 配置：reframework\data\MHR_KeyAltSetting.json（删掉它 = 恢复默认）
        - Debug 日志：reframework\data\MHR_KeyAltSetting_debug.log（勾选调试日志后生成）
        - REFramework 日志：游戏根目录 re2_framework_log.txt（每次重启会重写）

五、常见问题
----------------------------------------------------------------
    Q: REFramework 菜单里没有 KeyAltSetting？
    A: 确认 REFramework 已正确安装（游戏根目录有 dinput8.dll，re2_framework_log.txt
       开头有 REFramework entry）；确认脚本位于
       reframework\autorun\MHR_KeyAltSetting.lua；在日志里搜索「MHR KeyAltSetting」
       或「INIT ERROR」。

    Q: 面板文字显示成问号「?」？
    A: 旧版 REFramework（v1.5.6 等）内嵌字体无中文字形，会导致中文显示为问号。
       点面板顶部的「Language: CN」切到英文即可正常阅读；新版 nightly（如 v1.5.9.1）
       的默认字体已含中文字形，可直接显示中文。

    Q: 注入键在游戏按键设置里还是显示「？？？？」？
    A: 确认面板里的「按键名跟随游戏语言（替代问号）」已勾选，且该键在注入键列表里。
       取消该勾选可恢复原版「？？？？」显示。

    Q: 游戏内键名显示成方框、英文短名看不懂或被截断？
    A: 游戏内键名跟随游戏显示语言：简中/繁中客户端显示中文键名，其他语言客户端显示
       英文短名（如 Tilde）；读不到游戏语言时退回面板的 CN/EN 设置。取消勾选
       「按键名跟随游戏语言（替代问号）」可恢复原版显示；行宽不足时可缩短脚本
       KEY_DISP 表里对应语言的键名。

    Q: 保存按键时弹「无效按键」？
    A: 确认「屏蔽设置校验提示框」已勾选；仍不行可在排障里打开调试日志，
       把 reframework\data\MHR_KeyAltSetting_debug.log 发给作者排查。

六、卸载
----------------------------------------------------------------
    删除 reframework\autorun\MHR_KeyAltSetting.lua 与
    reframework\data\MHR_KeyAltSetting.json 即可。


================================================================
【English】
================================================================

1. Version
----------------------------------------------------------------
    Mod name   : MHR KeyAltSetting
    Version    : v1.5
    Tested on  : Monster Hunter Rise / Sunbreak (Steam 16.0.2.0)
                 REFramework v1.5.6+ (baseline v1.5.6 / Build 26.05.2024;
                 verified on v1.5.9.1 nightly)
    Made with  : This MOD was made with the help of AI.

2. Features
----------------------------------------------------------------
    1) Lets you bind the Alt key in the game's key settings, and pressing Alt in
       game actually triggers the bound action;
    2) Besides Alt, it also supports injecting any number of keys that the game
       refuses to bind (up to 12 keys written per frame);
    3) Injected keys are automatically un-banned on the spot (no game restart
       needed) and are not flagged as an "invalid key" when you save your
       settings;
    4) In the game's key settings, injected keys without a native icon (which
       normally show "????") now show a key name in the game's display
       language: Simplified/Traditional Chinese clients show Chinese names
       (e.g. "波浪键"), other languages show English short names (e.g. "Tilde");
       controlled by the "Key names follow game language (replace ?)" checkbox
       (on by default);
    5) Key names inside the mod UI (key-code lookup, add injected key, current
       injected keys) follow the "Language: CN/EN" switch: Chinese mode shows
       "波浪键-192", English mode shows "Tilde-192";
    6) Built-in debug logging for troubleshooting (Advanced -> Troubleshooting ->
       Debug log), off by default.

3. Installation
----------------------------------------------------------------
    Requirement: REFramework v1.5.6+ must already be installed in the game.
    This archive only contains the mod script, not REFramework itself
    (dinput8.dll).

    Merge the "reframework" folder from this archive into your game root folder
    (Steam game list -> right-click the game -> Properties -> Manage -> Browse
    local files). The final file path should be:
        <game root>\reframework\autorun\MHR_KeyAltSetting.lua

4. Usage
----------------------------------------------------------------
    1) Press Insert to open the REFramework menu, expand KeyAltSetting and make
       sure "Enable Alt injection" and "Key names follow game language
       (replace ?)" are checked; "Language: CN/EN" switches the panel text and
       the key names inside the panel (in-game key names follow the game's
       display language);
    2) Back in game: "Settings -> Controls -> Key Settings", bind an action to Alt;
    3) Save and quit.

    Main panel options
        - Enable Alt injection: master switch; untick to restore vanilla behavior
          (no hooks)
        - Suppress config error popup: hides the "invalid key" popup when saving
          key settings (on by default)
        - Key names follow game language (replace ?): show key names for injected
          keys in the game's key settings following the game's display language
          (Chinese for SC/TC clients, English short names otherwise; on by default)
        - Advanced -> Add injected key / Look up key code / Restore defaults
          (restore needs a second click to confirm)
        - Troubleshooting: Debug log, inject point mode, Unban now, etc.

    To bind other keys the game can't bind
        1) REFramework -> KeyAltSetting -> Advanced -> "Add injected key", type
           the key code directly into "Key code 0~254", or click "Look up key
           code" and click a button in a group (e.g. "波浪键-192" in Chinese mode
           or "Tilde-192" in English mode), then click "+ Add";
        2) Repeat to add more; click an added key in the "current injected keys"
           list to remove it (the Alt main key cannot be removed);
        3) Back in game: "Settings -> Controls -> Key Settings", bind the action
           to that key and save.

    Files
        - Config: reframework\data\MHR_KeyAltSetting.json (delete to reset)
        - Debug log: reframework\data\MHR_KeyAltSetting_debug.log (created after
          enabling Debug log)
        - REFramework log: re2_framework_log.txt in the game root (rewritten on
          every launch)

5. FAQ
----------------------------------------------------------------
    Q: KeyAltSetting does not appear in the REFramework menu.
    A: Make sure REFramework is installed correctly (dinput8.dll in the game
       root and "REFramework entry" at the top of re2_framework_log.txt), and
       that the script is at reframework\autorun\MHR_KeyAltSetting.lua. Search
       the log for "MHR KeyAltSetting" or "INIT ERROR".

    Q: The panel text shows "?" instead of text.
    A: Older REFramework builds (e.g. v1.5.6) embed a font without Chinese glyphs.
       Click "Language: CN" at the top of the panel to switch to English. Recent
       nightly builds (e.g. v1.5.9.1) include a CJK default font and show Chinese
       directly.

    Q: An injected key still shows "????" in the game's key settings.
    A: Make sure "Key names follow game language (replace ?)" is checked and the
       key is in the injected keys list. Untick the option to restore the
       original "????" display.

    Q: In-game key names show as boxes, look unreadable or get clipped.
    A: In-game key names follow the game's display language: SC/TC clients show
       Chinese names, other languages show English short names (e.g. Tilde); if
       the game language cannot be read, the panel's CN/EN setting is used.
       Untick "Key names follow game language (replace ?)" to restore the
       original display, or shorten the name in the KEY_DISP table in the script.

    Q: Saving keys shows an "invalid key" popup.
    A: Make sure "Suppress config error popup" is checked; if it still happens,
       enable Debug log in Troubleshooting and send
       reframework\data\MHR_KeyAltSetting_debug.log for investigation.

6. Uninstall
----------------------------------------------------------------
    Delete reframework\autorun\MHR_KeyAltSetting.lua and
    reframework\data\MHR_KeyAltSetting.json.
