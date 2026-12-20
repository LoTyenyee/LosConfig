-- 通用悬浮窗口错位排布 (CASCADE FLOATING WINDOWS)
-- window_rule 的 move 是静态坐标, 无法按已打开窗口数量递增;
-- 这里监听 window.open, 按「显示器 + 工作区 + 匹配组」内已有窗口数计算阶梯偏移。
--
-- 用法 (在 apps/rules.lua 中):
--   local cascade = require("features.cascade")
--
--   -- 自动 float 并参与错位悬浮
--   cascade.float({
--       name  = "my-figures",
--       match = { initial_class = "my-figure-app" },
--       -- step_x / step_y / slots 可省略, 使用下方默认值
--   })
--
--   -- 已自行声明 hl.window_rule({ match = ..., float = true }) 时:
--   cascade.add({
--       name  = "my-figures",
--       match = { class = "^my-figure-app$" },
--   })
--
-- match 字段支持 class / initial_class / title / initial_title / xwayland,
-- 字符串按 Lua pattern 匹配 (支持 negative: 前缀与 (?i) 忽略大小写),
-- 也可用 predicate = function(w) ... return true/false end 做自定义判断。

local DEFAULTS = {
    step_x = 46, -- 每个新窗口相对上一个的 X 错位
    step_y = 38, -- Y 错位
    slots  = 8,  -- 一轮最多错位 8 个, 之后回到起点重新叠放
}

local M = {}

local entries   = {}
local next_id   = 0
local installed = false

local MATCH_FIELDS = {
    class         = "class",
    initial_class = "initial_class",
    title         = "title",
    initial_title = "initial_title",
    xwayland      = "xwayland",
}

local function value_matches(value, expected)
    if type(expected) == "boolean" then
        return value == expected
    elseif type(expected) == "string" then
        if value == nil then return false end
        value = tostring(value)

        if expected:sub(1, 9) == "negative:" then
            return not value_matches(value, expected:sub(10))
        end

        local pat = expected
        local case_insensitive = false
        if pat:find("(?i)", 1, true) ~= nil then
            case_insensitive = true
            pat = pat:gsub("%(%?i%)", "")
        end
        if case_insensitive then
            value = value:lower()
            pat   = pat:lower()
        end

        local ok, res = pcall(string.find, value, pat)
        if ok then
            return res ~= nil
        end
        return value == pat
    end
    return value == expected
end

local function entry_matches(entry, w)
    if w == nil then return false end

    if entry.predicate ~= nil then
        local ok, res = pcall(entry.predicate, w)
        if not ok or not res then return false end
    end

    if entry.match ~= nil then
        for key, expected in pairs(entry.match) do
            local field = MATCH_FIELDS[key]
            if field == nil then return false end
            if not value_matches(w[field], expected) then return false end
        end
    end

    return true
end

local function find_entry(w)
    for _, entry in ipairs(entries) do
        if entry_matches(entry, w) then
            return entry
        end
    end
    return nil
end

local function reserved_top(mon)
    if type(mon.reserved) == "table" then
        return mon.reserved.top or mon.reserved[2] or 0
    elseif type(mon.reserved) == "number" then
        return mon.reserved
    end
    return 0
end

local function cascade_window(w, entry)
    local mon = w.monitor
    local ws_name = w.workspace ~= nil and w.workspace.name or nil

    -- 统计同屏、同工作区、同匹配组中已存在的浮动窗口数
    local existing = 0
    for _, other in ipairs(hl.get_windows()) do
        if other.address ~= w.address
            and other.mapped
            and other.floating
            and other.monitor ~= nil and other.monitor.name == mon.name
            and (ws_name == nil or (other.workspace ~= nil and other.workspace.name == ws_name))
        then
            local other_entry = find_entry(other)
            if other_entry ~= nil and other_entry.group == entry.group then
                existing = existing + 1
            end
        end
    end

    -- 取窗口尺寸 (逻辑坐标; 兼容 table 的不同字段命名, 取不到则退化为固定锚点)
    local win_w, win_h = nil, nil
    if type(w.size) == "table" then
        win_w = w.size.x or w.size.w or w.size.width
        win_h = w.size.y or w.size.h or w.size.height
    end

    -- 显示器 width/height 是物理像素, 除以 scale 得到逻辑布局尺寸
    local scale = mon.scale or 1
    local mon_w = math.floor((mon.width or 1600) / scale + 0.5)
    local mon_h = math.floor((mon.height or 900) / scale + 0.5)
    local mon_x = mon.x or 0
    local mon_y = mon.y or 0

    -- 顶部预留区 (状态栏), 避免窗口钻到 bar 底下; IPC 数组顺序为 左/上/右/下
    local top_reserved = reserved_top(mon)
    local usable_y = top_reserved
    local usable_h = math.max(0, mon_h - top_reserved)

    local local_x, local_y
    if win_w ~= nil and win_h ~= nil and win_w > 0 and win_h > 0 then
        local avail_w = math.max(0, mon_w - win_w)
        local avail_h = math.max(0, usable_h - win_h)
        local slots_x = math.min(entry.slots, math.max(1, math.floor(avail_w / entry.step_x) + 1))
        local slots_y = math.min(entry.slots, math.max(1, math.floor(avail_h / entry.step_y) + 1))
        local slots   = math.min(slots_x, slots_y)
        local slot    = existing % slots

        -- 让整组错位窗口围绕可用区域中心排布, 避免最右边/最下面出屏
        local span_x = (slots - 1) * entry.step_x
        local span_y = (slots - 1) * entry.step_y
        local base_x = math.max(0, (mon_w - win_w - span_x) / 2)
        local base_y = usable_y + math.max(0, (usable_h - win_h - span_y) / 2)
        local_x = math.floor(base_x + slot * entry.step_x)
        local_y = math.floor(base_y + slot * entry.step_y)
    else
        local slot = existing % entry.slots
        local_x = math.floor(mon_w * 0.12 + slot * entry.step_x)
        local_y = math.floor(usable_y + usable_h * 0.10 + slot * entry.step_y)
    end

    -- move 分派器使用全局布局坐标, 需要加回显示器原点 (多屏可为负)
    hl.dispatch(hl.dsp.window.move({
        window   = w,
        x        = mon_x + local_x,
        y        = mon_y + local_y,
        relative = false,
    }))
end

local function on_window_open(w)
    if w == nil or not w.floating or w.monitor == nil then return end
    local entry = find_entry(w)
    if entry == nil then return end
    cascade_window(w, entry)
end

local function register(spec)
    if type(spec) ~= "table" then
        error("cascade: spec must be a table")
    end
    if spec.match == nil and spec.predicate == nil then
        error("cascade: spec requires match or predicate")
    end
    if spec.match ~= nil and type(spec.match) ~= "table" then
        error("cascade: match must be a table")
    end
    if spec.predicate ~= nil and type(spec.predicate) ~= "function" then
        error("cascade: predicate must be a function")
    end

    next_id = next_id + 1
    local entry = {
        id        = next_id,
        name      = spec.name,
        match     = spec.match,
        predicate = spec.predicate,
        step_x    = spec.step_x or DEFAULTS.step_x,
        step_y    = spec.step_y or DEFAULTS.step_y,
        slots     = spec.slots  or DEFAULTS.slots,
    }
    entry.group = spec.group or spec.name or ("cascade-" .. entry.id)

    if entry.step_x <= 0 or entry.step_y <= 0 or entry.slots < 1 then
        error("cascade: step_x, step_y must be > 0 and slots >= 1")
    end

    entries[#entries + 1] = entry

    if not installed then
        installed = true
        hl.on("window.open", on_window_open)
    end

    return entry
end

-- 登记一个已经自行用 window_rule 浮动过的窗口组
function M.add(spec)
    return register(spec)
end

-- 声明规则: 自动添加 float = true 的 window_rule 并登记错位排布
-- spec.rule 可附加其他 window_rule 效果 (例如 size、persistent_size 等)
function M.float(spec)
    if type(spec) ~= "table" then
        error("cascade.float: spec must be a table")
    end
    if type(spec.match) ~= "table" then
        error("cascade.float: spec.match must be a table")
    end

    local rule = {}
    if spec.rule ~= nil then
        if type(spec.rule) ~= "table" then
            error("cascade.float: spec.rule must be a table")
        end
        for key, value in pairs(spec.rule) do
            rule[key] = value
        end
    end
    rule.match = spec.match
    rule.float = true

    hl.window_rule(rule)
    return register(spec)
end

function M.defaults()
    return {
        step_x = DEFAULTS.step_x,
        step_y = DEFAULTS.step_y,
        slots  = DEFAULTS.slots,
    }
end

return M
