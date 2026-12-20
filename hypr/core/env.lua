-- 环境变量 (ENVIRONMENT VARIABLES)
-- 参考: https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- 默认编辑器
hl.env("EDITOR", "nvim")

-- 语言与区域设置
hl.env("LANG", "zh_TW.UTF-8")
hl.env("LC_ALL", "zh_TW.UTF-8")

-- 输入法 (fcitx5)
hl.env("XMODIFIERS", "@im=fcitx")
-- hl.env("GTK_IM_MODULE", "fcitx")
hl.env("QT_IM_MODULE", "fcitx")

-- 外观主题
hl.env("GTK_THEME", "Adwaita:dark")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

-- 光标尺寸
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- 代理设置 (本机网关入口 17890：proxy-mode on/off 手动切 mihomo selector → sing-box 20122 / 直连)
-- local proxy_host = "192.168.6.5:20122"  -- 局域网备选
local proxy_host = "127.0.0.1:17890"
hl.env("http_proxy", "http://" .. proxy_host)
hl.env("https_proxy", "http://" .. proxy_host)
hl.env("all_proxy", "socks5://" .. proxy_host)
hl.env("no_proxy", "localhost,127.0.0.1,::1")

-- X11 / XWayland 缩放（显示器 scale 均为 1.6）
-- 合成器对显示器做 scale → Wayland 原生程序（GTK/Qt/Electron/Chromium）自动正确。
-- 这里绝不能再设 GDK_SCALE / QT_SCALE_FACTOR：Qt/GTK 在 Wayland 下会把它们乘在
-- 合成器 scale 之上（1.6 x 1.6 = 2.56），FreeCAD / OpenSCAD 异常放大就是这么来的。
--
-- force_zero_scaling 让 XWayland 保持 1:1 物理像素（2560x1440 @96dpi：清晰，但只有
-- 应有大小的 1/1.6）。补救办法是给 XWayland 下发 Xft.dpi = 154（1.6 x 96）：
--   - 生效位置：core/startup.lua 的 `xrdb -merge ~/.Xresources`，
--     值写在 hypr/Xresources（~/.Xresources 是指向它的符号链接，已入库）
--   - 只作用于 X11/XWayland 程序，Wayland 原生程序完全不受影响（与上面的原则一致）
--   - 吃这个值的：Qt5/6（logicalDpi）、Chromium/CEF（device scale factor，原生分辨率渲染，清晰）、
--     Java/JavaFX（screen DPI）、GTK3（字体 DPI）
--   - 钉钉（flatpak，Qt5 外壳 + CEF）实测只认 Xft.dpi：QT_SCALE_FACTOR 和
--     --force-device-scale-factor 都被它自己的 DPI 策略绕过去了，加了也没用
--
-- 仍保留的按程序覆盖（显式值一般是覆盖而非相乘，但加 Xft.dpi 后需复核一遍；
-- 若出现双重放大，把对应覆盖删掉即可，Xft.dpi 已经负责 1.6）：
--   hmcl → HMCL_UI_SCALE=1.6（JavaFX 支持分数）
--   stm32cubemx → sun.java2d.uiScale=2（Java2D 只支持整数，2 比 1.6 大 25%）
--   steam → pkgs.steam.override { extraEnv.GDK_SCALE = "2"; }（GTK 只支持整数）
-- 注意 wechat 不在名单里：4.1 实测是 Wayland 原生，合成器缩放对它已经生效。
-- hl.env("GDK_SCALE", "2")          -- 全局设 = Wayland GTK 也中招；X11 下还只有整数
-- hl.env("QT_SCALE_FACTOR", "1.6")   -- 全局设 = Wayland Qt 双重重缩放
hl.config({ xwayland = { force_zero_scaling = true } })
