local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

-- Solarized Dark Higher Contrast, same palette as ghostty
config.colors = {
  foreground = '#9cc2c3',
  background = '#001e27',
  cursor_bg = '#f34b00',
  cursor_border = '#f34b00',
  cursor_fg = '#002831',
  selection_bg = '#003748',
  selection_fg = '#7a8f8e',
  ansi = { '#002831', '#d11c24', '#6cbe6c', '#a57706', '#2176c7', '#c61c6f', '#259286', '#eae3cb' },
  brights = { '#006488', '#f5163b', '#51ef84', '#b27e28', '#178ec8', '#e24d8e', '#00b39e', '#fcf4dc' },
}

config.font = wezterm.font 'Fira Code Nerd Font'
config.font_size = 18

config.hide_tab_bar_if_only_one_tab = true
config.window_padding = { left = 2, right = 2, top = 2, bottom = 2 }

config.keys = {
  { key = 'Enter', mods = 'SHIFT', action = act.SendString '\x1b\r' },
  { key = 'PageUp', mods = 'CTRL', action = act.DisableDefaultAssignment },
  { key = 'PageDown', mods = 'CTRL', action = act.DisableDefaultAssignment },
}

return config
