-- ddesk-specific Hyprland configuration
-- Customize monitor layout, hardware-specific settings, etc.

-- Monitor configuration
-- Use `hyprctl monitors all` to list available monitors
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
local monitorLeft = "DP-3"
local monitorRight = "DP-4"

hl.monitor({ output = monitorRight, mode = "3840x2160", position = "0x0", scale = 1.5 })
hl.monitor({ output = monitorLeft, mode = "3840x2160", position = "auto-left", scale = 1.5 })

for i = 1, 10 do
    hl.workspace_rule({ workspace = tostring(i), monitor = monitorLeft, default = i == 1 })
    hl.workspace_rule({ workspace = tostring(i + 10), monitor = monitorRight, default = i == 1 })
end
