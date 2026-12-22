-- ============================================================
-- MHR KeyAltSetting v1.5 —— Monster Hunter Rise / Sunbreak 键位注入 MOD
-- 适配：  MHR Steam 16.0.2.0  +  REFramework v1.5.6+ (Build 26.05.2024)
-- 本mod使用了AI进行制作
-- ============================================================
--
-- ------------------------------------------------------------
-- 一、这个 mod 是干什么的
-- ------------------------------------------------------------
-- 1）让游戏的按键设置中能够使用Alt键绑定操作，并且在游戏里按 Alt 会正常触发对应操作；
-- 2）除此之外还能继续注入任意多个不能在游戏内使用的键。
-- 3）游戏按键设置里，注入的原版没有图标的按键（如波浪键 ~）不再显示问号，而是按游戏显示语言显示键名：
--    简中/繁中客户端显示中文（如「波浪键」），其他语言客户端显示英文短名（如「Tilde」）；
-- 4）mod 自身界面里的按键名（键码速查 / 添加新注入键 / 当前注入键）跟随 CN/EN 选项切换中英文。
-- ------------------------------------------------------------
-- 二、怎么用
-- ------------------------------------------------------------
-- 1) 解压压缩包后将reframework文件夹放到游戏根目录下，游戏根目录可以在游戏的steam界面通过设置-属性-浏览本地文件打开
-- 2) 想绑其他键：按insert键打开reframework菜单 -> KeyAltSetting -> 高级设置 -> 添加新注入键 -> 填入键码 0~254，也可以点 查询键码 打开键码参考窗口里的按钮直接挑选。
-- 3) 回游戏把某个动作绑到你添加的键上并保存。
-- ------------------------------------------------------------
-- 三、实现逻辑
-- ------------------------------------------------------------
-- 1) 枚举层   snow.StmInputManager.InGameMouseKeyBoardKey 里必须有这个键；
--             Alt=18 对应 Menu，LMenu(164)/RMenu(165) 恒为 false，只能判 18。
-- 2) 配置层   snow.StmKeyconfigTableData._PlayerBannedList 里把 18 改成 516
--             （0-based 下标），再清掉相关 5 个 Set；解禁只跟名单有关。
-- 3) UI 输入层 UpdateKey(raw) 才是设置入口（raw = keyCode << 4）；
--            TrySetKey 只做校验/渲染、返回恒 0，不是绑定入口。
-- 4) 保存闸门 get__IsAnyError 等校验方法在 post-hook 里强制返回 sdk.to_ptr(0)，
--            否则一保存就被判「无效按键」并弹窗。
-- 5) 运行时层 每帧往 StmInputManager._InGameInputDevice._kbd_on[18] 写；
--            _kbd_on 是 System.Boolean[255]，下标 = Windows 虚拟键码，
--            只有 0~254 可写（Mouse 类键码 500+ 写不进去）。
--            on/trg/rel/rep/oldon 必须按帧锁存，否则离散动作会漏触发沿。
-- ------------------------------------------------------------
-- ============================================================


local TAG = "[MHR KeyAltSetting]"

local initialized = false
local frame_count = 0
local HEARTBEAT = 120
local LINES = 0
local LINE_CAP = 3000
local LINE_REFILL = 30 * 60      -- 30 秒
local last_refill = 0

    -- keys = 注入键集合：18(Alt) 恒在里面（主体功能），可继续添加多个；上限 = 每帧写入预算 BUDGET_MAX=12。
local CFG = {
    inject = true, noerror = true, cnkey = true, debug = false, mode = 3, proxy = false,
    keys = { 18 }, lang = "cn",
}

local LEN = {
    win_keyref   = { cn = "键码速查",             en = "Key Codes" },
    win_addkey   = { cn = "添加新注入键",         en = "Add Injected Key" },
    f_keycode    = { cn = "键码 0~254",           en = "Key code 0~254" },
    f_add        = { cn = "＋ 添加  ",            en = "+ Add  " },
    f_clear      = { cn = "清零",                 en = "Clear" },
    f_curkeys    = { cn = "当前注入键（",         en = "Injected keys (#" },
    f_curkeystail= { cn = " 个，点整行 = 移除）：", en = ", click a row to remove):" },
    f_inject     = { cn = "启用 Alt 注入",         en = "Enable Alt injection" },
    f_noerror    = { cn = "屏蔽设置校验提示框",   en = "Suppress config error popup" },
    f_keycn      = { cn = "按键名跟随游戏语言（替代问号）", en = "Key names follow game language (replace ?)" },
    f_keysline   = { cn = "★ 注入键（",           en = "Injected keys (#" },
    f_keyslinetail={ cn = " 个）: ",             en = "):" },
    f_adv        = { cn = "高级设置",             en = "Advanced" },
    f_advbtn1    = { cn = "添加新注入键",         en = "Add injected key" },
    f_advbtn2    = { cn = "查询键码",             en = "Look up key code" },
    f_hint0      = { cn = "添加一个新注入键：",   en = "How to add a new injected key:" },
    f_hint1      = { cn = "1 点『添加新注入键』→ 填/点选键码 0~254 →「＋ 添加」，可加多个，点整行移除",
                     en = "1 Click the button above -> type/pick code 0~254 -> press + Add (several allowed, click a row to remove)" },
    f_hint2      = { cn = "2 回游戏『设置→操作→按键设置』，把动作绑到这个键上",
                     en = "2 In game: Settings -> Controls -> Key Settings, bind the action to this key" },
    f_hint3      = { cn = "3 确认上面『启用 Alt 注入』勾着",
                     en = "3 Make sure the Alt injection checkbox above is on" },
    f_hint4      = { cn = "4 保存按键后你新注入的键应该会正常生效",
                     en = "4 After saving, the new key should just work" },
    f_resetarm   = { cn = "★ 再点一次确认重置",   en = "* Click again to confirm" },
    f_reset      = { cn = "恢复默认设置",         en = "Restore defaults" },
    f_diag       = { cn = "排障",                 en = "Troubleshooting" },
    f_proxy      = { cn = "代键模式（动作改绑 N 键的零弹窗方案）", en = "Proxy mode (rebind action to N key)" },
    f_debug      = { cn = "调试日志",             en = "Debug log" },
    f_ovkey      = { cn = "UpdateKey 改写成 18（仅绑定时打不开才勾）", en = "Rewrite UpdateKey to 18 (only if binding fails)" },
    f_modebtn    = { cn = "注入点模式: ",         en = "Inject point: " },
    f_unbanbtn   = { cn = "（点击切换 1-4）",     en = " (click to cycle 1-4)" },
    f_unban      = { cn = "立即执行解禁（对所有注入键）", en = "Unban now (all injected keys)" },
    f_langbtn    = { cn = "Language: ",           en = "Language: " },
    kr_ctrl     = { cn = "── 控制键 ──",           en = "-- Control keys --" },
    kr_alpha    = { cn = "── 主键盘 / 字母 ──",    en = "-- Main / letters --" },
    kr_num      = { cn = "── 小键盘 ──",           en = "-- Numpad --" },
    kr_fn       = { cn = "── 功能键 ──",           en = "-- Function keys --" },
    kr_sym      = { cn = "── 符号键 ──",           en = "-- Symbol keys --" },
    kr_none     = { cn = "未设置",                 en = "None" },
    tip_alt     = { cn = "Alt 主体",               en = "Alt main" },
    tip_has     = { cn = "枚举里有",               en = "In enum: " },
    tip_miss    = { cn = "枚举里查不到",           en = "Not in enum" },
    tip_unsan   = { cn = "枚举未扫",               en = "Enum not scanned" },
}
local function T(k)
    local e = LEN[k]
    if e == nil then return tostring(k) end
    return (CFG.lang == "en") and e.en or e.cn
end
    -- 解析「可能是 LEN 键，也可能是字面标签」的项；必须在绘制时翻译，load 期就存 T() 结果会被语言冻住。
--   必须**绘制时**才翻译：任何在 load 期就把 T() 结果存进表里的写法，
--   切换语言都改不动它（KEYREF 的 4 个分组头 + 未设置就是这么被冻住的）。
local function N(k)
    return LEN[k] ~= nil and T(k) or k
end

local DEFAULTS = {
    inject = true, noerror = true, cnkey = true, debug = false, mode = 3, proxy = false,
    keys = { 18 }, lang = "cn",
}

local DBG_BUF = {}
local DBG_MAX = 8000
local DBG_USE_IO = nil
local DBG_PATH = "MHR_KeyAltSetting_debug.log"
local DBG_JSON = "MHR_KeyAltSetting_debug.json"

local function dbg_append(msg)
    if not CFG.debug then return end
    DBG_BUF[#DBG_BUF + 1] = msg
    if #DBG_BUF > DBG_MAX then
        local keep = {}
        for i = #DBG_BUF - (DBG_MAX // 2), #DBG_BUF do keep[#keep + 1] = DBG_BUF[i] end
        DBG_BUF = keep
    end
end

local function tlog(msg)
    log.info(TAG .. " " .. tostring(msg))
    dbg_append(TAG .. " " .. tostring(msg))
end

local RESET_ARMED = false    -- 重置二次确认（点一次武装，再点一次才生效）

local TD = nil              -- snow.gui.StmGuiKeyconfigWindow
local this_ptr = nil
local this_obj = nil

local ov_updatekey = false  -- 默认关：先看 UPDATEKEY ← 18 是否出现（解禁后原生接受）
local cand = 18

local table_obj = nil
local early_tick = 0

local stm_ptr = nil
local stm_obj = nil
local dev_obj = nil
local dev_td = nil
local ARR = {}
local write_mode = nil

local ALT_KEY = 18
local PROXY_KEY = 78        -- N
local W_KEY = 87

local budget = 0
local BUDGET_MAX = 12

local probe_done = {}

--   PER_KEY[k] = { on, trg, rel, rep, old }，on/trg/rel/rep/oldon **按帧锁存**。
local PER_KEY = {}
local PREV_KEY = {}

local KEY_NAMES = {
    [16] = "Shift", [17] = "Control", [18] = "Menu(Alt)",
    [27] = "Escape", [32] = "Space", [36] = "Home",
    [78] = "N", [87] = "W", [67] = "C", [73] = "I",
    [186] = "Semi", [187] = "Plus", [188] = "Comma", [189] = "Minus",
    [190] = "Period", [191] = "Slash", [192] = "Tilde", [219] = "LBrk",
    [220] = "BSlash", [221] = "RBrk", [222] = "Quote", [223] = "OEM8",
    [226] = "IntlBk",
}

local function klabel(v)
    if KEY_NAMES[v] then return KEY_NAMES[v] .. "(" .. v .. ")" end
    if v >= 65 and v <= 90 then return string.char(v) .. "(" .. v .. ")" end
    return tostring(v)
end

local function refill_log_budget()
    if frame_count - last_refill >= LINE_REFILL then
        last_refill = frame_count
        LINES = 0
    end
end

local function dlog(msg)
    if not CFG.debug then return end
    if LINES >= LINE_CAP then return end
    LINES = LINES + 1
    tlog(msg)
end

-- 节流器：高频但"必须留证"的日志（比如绑定时每帧都会刷的 UpdateKey）
local THROTTLE = {}
local function throttled_tlog(key, msg, frames)
    frames = frames or 30
    local t = THROTTLE[key]
    if t ~= nil and frame_count - t < frames then return end
    THROTTLE[key] = frame_count
    tlog(msg)
end

local function throttled_dlog(key, msg, frames)
    frames = frames or 60
    local t = THROTTLE[key]
    if t ~= nil and frame_count - t < frames then return end
    THROTTLE[key] = frame_count
    dlog(msg)
end

local function to_num(v)
    if v == nil then return nil end
    local t = type(v)
    if t == "boolean" then return v and 1 or 0 end
    if t == "number" then return v end
    local ok, i = pcall(function() return sdk.to_int64(v) end)
    if ok and i ~= nil then return i end
    return nil
end

local function norm32(v)
    if v == nil then return nil end
    if v > 2147483647 then v = v - 4294967296 end
    return v
end

local function type_name_of(o)
    local n = nil
    pcall(function() n = o:get_type_definition():get_full_name() end)
    return n
end

local function field_defs(td)
    local ok, fs = pcall(function() return td:get_fields() end)
    if not ok or not fs then return {} end
    local out = {}
    for _, f in ipairs(fs) do
        local nm = nil
        pcall(function() nm = f:get_name() end)
        if nm then out[#out + 1] = { name = nm, f = f } end
    end
    return out
end

local function method_names(td)
    local ok, ms = pcall(function() return td:get_methods() end)
    if not ok or not ms then return {} end
    local out = {}
    for _, m in ipairs(ms) do
        local nm = nil
        pcall(function() nm = m:get_name() end)
        if nm then out[#out + 1] = nm end
    end
    return out
end

local function elem_num(e)
    if e == nil then return nil end
    if type(e) == "number" then return e end
    if type(e) == "boolean" then return e and 1 or 0 end
    local v = nil
    pcall(function() v = e:get_field("value__") end)
    local n = norm32(to_num(v))
    if n ~= nil then return n end
    local m = nil
    pcall(function() m = e:get_field("mValue") end)
    return norm32(to_num(m))
end

local function read_at(arr, idx)
    if arr == nil then return nil end
    local els = nil
    local okc = pcall(function() els = arr:get_elements() end)
    if not okc or els == nil then return nil end
    local i = 0
    for _, e in ipairs(els) do
        if i == idx then return elem_num(e) end
        i = i + 1
        if i > 400 then break end
    end
    return nil
end

local function read_array(arr, cap)
    if arr == nil then return nil end
    local els = nil
    local okc = pcall(function() els = arr:get_elements() end)
    if not okc or els == nil then return nil end
    local vals = {}
    local i = 0
    for _, e in ipairs(els) do
        i = i + 1
        if i > (cap or 60) then break end
        vals[#vals + 1] = elem_num(e)
    end
    return vals
end

local function fmt_list(arr, cap)
    local v = read_array(arr, cap or 12)
    if v == nil then return "nil" end
    local s = {}
    for i, x in ipairs(v) do s[i] = klabel(x) end
    return "[" .. table.concat(s, " ") .. "]"
end

    -- 只跑一次（不在高频路径）；读失败也容忍。
local ENUM_MEMBERS = nil
-- ENUM_OK：枚举**读成功了**才允许下「查不到」的结论；
-- 否则（枚举读法失败）不能把每个键都误报成"绑不上"。
local ENUM_OK = false
local function scan_enum()
    if ENUM_MEMBERS ~= nil then return ENUM_MEMBERS end
    ENUM_MEMBERS = {}
    ENUM_OK = false
    local td = nil
    pcall(function()
        td = sdk.find_type_definition("snow.StmInputManager.InGameMouseKeyBoardKey")
    end)
    if td == nil then return nil end
    local fs = nil
    pcall(function() fs = td:get_fields() end)
    if fs == nil then return nil end
    -- 读法样板：field:is_static() + field:get_name() + field:get_data(nil)。
    local n = 0
    for i, f in ipairs(fs) do
        local nm, v = nil, nil
        pcall(function()
            nm = f:get_name()
            if f:is_static() then v = f:get_data(nil) end
        end)
        if nm and v ~= nil then
            local num = tonumber(tostring(v))
            if num ~= nil then
                ENUM_MEMBERS[math.floor(num)] = nm
                n = n + 1
                ENUM_OK = true
            end
            if n >= 400 then break end   -- 读够了就停，别把 160 个成员全翻一遍还装箱
        end
    end
    ENUM_MEMBERS["__count"] = n
    local chunks, cur = {}, {}
    for val, nm in pairs(ENUM_MEMBERS) do
        if type(val) == "number" then
            cur[#cur + 1] = val .. "=" .. tostring(nm)
            if #cur >= 40 then chunks[#chunks + 1] = table.concat(cur, " "); cur = {} end
        end
    end
    if #cur > 0 then chunks[#chunks + 1] = table.concat(cur, " ") end
    for _, c in ipairs(chunks) do tlog("ENUMDUMP " .. c) end
    tlog("ENUMSCAN members=" .. n .. " (0 = enum read failed; injection unaffected)"
         .. " 18=" .. tostring(enum_name_of(18))
         .. " 20=" .. tostring(enum_name_of(20))
         .. " 501=" .. tostring(enum_name_of(501)))
    return ENUM_MEMBERS
end
local function enum_name_of(k)
    if ENUM_MEMBERS == nil then return nil end
    return ENUM_MEMBERS[k]
end

local function try_write(arr, want)
    if arr == nil then return nil end
    local ti = nil
    for _, k in ipairs({ 200, 199, 198, 150 }) do
        local cur = read_at(arr, k)
        if cur ~= nil and cur ~= want then ti = k break end
    end
    if ti == nil then ti = 200 end
    local before = read_at(arr, ti)
    local ok1 = pcall(function() arr[ti] = (want == 1) end)
    if ok1 and read_at(arr, ti) == want then
        pcall(function() arr[ti] = (before == 1) end)
        return "direct_bool"
    end
    local ok2 = pcall(function() arr[ti] = want end)
    if ok2 and read_at(arr, ti) == want then
        pcall(function() arr[ti] = (before == 1) end)
        return "direct_num"
    end
    return nil
end

local function set_at(arr, idx, want)
    if arr == nil or write_mode == nil then return false end
    if write_mode == "direct_num" then
        return pcall(function() arr[idx] = want end)
    end
    return pcall(function() arr[idx] = (want == 1) end)
end

local function write_key(idx, on, trg, rel, rep, oldon)
    if idx == nil then return end
    set_at(ARR["_kbd_on"], idx, on)
    if ARR["_kbd_oldon"] then set_at(ARR["_kbd_oldon"], idx, oldon) end
    if ARR["_kbd_trg"] then set_at(ARR["_kbd_trg"], idx, trg) end
    if ARR["_kbd_rel"] then set_at(ARR["_kbd_rel"], idx, rel) end
    if ARR["_kbd_rep"] then set_at(ARR["_kbd_rep"], idx, rep) end
end

local function keys_list()
    if type(CFG.keys) ~= "table" or #CFG.keys == 0 then return { ALT_KEY } end
    return CFG.keys
end

local function has_key(k)
    for _, v in ipairs(keys_list()) do if v == k then return true end end
    return false
end

-- ------------------------------------------------------------
-- 按键双语显示名（v1.4）：mod 界面（键码速查 / 添加新注入键 / 注入键列表）按 CFG.lang 取 cn/en；
-- 游戏内按键设置页（Interpret post-hook，见 kname_label）v1.5 起跟随游戏显示语言：
-- 简中/繁中 -> cn，其余语言 -> en（见 kname_is_cn）。
-- 全部在绘制时按 CFG.lang 取，不在 load 期固化。
-- ------------------------------------------------------------
local KEY_DISP = {
    [0]   = { cn = "未设置",     en = "None" },
    [1]   = { cn = "左键",       en = "LButton" },
    [2]   = { cn = "右键",       en = "RButton" },
    [3]   = { cn = "取消键",     en = "Cancel" },
    [4]   = { cn = "中键",       en = "MButton" },
    [5]   = { cn = "侧键1",      en = "XButton1" },
    [6]   = { cn = "侧键2",      en = "XButton2" },
    [8]   = { cn = "退格键",     en = "Back" },
    [9]   = { cn = "制表键",     en = "Tab" },
    [12]  = { cn = "清除键",     en = "Clear" },
    [13]  = { cn = "回车键",     en = "Enter" },
    [16]  = { cn = "Shift",      en = "Shift" },
    [17]  = { cn = "Ctrl",       en = "Control" },
    [18]  = { cn = "Alt",        en = "Menu(Alt)" },
    [19]  = { cn = "暂停键",     en = "Pause" },
    [20]  = { cn = "大写锁定",   en = "Caps" },
    [21]  = { cn = "假名键",     en = "Kana" },
    [23]  = { cn = "转换键",     en = "Junja" },
    [24]  = { cn = "结束键",     en = "Final" },
    [25]  = { cn = "汉字键",     en = "Hanja" },
    [27]  = { cn = "Esc",        en = "Escape" },
    [28]  = { cn = "转换键",     en = "Convert" },
    [29]  = { cn = "非转换键",   en = "NonConvert" },
    [30]  = { cn = "接受键",     en = "Accept" },
    [31]  = { cn = "模式键",     en = "ModeChange" },
    [32]  = { cn = "空格键",     en = "Space" },
    [33]  = { cn = "上页键",     en = "PgUp" },
    [34]  = { cn = "下页键",     en = "PgDn" },
    [35]  = { cn = "末尾键",     en = "End" },
    [36]  = { cn = "起始键",     en = "Home" },
    [37]  = { cn = "左方向",     en = "Left" },
    [38]  = { cn = "上方向",     en = "Up" },
    [39]  = { cn = "右方向",     en = "Right" },
    [40]  = { cn = "下方向",     en = "Down" },
    [41]  = { cn = "选择键",     en = "Select" },
    [42]  = { cn = "打印键",     en = "Print" },
    [43]  = { cn = "执行键",     en = "Execute" },
    [44]  = { cn = "截屏键",     en = "SnapShot" },
    [45]  = { cn = "插入键",     en = "Ins" },
    [46]  = { cn = "删除键",     en = "Del" },
    [47]  = { cn = "帮助键",     en = "Help" },
    [91]  = { cn = "左Win",      en = "LWin" },
    [92]  = { cn = "右Win",      en = "RWin" },
    [93]  = { cn = "菜单键",     en = "Apps" },
    [95]  = { cn = "睡眠键",     en = "Sleep" },
    [106] = { cn = "小键盘*",    en = "KP*" },
    [107] = { cn = "小键盘+",    en = "KP+" },
    [108] = { cn = "分隔符",     en = "Separator" },
    [109] = { cn = "小键盘-",    en = "KP-" },
    [110] = { cn = "小键盘.",    en = "KP." },
    [111] = { cn = "小键盘/",    en = "KP/" },
    [144] = { cn = "数字锁",     en = "NumLk" },
    [145] = { cn = "滚动锁",     en = "ScrLk" },
    [146] = { cn = "小键盘回车", en = "NumPadEnter" },
    [160] = { cn = "左Shift",    en = "LShift" },
    [161] = { cn = "右Shift",    en = "RShift" },
    [162] = { cn = "左Ctrl",     en = "LCtrl" },
    [163] = { cn = "右Ctrl",     en = "RCtrl" },
    [164] = { cn = "左Alt",      en = "LAlt" },
    [165] = { cn = "右Alt",      en = "RAlt" },
    [186] = { cn = "分号",       en = "Semi" },
    [187] = { cn = "等号",       en = "Plus" },
    [188] = { cn = "逗号",       en = "Comma" },
    [189] = { cn = "减号",       en = "Minus" },
    [190] = { cn = "句号",       en = "Period" },
    [191] = { cn = "斜杠",       en = "Slash" },
    [192] = { cn = "波浪键",     en = "Tilde" },
    [219] = { cn = "左方括号",   en = "LBrk" },
    [220] = { cn = "反斜杠",     en = "BSlash" },
    [221] = { cn = "右方括号",   en = "RBrk" },
    [222] = { cn = "单引号",     en = "Quote" },
    [223] = { cn = "OEM8",       en = "OEM8" },
    [226] = { cn = "国际键",     en = "IntlBk" },
    [254] = { cn = "确定键",     en = "DefinedEnter" },
}
do
    for i = 0, 9 do
        KEY_DISP[48 + i] = { cn = tostring(i), en = tostring(i) }
        KEY_DISP[96 + i] = { cn = "小键盘" .. i, en = "KP" .. i }
    end
    for i = 0, 25 do
        local ch = string.char(65 + i)
        KEY_DISP[65 + i] = { cn = ch, en = ch }
    end
    for i = 1, 24 do
        KEY_DISP[111 + i] = { cn = "F" .. i, en = "F" .. i }
    end
end

    -- mod 界面用：短名（不带键码）/ 带键码名；按 CFG.lang 取 cn/en。
local function kd_short(k, fallback)
    local e = KEY_DISP[k]
    if e ~= nil then return (CFG.lang == "cn") and e.cn or e.en end
    if fallback ~= nil then return fallback end
    return klabel(k)
end

local function kd_label(k)
    local e = KEY_DISP[k]
    if e ~= nil then
        local nm = (CFG.lang == "cn") and e.cn or e.en
        return nm .. "(" .. tostring(k) .. ")"
    end
    return klabel(k)
end

    -- Interpret 在 0~254 内实际有映射的键（反编译 switch）；其余键都会落到后备字符串（问号）。
local INTERPRET_OK = {}
do
    for _, k in ipairs({ 0, 8, 9, 13, 16, 17, 18, 20, 27, 32, 33, 34, 35, 36, 37, 38, 39, 40,
                         45, 46, 146, 187, 189 }) do
        INTERPRET_OK[k] = true
    end
    local function mark(a, b) for i = a, b do INTERPRET_OK[i] = true end end
    mark(48, 57)    -- 0-9
    mark(65, 90)    -- A-Z
    mark(96, 107)   -- 小键盘 0-9 / * +（108 Separator 无映射）
    mark(109, 123)  -- 小键盘 - . / 与 F1-F12
end

local KNAME_CACHE = {}
local function kname_managed(s)
    s = tostring(s)
    local c = KNAME_CACHE[s]
    if c ~= nil then return c.ptr end
    if sdk == nil then return nil end
    local ok, ms = pcall(function() return sdk.create_managed_string(s) end)
    if not ok or ms == nil then return nil end
    pcall(function() ms:add_ref() end)
    local okp, ptr = pcall(function() return sdk.to_ptr(ms) end)
    if not okp or ptr == nil then ptr = ms end
    KNAME_CACHE[s] = { ms = ms, ptr = ptr }
    return ptr
end

local KNAME_STACK = {}
local KNAME_LOGGED = {}

local function kname_read_id(v)
    if v == nil then return nil end
    local n = norm32(to_num(v))
    if n ~= nil and n >= 0 and n <= 599 then return n end
    local ok, f = pcall(function() return v:get_field("value__") end)
    if ok and f ~= nil then
        local m = norm32(to_num(f))
        if m ~= nil and m >= 0 and m <= 599 then return m end
    end
    return nil
end

-- ------------------------------------------------------------
-- 游戏显示语言（v1.5）：游戏内按键名跟随游戏显示语言，不再固定中文。
--   snow.gui.OptionManager:getDisplayLanguage() 返回 via.Language（Int32 枚举，REF 以 number 返回）：
--     0 Japanese / 1 English / 2 French / 3 Italian / 4 German / 5 Spanish / 6 Russian /
--     7 Polish / 8 Dutch / 9 Portuguese / 10 PortugueseBr / 11 Korean /
--     12 TransitionalChinese / 13 SimplelifiedChinese / 21 Arabic ...
--   12/13（繁中/简中）-> KEY_DISP[k].cn；其余语言 -> KEY_DISP[k].en（ASCII 短名，替代原版「？？？？」）。
--   读不到游戏语言（单例未就绪 / 调用失败）时退回面板语言 CFG.lang：cn -> 中文，en -> 英文。
-- ------------------------------------------------------------
local KNAME_CN_LANG = { [12] = true, [13] = true }
local KNAME_LANG = nil          -- 最近一次读到的 via.Language 数值
local KNAME_LANG_AT = -1000000  -- 上次读取的帧号（每 600 帧重读一次，游戏内切语言不会一直用旧值）

local function read_game_lang()
    local om = nil
    local okg = pcall(function() om = sdk.get_managed_singleton("snow.gui.OptionManager") end)
    if not okg or om == nil then return nil end
    local okc, v = pcall(function() return om:call("getDisplayLanguage()") end)
    if not okc or v == nil then return nil end
    if type(v) == "number" then return math.floor(v) end
    local okf, f = pcall(function() return v:get_field("value__") end)
    if okf and f ~= nil then
        local n = norm32(to_num(f))
        if n ~= nil then return n end
    end
    return nil
end

local function kname_is_cn()
    if frame_count - KNAME_LANG_AT >= 600 then
        KNAME_LANG_AT = frame_count
        local n = read_game_lang()
        if n ~= nil and n ~= KNAME_LANG then
            KNAME_LANG = n
            tlog("KNAME gamelang=" .. tostring(n) .. " label=" .. (KNAME_CN_LANG[n] and "cn" or "en"))
        end
    end
    if KNAME_LANG == nil then return CFG.lang ~= "en" end
    return KNAME_CN_LANG[KNAME_LANG] == true
end

local function kname_label(k)
    if INTERPRET_OK[k] then return nil end
    local e = KEY_DISP[k]
    if e ~= nil then
        if kname_is_cn() then return e.cn end
        return e.en
    end
    return klabel(k)
end

local function hook_keyname()
    local ktd, km = nil, nil
    pcall(function() ktd = sdk.find_type_definition("snow.gui.StmKeyInterpreter") end)
    if ktd ~= nil then pcall(function() km = ktd:get_method("Interpret") end) end
    if km == nil then
        tlog("KNAME hook Interpret=method-not-found")
        return false
    end
    local ok = pcall(function()
        sdk.hook(km,
            function(args)
                local id = nil
                pcall(function() id = kname_read_id(args[2]) or kname_read_id(args[3]) end)
                KNAME_STACK[#KNAME_STACK + 1] = id or -1
            end,
            function(retval)
                local raw = table.remove(KNAME_STACK)
                local id = (raw ~= nil and raw >= 0) and raw or nil
                if id == nil or not CFG.cnkey or not has_key(id) then return retval end
                local lbl = kname_label(id)
                if lbl == nil then return retval end
                local ptr = kname_managed(lbl)
                if ptr == nil then return retval end
                if not KNAME_LOGGED[id] then
                    KNAME_LOGGED[id] = true
                    tlog("KNAME " .. klabel(id) .. " -> " .. lbl)
                end
                return ptr
            end)
    end)
    tlog("KNAME hook Interpret=" .. tostring(ok))
    return ok
end

local function sample_keys()
    for _, k in ipairs(keys_list()) do
        local okd, d = pcall(function() return reframework:is_key_down(k) end)
        local on = (okd and d) and 1 or 0
        local prev = PREV_KEY[k] or 0
        PER_KEY[k] = {
            on = on,
            trg = (on == 1 and prev == 0) and 1 or 0,   -- 按下沿
            rel = (on == 0 and prev == 1) and 1 or 0,   -- 抬起沿
            rep = (on == 1 and prev == 1) and 1 or 0,   -- 长按重复
            old = prev,
        }
        PREV_KEY[k] = on
    end
end

local function flush_debug_log()
    if #DBG_BUF == 0 then return end
    local lines = DBG_BUF
    local stamp = frame_count
    pcall(function() stamp = os.date("%Y-%m-%d %H:%M:%S") end)
    local header = "== [MHR KeyAltSetting] debug session @ " .. tostring(stamp)
        .. " frames=" .. tostring(frame_count)
        .. " keys=" .. tostring(#keys_list())
        .. " table=" .. tostring(table_obj ~= nil)
        .. " mode=" .. tostring(CFG.mode)
        .. " inject=" .. tostring(CFG.inject)
        .. " noerr=" .. tostring(CFG.noerror)
        .. " proxy=" .. tostring(CFG.proxy) .. " =="
    if DBG_USE_IO ~= false then
        local ok, f = pcall(function() return io.open(DBG_PATH, "a") end)
        if ok and f then
            local wrote = pcall(function()
                f:write(header .. "\n")
                for _, l in ipairs(lines) do f:write(l .. "\n") end
                f:write("[end of flush]\n")
                f:close()
            end)
            if wrote then
                DBG_BUF = {}
                log.info(TAG .. " DBGFLUSH -> " .. DBG_PATH .. " (" .. #lines .. " lines)")
                return
            end
            pcall(function() f:close() end)
        end
        DBG_USE_IO = false
    end
    pcall(function() json.dump_file(DBG_JSON, { header = header, lines = lines }) end)
    DBG_BUF = {}
    log.info(TAG .. " DBGFLUSH -> " .. DBG_JSON .. " (io unavailable) (" .. #lines .. " lines)")
end

local function rotate_debug_log()
    if DBG_USE_IO == false then return end
    local ok, f = pcall(function() return io.open(DBG_PATH, "r") end)
    if not ok or not f then return end
    local content = nil
    pcall(function() content = f:read("*a") end)
    pcall(function() f:close() end)
    if type(content) ~= "string" or content == "" then return end
    local mark = TAG .. " debug capture started @ frame="
    local last = nil
    local pos = 1
    while true do
        local s, e = string.find(content, mark, pos, true)
        if not s then break end
        last = s
        pos = e + 1
    end
    if last == nil or last <= 1 then return end
    local keep = content:sub(last)
    local ok2, w = pcall(function() return io.open(DBG_PATH, "w") end)
    if ok2 and w then
        pcall(function() w:write(keep); w:close() end)
    end
end

local function set_debug(v)
    CFG.debug = v
    if v then
        pcall(rotate_debug_log)
        DBG_BUF = {}
        dbg_append(TAG .. " debug capture started @ frame=" .. tostring(frame_count))
    else
        DBG_BUF[#DBG_BUF + 1] = TAG .. " debug capture stopped @ frame=" .. tostring(frame_count)
        pcall(flush_debug_log)
    end
end

local function apply_all()
    if not CFG.inject then return end
    if budget >= BUDGET_MAX then return end
    if CFG.proxy then
        budget = budget + 1
        local s = PER_KEY[PROXY_KEY] or { on = 0, trg = 0, rel = 1, rep = 0, old = 0 }
        write_key(PROXY_KEY, s.on, s.trg, s.rel, s.rep, s.old)
        return
    end
    -- 多键：一轮给每个键各 1 次写入机会（一次 write_key 写 5 个数组 = 1 份预算）
    for _, k in ipairs(keys_list()) do
        if budget >= BUDGET_MAX then break end
        local s = PER_KEY[k]
        if s == nil then s = { on = 0, trg = 0, rel = 0, rep = 0, old = 0 } end
        budget = budget + 1
        write_key(k, s.on, s.trg, s.rel, s.rep, s.old)
    end
end

-- ---------------- 解禁 ----------------
local function patch_list(obj, name, target, replacement)
    local arr = nil
    pcall(function() arr = obj:get_field(name) end)
    if arr == nil then return false end
    local before = read_array(arr, 60)
    if before == nil then return false end
    local idx = nil
    for i, v in ipairs(before) do if v == target then idx = i end end
    if idx == nil then return true end
    local inst = nil
    pcall(function() inst = sdk.create_instance("snow.StmInputManager.InGameMouseKeyBoardKey") end)
    if inst == nil then return false end
    pcall(function() inst:set_field("value__", replacement) end)
    for _, k in ipairs({ idx - 1, idx }) do
        if k >= 0 then
            pcall(function() arr[k] = inst end)
            local after = read_array(arr, 60)
            if after ~= nil and after[idx] ~= target then
                dlog("PATCH " .. name .. " * " .. klabel(target) .. " -> "
                     .. klabel(replacement) .. " idx=" .. k)
                return true
            end
        end
    end
    dlog("PATCH " .. name .. " FAILED")
    return false
end

--   key=要解禁的键码；silent=true 表示"表里没有它就直接跳过"
local function do_unban(key, silent)
    key = tonumber(key) or ALT_KEY
    if table_obj == nil then return false end
    local arr = nil
    pcall(function() arr = table_obj:get_field("_PlayerBannedList") end)
    local had = false
    local vals = read_array(arr, 60)
    if vals ~= nil then
        for _, v in ipairs(vals) do if v == key then had = true end end
    end
    if had then
        patch_list(table_obj, "_PlayerBannedList", key, 516)
    elseif silent then
        return true
    end
    local lines = {}
    for _, sname in ipairs({
        "_PlayerBannedSet", "_PlayerRedundantSet",
        "_UIBannedSet", "_UIRedundantSet", "_IgnoredKeySet",
    }) do
        local set = nil
        pcall(function() set = table_obj:get_field(sname) end)
        if set ~= nil then
            local _, has = pcall(function() return set:call("Contains", key) end)
            if has == true then
                pcall(function() return set:call("Remove", key) end)
                local _, got = pcall(function() return set:call("Contains", key) end)
                lines[#lines + 1] = sname .. "=" .. tostring(got)
            end
        end
    end
    dlog("UNBAN " .. klabel(key) .. " done had=" .. tostring(had) .. " | "
         .. table.concat(lines, " "))
    return true
end

local function unban_all()
    local any = false
    for _, k in ipairs(keys_list()) do
        if do_unban(k, false) then any = true end
    end
    return any
end

-- 只有拿到真正的 StmKeyconfigTableData 才算数
local function is_table_data(o)
    if o == nil then return false end
    local n = type_name_of(o)
    if n and string.find(n, "StmKeyconfigTableData", 1, true) then return true end
    return false
end

local function grab_table_from(obj, src)
    if obj == nil or table_obj ~= nil then return false end
    local okv, v = pcall(function()
        local td = obj:get_type_definition()
        local m = td:get_method("get__Table")
        if m then return m:call(obj) end
        return nil
    end)
    if okv and is_table_data(v) then
        table_obj = v
        tlog("TABLE * captured via " .. src .. " type=" .. tostring(type_name_of(v)))
        pcall(dump_table, v)
        unban_all()
        return true
    end
    return false
end

--   "为什么这个键绑不上"可能不止 _PlayerBannedList 一处闸门，
--   得先看见表里到底还藏着哪些 List/Set，才能判断该打哪一扇门。
local function dump_table(obj)
    if obj == nil then return end
    local fds = field_defs(obj:get_type_definition())
    local out = {}
    for _, fd in ipairs(fds) do
        local okv, v = pcall(function() return fd.f:get_data(obj) end)
        if okv and v ~= nil then
            local tn = type_name_of(v)
            local cell = fd.name .. "<" .. tostring(tn) .. ">"
            if tn then
                local tail = string.sub(tn, -2)
                if tail == "[]" then
                    local vals = read_array(v, 14)
                    if vals ~= nil then
                        local s = {}
                        for _, x in ipairs(vals) do s[#s + 1] = tostring(x) end
                        cell = cell .. "=[" .. table.concat(s, " ") .. "]"
                    end
                elseif tail == "Set" or tail == "set" then
                    local _, has = pcall(function() return v:get_elements() end)
                    local cnt = "?"
                    if has then pcall(function() cnt = tostring(v:get_count()) end) end
                    cell = cell .. "{n=" .. tostring(cnt) .. "}"
                end
            end
            out[#out + 1] = cell
        end
    end
    for i = 1, #out, 3 do
        local chunk = {}
        for j = i, math.min(i + 2, #out) do chunk[#chunk + 1] = out[j] end
        tlog("TBLDUMP " .. table.concat(chunk, " "))
    end
    tlog("TBLDUMP fields=" .. #out)
end

local SYSTEM_TYPES = {
    "snow.data.StmKeyconfigSystem",
    "snow.StmKeyconfigSystem",
}

local function try_early_unban()
    if table_obj ~= nil then return true end
    for _, tn in ipairs(SYSTEM_TYPES) do
        local ok, obj = pcall(function() return sdk.get_managed_singleton(tn) end)
        if ok and obj ~= nil then
            if not probe_done[tn] then
                probe_done[tn] = true
                local tds = {}
                for _, fd in ipairs(field_defs(obj:get_type_definition())) do
                    local okv, v = pcall(function() return fd.f:get_data(obj) end)
                    local tn2 = (okv and v ~= nil) and type_name_of(v) or nil
                    tds[#tds + 1] = fd.name .. "<" .. tostring(tn2) .. ">"
                end
                dlog("PROBE " .. tn .. " fields: " .. table.concat(tds, "  "))
                grab_table_from(obj, tn)     -- 顺手试 getter
            end
            if table_obj == nil then
                for _, fd in ipairs(field_defs(obj:get_type_definition())) do
                    local okv, v = pcall(function() return fd.f:get_data(obj) end)
                    if okv and is_table_data(v) then
                        table_obj = v
                        tlog("TABLE * captured from " .. tn .. "." .. fd.name)
                        unban_all()
                        return true
                    end
                end
            end
        elseif not probe_done[tn] then
            probe_done[tn] = true
            dlog("PROBE " .. tn .. " singleton not found")
        end
    end
    -- 兜底：窗口 this 已抓到就走原路（get__Table）
    if table_obj == nil and this_obj ~= nil then grab_table_from(this_obj, "window") end
    return table_obj ~= nil
end

-- ---------------- 设备 ----------------
local function should_write(name)
    if CFG.mode == 4 then return true end
    if CFG.mode == 1 then return name == "updateDeviceInput" end
    if CFG.mode == 2 then return name == "update" end
    return name == "updateDeviceInput" or name == "update"
end

local function grab_device()
    if stm_obj == nil and stm_ptr ~= nil then
        pcall(function() stm_obj = sdk.to_managed_object(stm_ptr) end)
    end
    if stm_obj == nil then return false end
    local d = nil
    for _, fd in ipairs(field_defs(stm_obj:get_type_definition())) do
        if fd.name == "_InGameInputDevice" then
            local okv, v = pcall(function() return fd.f:get_data(stm_obj) end)
            if okv and v ~= nil then d = v end
        end
    end
    if d == nil then return false end
    dev_obj = d
    pcall(function() dev_td = d:get_type_definition() end)

    for _, fd in ipairs(field_defs(dev_td)) do
        local okv, v = pcall(function() return fd.f:get_data(d) end)
        if okv and type(v) == "userdata" then
            local atn = nil
            pcall(function() atn = type_name_of(v) end)
            if atn and string.sub(atn, -2) == "[]" then ARR[fd.name] = v end
        end
    end
    if write_mode == nil and ARR["_kbd_on"] ~= nil then
        write_mode = try_write(ARR["_kbd_on"], 1)
        dlog("WTEST writeMode=" .. tostring(write_mode))
    end

    local ms = method_names(dev_td)
    local hooked = 0
    for _, n in ipairs(ms) do
        local m = nil
        pcall(function() m = dev_td:get_method(n) end)
        if m then
            local ok = pcall(function()
                sdk.hook(m,
                    function(args) end,
                    function(retval)
                        if should_write(n) then apply_all() end
                        return retval
                    end)
            end)
            if ok then hooked = hooked + 1 end
        end
    end
    dlog("DEVHOOK hooked=" .. hooked .. "/" .. #ms .. " mode=" .. CFG.mode)
    return true
end

-- ---------------- Hook ----------------
-- 窗口实例方法：args[2] = this
local function attach_win(nm, pre, post)
    local m = nil
    pcall(function() m = TD:get_method(nm) end)
    if not m then return false end
    return pcall(function()
        sdk.hook(m,
            function(args)
                if this_ptr == nil then
                    this_ptr = to_num(args[2])
                    pcall(function() this_obj = sdk.to_managed_object(args[2]) end)
                end
                if pre then pre(args) end
            end,
            function(retval)
                if post then
                    local r = post(retval)
                    if r ~= nil then return r end
                end
                return retval
            end)
    end)
end

-- 任意类型（可能静态，不碰 args）的校验方法：可选强制返回 sdk.to_ptr(0)
local function attach_check(td, nm, force, tag)
    if td == nil then return false end
    local m = nil
    pcall(function() m = td:get_method(nm) end)
    if not m then return false end
    return pcall(function()
        sdk.hook(m,
            function(args) end,
            function(retval)
                local rv = norm32(to_num(retval))
                if force and CFG.noerror then
                    throttled_dlog("ERRCHK_" .. tag .. "." .. nm,
                        "ERRCHK " .. tag .. "." .. nm .. " -> " .. tostring(rv) .. " [FORCED 0]")
                    return sdk.to_ptr(0)
                end
                throttled_dlog("ERRCHK_" .. tag .. "." .. nm,
                    "ERRCHK " .. tag .. "." .. nm .. " -> " .. tostring(rv))
                return retval
            end)
    end)
end

local ERR_METHODS = {
    "get__IsAnyError", "IsAnyError",
    "IsConfigDataError", "CheckError", "CheckErrorAll",
    "HasError", "IsError",
}

local function hook_min()
    local ok0 = attach_win(".ctor", function(args) end)

    -- 每帧 do_unban 会刷出几百条噪音，改成每 2 秒一次；新键由 ADDKEY 当场解禁。
    local ok1 = attach_win("ManualUpdate", function(args)
        if table_obj == nil then
            try_early_unban()
        elseif frame_count % 120 == 0 then
            pcall(do_unban, true)
        end
    end)

    -- UpdateKey / TrySetKey：绑定时游戏侧唯一的活口，必须留证。
    -- raw 是 keyCode << 4，所以同时打印解码后的 key = raw >> 4。
    local ok2 = attach_win("UpdateKey", function(args)
        local ok4, orig = pcall(function() return norm32(to_num(args[3])) end)
        if not ok4 then return end
        local raw = orig or -1
        local key = raw % 16 == 0 and (raw // 16) or nil
        throttled_tlog("UPDATEKEY", "UPDATEKEY <- raw=" .. raw
            .. " key=" .. tostring(key) .. " " .. klabel(orig or -1), 12)
        if ov_updatekey and orig ~= nil and orig ~= cand then
            pcall(function() args[3] = sdk.to_ptr(cand) end)
            dlog("  OV " .. orig .. " -> " .. cand)
        end
    end)
    local ok2b = attach_win("TrySetKey", function(args)
        local okv, v = pcall(function() return norm32(to_num(args[3])) end)
        if not okv then return end
        local key = v % 16 == 0 and (v // 16) or nil
        throttled_tlog("TRYSETKEY", "TRYSETKEY <- raw=" .. tostring(v)
            .. " key=" .. tostring(key) .. " " .. klabel(v), 30)
    end)

    -- 保存闸门 + 启动校验诊断
    local ok3 = attach_win("get__IsAnyError", nil, function(retval)
        if CFG.noerror then
            throttled_dlog("ERRCHK_win", "ERRCHK window.get__IsAnyError -> FORCED 0")
            return sdk.to_ptr(0)
        end
        return nil
    end)

    -- 跨类型强制无错：窗口 + 表数据类型 + 系统类型
    local extra_tds = {}
    local function add_td(name)
        local okv, td = pcall(function() return sdk.find_type_definition(name) end)
        if okv and td then extra_tds[#extra_tds + 1] = { td = td, tag = name } end
    end
    add_td("snow.StmKeyconfigTableData")
    add_td("snow.data.StmKeyconfigTableData")
    add_td("snow.data.StmKeyconfigSystem")
    add_td("snow.StmKeyconfigSystem")
    if TD then extra_tds[#extra_tds + 1] = { td = TD, tag = "window" } end

    local forced = {}
    for _, e in ipairs(extra_tds) do
        for _, nm in ipairs({ "get__IsAnyError", "IsConfigDataError", "CheckError", "CheckErrorAll" }) do
            local r = attach_check(e.td, nm, true, e.tag)
            if r then
                forced[#forced + 1] = e.tag .. "." .. nm
            end
        end
    end

    dlog("WINHOOK ctor=" .. tostring(ok0)
         .. " ManualUpdate=" .. tostring(ok1)
         .. " UpdateKey=" .. tostring(ok2)
         .. " TrySetKey=" .. tostring(ok2b)
         .. " IsAnyError=" .. tostring(ok3)
         .. " FORCED(" .. #forced .. "): " .. table.concat(forced, " "))

    local std = nil
    pcall(function() std = sdk.find_type_definition("snow.StmInputManager") end)
    if std then
        local mu = nil
        pcall(function() mu = std:get_method("update") end)
        if mu then
            pcall(function()
                sdk.hook(mu,
                    function(args)
                        if stm_ptr == nil then
                            stm_ptr = to_num(args[2])
                            pcall(function() stm_obj = sdk.to_managed_object(args[2]) end)
                        end
                    end,
                    function(retval) return retval end)
            end)
        end
        dlog("STMHOOK update=" .. tostring(mu ~= nil))
    end
end

    -- 三个页面都能画：Script Settings(args) / Script Generated UI(imgui) / 主界面浮窗。
-- 三个页面都能画：Script Settings(args) / Script Generated UI(imgui) / 主界面浮窗(on_imgui)
local UI_FLAGS = { du = "no-api", iu = "unused" }
local UI_SHOW_KEYREF = false      -- （旧名，已改 UI_WIN_KEYREF；保留只为不误引用）
local UI_DRAW_ERR = 0             -- 绘制期异常计数（只记前 3 次，避免日志刷屏）

local CFG_FILE = "MHR_KeyAltSetting.json"

local function save_cfg()
    pcall(function() json.dump_file(CFG_FILE, CFG) end)
end

--   返回 true 表示真的重置了（调用方负责打日志）。
local function reset_defaults()
    for k, v in pairs(DEFAULTS) do
        if k == "keys" then
            CFG.keys = { 18 }
        else
            CFG[k] = v
        end
    end
    ov_updatekey = false          -- 改写开关是独立全局，不在 CFG 里，必须单独还原
    UI_WIN_ADDKEY = false
    UI_WIN_KEYREF = false
    PENDING_KEY = 18
    RESET_ARMED = false
    save_cfg()
    tlog("RESET * defaults restored: inject=on suppressErr=on keycn=on debugLog=off proxy=off "
         .. "injectPoint=" .. tostring(CFG.mode) .. " injectedKey=Alt(18)")
    pcall(unban_all)              -- 还原后立刻对注入键重新解禁，别留残缺状态
    return true
end

local function load_cfg()
    local okv, s = pcall(function() return json.load_file(CFG_FILE) end)
    if okv and type(s) == "table" then
        local bools = { inject = 1, noerror = 1, cnkey = 1, proxy = 1, debug = 1, custom = 1 }
        for k in pairs(bools) do
            if type(s[k]) == "boolean" then CFG[k] = s[k] end
        end
        if type(s.ov_updatekey) == "boolean" then ov_updatekey = s.ov_updatekey end
        if type(s.mode) == "number" and s.mode >= 1 and s.mode <= 4 then CFG.mode = s.mode end
        if s.lang == "en" or s.lang == "cn" then CFG.lang = s.lang end   -- ★ v12 语言
        if type(s.keys) == "table" then
            for _, v in ipairs(s.keys) do
                local n = tonumber(v)
                if n and n >= 0 and n <= 254 then
                    CFG.keys[#CFG.keys + 1] = math.floor(n)
                end
            end
        end
        -- 兼容旧版单键配置（custom + customKey）
        if s.custom == true then
            local n = tonumber(s.customKey)
            if n and n >= 0 and n <= 254 and math.floor(n) ~= ALT_KEY then
                CFG.keys[#CFG.keys + 1] = math.floor(n)
            end
        end
    end
    -- 防御：集合必须合法 / 去重 / **必须含 18**（Alt 是主体，任何情况下删不掉）
    if type(CFG.keys) ~= "table" or #CFG.keys == 0 then CFG.keys = { ALT_KEY } end
    local seen = {}
    local out = {}
    for _, k in ipairs(CFG.keys) do
        if k >= 0 and k <= 254 and not seen[k] then
            seen[k] = true
            out[#out + 1] = k
        end
    end
    if not seen[ALT_KEY] then out[#out + 1] = ALT_KEY end
    CFG.keys = out
end

    -- 键码速查：短标签 + 4 列网格，窗口不超长。
    -- 只能写 0~254：_kbd_on 是 System.Boolean[255]，下标 = Windows 虚拟键码。
    -- 游戏枚举里 Mouse 类键码（如 MOUSE_L=501）超出 0~254，写不进去。
-- 每条 = { 键码, 短标签 }；-1 = 分组标题（不画按钮）。
    -- 分组头 / 未设置这些列存的是 LEN 的 key，不是翻译好的文案（见上 N()）。
--   加载期先跑 T() 会被语言"冻住"（见 N()），切英文后这些行还是中文 ⇒ 变成 ???
local KEYREF = {
    { -1, "kr_ctrl" },
    { 0, "kr_none" }, { 8, "Back" }, { 9, "Tab" }, { 13, "Enter" },
    { 16, "Shift" }, { 17, "Ctrl" }, { 18, "Alt" }, { 19, "Break" },
    { 20, "Caps" }, { 27, "Esc" }, { 32, "Space" },
    { 33, "PgUp" }, { 34, "PgDn" }, { 35, "End" }, { 36, "Home" },
    { 37, "Left" }, { 38, "Up" }, { 39, "Right" }, { 40, "Down" },
    { 45, "Ins" }, { 46, "Del" }, { 91, "LWin" }, { 92, "RWin" },
    { 93, "Apps" }, { 144, "NumLk" }, { 145, "ScrLk" },
    { -1, "kr_alpha" },
    { 48, "0" }, { 49, "1" }, { 50, "2" }, { 51, "3" },
    { 52, "4" }, { 53, "5" }, { 54, "6" }, { 55, "7" },
    { 56, "8" }, { 57, "9" }, { 65, "A" }, { 66, "B" },
    { 67, "C" }, { 68, "D" }, { 69, "E" }, { 70, "F" },
    { 71, "G" }, { 72, "H" }, { 73, "I" }, { 74, "J" },
    { 75, "K" }, { 76, "L" }, { 77, "M" }, { 78, "N" },
    { 79, "O" }, { 80, "P" }, { 81, "Q" }, { 82, "R" },
    { 83, "S" }, { 84, "T" }, { 85, "U" }, { 86, "V" },
    { 87, "W" }, { 88, "X" }, { 89, "Y" }, { 90, "Z" },
    { -1, "kr_sym" },
    { 186, "Semi" }, { 187, "Plus" }, { 188, "Comma" }, { 189, "Minus" },
    { 190, "Period" }, { 191, "Slash" }, { 192, "Tilde" }, { 219, "LBrk" },
    { 220, "BSlash" }, { 221, "RBrk" }, { 222, "Quote" }, { 223, "OEM8" },
    { 226, "IntlBk" },
    { -1, "kr_num" },
    { 96, "KP0" }, { 97, "KP1" }, { 98, "KP2" }, { 99, "KP3" },
    { 100, "KP4" }, { 101, "KP5" }, { 102, "KP6" }, { 103, "KP7" },
    { 104, "KP8" }, { 105, "KP9" }, { 106, "KP*" }, { 107, "KP+" },
    { 109, "KP-" }, { 110, "KP." }, { 111, "KP/" },
    { -1, "kr_fn" },
    { 112, "F1" }, { 113, "F2" }, { 114, "F3" }, { 115, "F4" },
    { 116, "F5" }, { 117, "F6" }, { 118, "F7" }, { 119, "F8" },
    { 120, "F9" }, { 121, "F10" }, { 122, "F11" }, { 123, "F12" },
}

    -- 两个弹窗的开关：运行时变量，不落盘。
local UI_WIN_ADDKEY = false
local UI_WIN_KEYREF = false
local PENDING_KEY = 18     -- 「添加新注入键」窗口里待添加的键码

    -- 4 个一行（n%4≠0 才 same_line）；分组头前后各 new_line 独占一行。
local function add_key(k)
    k = tonumber(k)
    if k == nil then return "Invalid key code (0~254)" end
    k = math.floor(k)
    if k < 0 or k > 254 then return "Range must be 0~254" end
    if has_key(k) then return "This key is already in the injected list" end
    if #keys_list() >= BUDGET_MAX then
        return "Max simultaneous keys " .. BUDGET_MAX .. " keys (per-frame write budget used up)"
    end
    CFG.keys[#CFG.keys + 1] = k
    save_cfg()
    pcall(unban_all)        -- ★ 新键当场解禁并打日志（日志里搜 ADDKEY / UNBAN）
    tlog("ADDKEY * " .. klabel(k) .. " (now " .. #CFG.keys .. " injected keys)")
    return nil
end

local function remove_key(k)
    if k == ALT_KEY then return false end     -- Alt 主体，删不掉
    local out = {}
    for _, v in ipairs(CFG.keys) do if v ~= k then out[#out + 1] = v end end
    CFG.keys = out
    save_cfg()
    tlog("DELKEY - " .. klabel(k) .. " (left " .. #CFG.keys .. " keys)")
    return true
end

    -- 本机 imgui 有 same_line、没有 columns ⇒ 用 same_line 排 4 列。
local function draw_keyref()
    if not UI_WIN_KEYREF then return end
    local ok = pcall(function()
    -- 把 begin_window 的返回值赋回开关，否则每帧都拿 true 去 begin，点右上角 × 关了又弹回来。
        --   否则每帧都拿 true 去 begin ⇒ 点右上角 × 关了又弹回来。
        UI_WIN_KEYREF = imgui.begin_window(T("win_keyref"), UI_WIN_KEYREF, 0)
        if UI_WIN_KEYREF then
            local n = 0
            for _, e in ipairs(KEYREF) do
                if e[1] == -1 then
                    if imgui.new_line then imgui.new_line() end
                    imgui.text("  " .. N(e[2]))    -- ★ v14：绘制时才翻译（T 在 load 期已被快照）
                    if imgui.new_line then imgui.new_line() end
                    n = 0
                else
                    local nm = kd_short(e[1], N(e[2]))
                    local lbl = nm .. "-" .. e[1]
                    if imgui.button(lbl) then
                        PENDING_KEY = e[1]
                        tlog("KEYPICK -> " .. klabel(e[1]) .. " (" .. e[1] .. ")")
                    end
                    n = n + 1
                    if n % 4 ~= 0 then imgui.same_line() end
                end
            end
            imgui.end_window()
        end
    end)
    if not ok then UI_WIN_KEYREF = false end
end

-- 添加新注入键：一个窗口里加**多个**键
local function draw_addkey_win()
    if not UI_WIN_ADDKEY then return end
    local ok = pcall(function()
        UI_WIN_ADDKEY = imgui.begin_window(T("win_addkey"), UI_WIN_ADDKEY, 0)
        if UI_WIN_ADDKEY then
            if imgui.input_text then
                local ch, val = imgui.input_text(T("f_keycode"), tostring(PENDING_KEY))
                if ch then
                    local n = tonumber(string.match(tostring(val), "%d+"))
                    if n then PENDING_KEY = math.floor(n) end
                end
            end
            if imgui.button(T("f_add") .. kd_label(PENDING_KEY)) then
                local err = add_key(PENDING_KEY)
                if err then tlog("ADDKEY FAIL " .. tostring(err)) end
            end
            imgui.same_line()
            if imgui.button(T("f_clear")) then PENDING_KEY = 0 end

            imgui.text(T("f_curkeys") .. #keys_list() .. T("f_curkeystail"))
            for _, k in ipairs(keys_list()) do
                local isAlt = (k == ALT_KEY)
                local en = enum_name_of(k)
                local tip
                if isAlt then
                    tip = T("tip_alt")
                elseif en ~= nil then
                    tip = (CFG.lang == "cn") and T("tip_has") or (T("tip_has") .. en)
                else
                    tip = ENUM_OK and T("tip_miss") or T("tip_unsan")
                end
                if imgui.button((isAlt and "*" or "-") .. " " .. kd_label(k) .. " [" .. tip .. "]") then
                    if isAlt then
                        tlog("KEEP  " .. klabel(k) .. " is the Alt main key, cannot be removed")
                    elseif remove_key(k) then
                        tlog("REMOVED " .. klabel(k))
                    end
                end
                imgui.same_line()
            end

            imgui.end_window()
        end
    end)
    if not ok then UI_WIN_ADDKEY = false end
end

local function draw_panel()
    -- setter 缺省写进 CFG；ov_updatekey 是独立全局（不在 CFG 里），必须走 setter
    local function row(label, cur, key, setter)
        local changed, val = imgui.checkbox(label, cur)
        if changed then
            if setter then setter(val) else CFG[key] = val end
            save_cfg()
        end
        return changed, val
    end
    local function bad(where)
        UI_DRAW_ERR = UI_DRAW_ERR + 1
        if UI_DRAW_ERR <= 3 then
            tlog("DRAW-ERR at [" .. where .. "] #" .. UI_DRAW_ERR
                 .. " (group skipped, tree stays balanced)")
        end
    end

    -- 顶层：默认收起 ⇒ 菜单里只占一个折叠节点。
    if imgui.tree_node("KeyAltSetting") then
        local ok1 = pcall(function()
            if imgui.button(T("f_langbtn") .. (CFG.lang == "en" and "EN" or "CN")) then
                CFG.lang = (CFG.lang == "en") and "cn" or "en"
                save_cfg()
                tlog("LANG -> " .. tostring(CFG.lang))
            end

            row(T("f_inject"), CFG.inject, "inject")
            row(T("f_noerror"), CFG.noerror, "noerror")
            row(T("f_keycn"), CFG.cnkey, "cnkey")
            local ks = {}
            for i, k in ipairs(keys_list()) do ks[i] = kd_label(k) end
            imgui.text(T("f_keysline") .. #ks .. T("f_keyslinetail") .. table.concat(ks, "  "))
        end)
        if not ok1 then bad("common") end

    -- 二级：高级设置（默认收起）⇒「添加新注入键」+「查询键码」。
        if imgui.tree_node(T("f_adv")) then
            local ok2 = pcall(function()
                if imgui.button(T("f_advbtn1")) then
                    UI_WIN_ADDKEY = true
                end
                imgui.same_line()
                if imgui.button(T("f_advbtn2")) then
                    UI_WIN_KEYREF = true
                end
                imgui.text(T("f_hint0"))
                imgui.text(T("f_hint1"))
                imgui.text(T("f_hint2"))
                imgui.text(T("f_hint3"))
                imgui.text(T("f_hint4"))

                if imgui.button(RESET_ARMED and T("f_resetarm") or T("f_reset")) then
                    if RESET_ARMED then
                        if reset_defaults() then RESET_ARMED = false end
                    else
                        RESET_ARMED = true
                        tlog("RESET armed, click the reset button once more to apply")
                    end
                end
            end)
            if not ok2 then bad("advanced") end
    -- 三级：排障（默认收起）。
            if imgui.tree_node(T("f_diag")) then
                local ok3 = pcall(function()
                    row(T("f_debug"), CFG.debug, "debug", set_debug)
                    row(T("f_proxy"), CFG.proxy, "proxy")
                    row(T("f_ovkey"), ov_updatekey, "ov_updatekey",
                        function(v) ov_updatekey = v end)
                    if imgui.button(T("f_modebtn") .. tostring(CFG.mode) .. T("f_unbanbtn")) then
                        CFG.mode = CFG.mode + 1
                        if CFG.mode > 4 then CFG.mode = 1 end
                        save_cfg()
                    end
                    if imgui.button(T("f_unban")) then
                        pcall(unban_all)
                    end
                end)
                if not ok3 then bad("diag") end
                imgui.tree_pop()
            end
    -- 无论上面是否抛错，这棵都必须关掉，否则整棵菜单树平衡被破坏。
            imgui.tree_pop()
        end
        imgui.tree_pop()
    end
    -- 两个弹窗与面板在同一个 on_draw_ui 回调里画。
    draw_addkey_win()
    draw_keyref()
end

local function setup_ui()
    load_cfg()
    if CFG.debug then
        pcall(rotate_debug_log)
        dbg_append(TAG .. " debug capture started @ frame=" .. tostring(frame_count))
    end
    -- 只注册 on_draw_ui，避免 on_imgui 重复绘制。
    if re.on_draw_ui then
        local ok, err = pcall(function()
            re.on_draw_ui(function() draw_panel() end)
        end)
        UI_FLAGS.du = ok and "ok" or ("FAIL:" .. tostring(err))
    end
    if re.on_imgui then UI_FLAGS.iu = "available(not used)" end
    -- 换掉 on_script_settings 后必须自己落盘。
    if re.on_config_save then
        pcall(function() re.on_config_save(function()
            save_cfg()
            if CFG.debug then pcall(flush_debug_log) end
        end) end)
    end
    if re.on_script_reset then
        pcall(function() re.on_script_reset(function() pcall(flush_debug_log) end) end)
    end
    tlog("UIFLAG ScriptGeneratedUI=" .. UI_FLAGS.du .. " on_imgui=" .. UI_FLAGS.iu)
end

local function init()
    tlog("INIT begin - v2: no hotkey / REFramework menu panel / early unban")
    pcall(function() TD = sdk.find_type_definition("snow.gui.StmGuiKeyconfigWindow") end)
    if not TD then tlog("FATAL: StmGuiKeyconfigWindow not found") return end
    hook_min()
    pcall(hook_keyname)
    pcall(try_early_unban)
    pcall(scan_enum)
    tlog("INIT keys=" .. #keys_list() .. " (" .. klabel(ALT_KEY) .. ")"
         .. " enum=" .. tostring(ENUM_MEMBERS and ENUM_MEMBERS["__count"] or "?"))

    local ui = "UIFLAG ScriptGeneratedUI=" .. tostring(UI_FLAGS.du)
        .. " on_imgui=" .. tostring(UI_FLAGS.iu)
    local any = (UI_FLAGS.du == "ok") or (UI_FLAGS.iu == "ok")
    tlog("INIT end - no hotkey;" .. ui)
    if not any then
        tlog("UIWARN menu panel not registered (switches invisible); functionality intact,"
             .. "all defaults on (inject=on / suppressErr=on / debug=off)")
    end
end

setup_ui()

re.on_frame(function()
    if not initialized then
        initialized = true
        local ok, err = pcall(init)
        if not ok then tlog("INIT ERROR: " .. tostring(err)) end
        return
    end
    frame_count = frame_count + 1
    budget = 0
    pcall(refill_log_budget)

    if dev_obj == nil and stm_obj ~= nil then pcall(grab_device) end

    -- 启动期：每 60 帧尝试提前解禁，直到拿到 _Table（并在解禁前持续压住校验）。
    if table_obj == nil then
        early_tick = early_tick + 1
        if early_tick % 60 == 0 then pcall(try_early_unban) end
    end

    local okd = pcall(sample_keys)
    if not okd then tlog("SAMPLE ERROR: " .. tostring(okd)) end

    apply_all()

    -- 注入实证：任何注入键真被按下时留一条（证明 _kbd_on[k] 写进去了）。
    for _, k in ipairs(keys_list()) do
        local s = PER_KEY[k]
        if s and s.on == 1 then
            throttled_tlog("KEYDOWN",
                "KEYDOWN * " .. klabel(k) .. " on=" .. tostring(read_at(ARR["_kbd_on"], k))
                .. " trg=" .. tostring(read_at(ARR["_kbd_trg"], k))
                .. " inject=" .. tostring(CFG.inject), 60)
        end
    end

    if CFG.debug and frame_count % HEARTBEAT == 0 then
        local a = ARR["_kbd_on"]
        local ks = keys_list()
        local ksTxt, onTxt = {}, {}
        for i, k in ipairs(ks) do
            ksTxt[i] = klabel(k)
            onTxt[i] = tostring(k) .. "=" .. tostring(a and read_at(a, k) or "?")
        end
        tlog("HB table=" .. tostring(table_obj ~= nil)
             .. " keys=[" .. table.concat(ksTxt, " ") .. "]"
             .. " " .. table.concat(onTxt, " ")
             .. " alt=" .. tostring(PER_KEY[ALT_KEY] and PER_KEY[ALT_KEY].on or 0)
             .. " inject=" .. tostring(CFG.inject)
             .. " mode=" .. CFG.mode .. " noerr=" .. tostring(CFG.noerror)
             .. " proxy=" .. tostring(CFG.proxy))
    end

    if CFG.debug and frame_count % 600 == 0 then
        pcall(flush_debug_log)
    end
end)
