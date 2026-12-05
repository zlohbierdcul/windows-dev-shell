-- windows-dev-shell: OPTIONAL WezTerm configuration (the default terminal is Windows Terminal).
-- Loaded via the user environment variable WEZTERM_CONFIG_FILE, which install.ps1
-- sets only when WezTerm is installed (scoop install extras/wezterm).
-- Changes here apply immediately (WezTerm reloads its config automatically).

local wezterm = require('wezterm')
local config = wezterm.config_builder()

local msys2_root = (os.getenv('DEVSHELL_MSYS2_ROOT') or 'C:\\msys64'):gsub('\\', '/')
local docker_distro = os.getenv('DEVSHELL_DOCKER_DISTRO') or 'docker-engine'

-- MSYS2 UCRT64 login shell, started without the cmd.exe wrapper (msys2_shell.cmd):
--   MSYSTEM=UCRT64          -> UCRT64 environment (/ucrt64/bin in PATH)
--   CHERE_INVOKING=1        -> stay in the start directory instead of cd ~
--   MSYS2_PATH_TYPE=inherit -> keep the Windows PATH (Scoop tools, docker.exe, ...)
local msys2_ucrt64 = {
  msys2_root .. '/usr/bin/env.exe',
  'MSYSTEM=UCRT64',
  'CHERE_INVOKING=1',
  'MSYS2_PATH_TYPE=inherit',
  '/usr/bin/bash',
  '--login',
}

config.default_prog = msys2_ucrt64
config.default_cwd = wezterm.home_dir

-- Right-click the "+" in the tab bar to open this menu.
config.launch_menu = {
  { label = 'MSYS2 UCRT64 (bash)', args = msys2_ucrt64 },
  { label = 'PowerShell', args = { 'powershell.exe', '-NoLogo' } },
  { label = 'Docker distro (WSL)', args = { 'wsl.exe', '-d', docker_distro } },
}

config.font = wezterm.font_with_fallback({ 'FiraCode Nerd Font', 'Cascadia Mono', 'Consolas' })
config.font_size = 11.0
config.color_scheme = 'Tokyo Night'
config.use_fancy_tab_bar = false
config.window_padding = { left = 6, right = 6, top = 4, bottom = 4 }
config.audible_bell = 'Disabled'
config.scrollback_lines = 20000

-- Optional machine-specific overrides: ~/.wezterm.local.lua returning function(config)
local ok, local_overrides = pcall(dofile, wezterm.home_dir .. '/.wezterm.local.lua')
if ok and type(local_overrides) == 'function' then
  local_overrides(config)
end

return config
