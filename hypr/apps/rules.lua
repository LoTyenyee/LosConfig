-- 窗口与工作区规则 (WINDOW & WORKSPACE RULES)
-- 参考: https://wiki.hypr.land/Configuring/Basics/Window-Rules/
--       https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

local apps    = require("apps.defs")
local cascade = require("features.cascade")

-- ═══════════════════════════════════════════════════════════════════════════
-- 1. 系统底层与合成器修复
-- ═══════════════════════════════════════════════════════════════════════════

-- 忽略所有应用的 maximize 请求
hl.window_rule({
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- 修复 XWayland 的拖拽假死/黑框问题
hl.window_rule({
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- 终端防手抖: 打开后 200ms 内不可快速关闭
hl.window_rule({
    match        = { class = "^.*(?i)" .. apps.terminal .. ".*$" },
    no_close_for = 200,
})

-- ═══════════════════════════════════════════════════════════════════════════
-- 2. 特殊工作区外观样式 (边框色与动态透明度)
-- ═══════════════════════════════════════════════════════════════════════════

-- 特殊工作区辨识边框色 (Catppuccin 主题色: magic/Z=红, maho/X=绿, mofa/C=蓝)
-- 注意: 此处刻意不设 opacity, 透明度完全由 core/look.lua 的全局 decoration 决定
hl.window_rule({
    match        = { workspace = "special:magic" },
    border_color = "rgba(f38ba8dd)",
})
hl.window_rule({
    match        = { workspace = "special:maho" },
    border_color = "rgba(a6e3a1dd)",
})
hl.window_rule({
    match        = { workspace = "special:mofa" },
    border_color = "rgba(89b4fadd)",
})

-- ═══════════════════════════════════════════════════════════════════════════
-- 3. 系统工具与配置面板 (默认居中悬浮)
-- ═══════════════════════════════════════════════════════════════════════════

-- Fcitx5 配置器
hl.window_rule({
    match  = { class = "org.fcitx.fcitx5-config-qt" },
    float  = true,
    center = true,
    size   = "monitor_w*0.3 monitor_h*0.6",
})

-- 任务管理器 (Mission Center)
hl.window_rule({
    match  = { class = "io.missioncenter.MissionCenter" },
    float  = true,
    center = true,
    size   = "monitor_w*0.75 monitor_h*0.75",
})

-- ═══════════════════════════════════════════════════════════════════════════
-- 4. 媒体、查看器与实用工具
-- ═══════════════════════════════════════════════════════════════════════════

-- 截图钉窗 (Ctrl+D 区域截图，居中悬浮并钉住)
hl.window_rule({
    match    = { class = "pinshot" },
    float    = true,
    pin      = true,
    center   = true,
    max_size = "monitor_w*0.8 monitor_h*0.8",
})

-- 图片查看器
hl.window_rule({
    match  = { class = "^.*(?i)" .. apps.imageViewr .. ".*$" },
    float  = true,
    center = true,
})

-- 视频播放器
hl.window_rule({
    match  = { class = "^.*(?i)" .. apps.videoViewr .. ".*$" },
    float  = true,
    center = true,
})

-- 文件管理器
hl.window_rule({
    match  = { class = "^.*(?i)" .. apps.fileManager .. ".*$" },
    float  = true,
    center = true,
})

-- 压缩包管理器
hl.window_rule({
    match  = { initial_class = "^org.kde.ark$" },
    float  = true,
    center = true,
})

-- Motrix Next (下载管理器)
hl.window_rule({
    match  = { initial_class = "rayburst" },
    float  = true,
    center = true,
    size   = "monitor_w*0.6 monitor_h*0.7",
})

-- ═══════════════════════════════════════════════════════════════════════════
-- 5. 聊天与游戏子窗口 (仅弹窗浮动，主界面保持平铺)
-- ═══════════════════════════════════════════════════════════════════════════

-- Steam 子窗口
hl.window_rule({
    match  = { class = "steam", title = "negative:^Steam$" },
    float  = true,
    center = true,
})

-- Telegram 弹窗
hl.window_rule({
    match  = { class = "org.telegram.desktop", title = "negative:^Telegram$" },
    float  = true,
    center = true,
})

-- 微信子窗口
hl.window_rule({
    match  = { class = "wechat", title = "negative:^微信$" },
    float  = true,
    center = true,
})

-- QQ 子窗口
hl.window_rule({
    match  = { class = "QQ", title = "negative:^QQ$" },
    float  = true,
    center = true,
})

-- Alma
hl.window_rule({
    match  = { initial_class = "alma", initial_title = "negative:Alma" },
    float  = true,
    center = true,
})

-- GFB
hl.window_rule({
    match  = { initial_title = "GUI.for.SingBox" },
    float  = true,
    center = true,
    size   = "monitor_w*0.6 monitor_h*0.7",
})

-- mat figure (Syslab): 浮动并按已打开图窗数量自动错位悬浮
cascade.float({
    name  = "matplotlib",
    match = { initial_class = "matplotlib" },
})
