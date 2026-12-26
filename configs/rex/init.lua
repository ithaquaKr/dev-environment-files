-- Rex configuration entry point.
-- Docs: https://www.superlogical.com/rex/docs/customize/config
-- Reload after editing:  rex config reload   (or Reload Config in the palette)
-- Validate without applying:  rex config check

require("actions")    -- custom actions (command palette + bindable)
require("keys")       -- keyboard shortcuts (tmux-style ctrl+s prefix)
require("popup")      -- popup terminals (cmd+j)
require("modes")      -- key modes (resize)
require("hosts")      -- other Rex servers to connect to
require("autostart")  -- background `rex do` scripts

-- >>> leaf >>>
-- Managed by `leaf rex install`; `leaf rex uninstall` removes it.
-- plugin: f20f6874e5632524
dofile("/Users/ithaqua/.config/rex/plugins/leaf/init.lua").setup({ bin = { "/opt/homebrew/bin/leaf" } })
-- open: document classic extensions:fd19da63781f056d
-- <<< leaf <<<
