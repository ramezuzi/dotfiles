-- Experimental ui2 (replaces the builtin message + cmdline presentation).
-- Nvim 0.13 renamed some config keys and moved others to 'messagesopt':
--   msg.target      -> msg.targets
--   msg.cmd.height  -> messagesopt maxheight (percent of 'lines')
--   msg.msg.timeout -> messagesopt timeout (ms)
local ok, ui2 = pcall(require, 'vim._core.ui2')
if ok then
    ui2.enable({
        enable = true,
        msg = {
            targets = 'cmd',
            pager = { height = 0.5 },
            dialog = { height = 0.5 },
            msg = { height = 0.5 },
        },
    })
    -- Keep the default items (hit-enter, progress in cmdline) and add the
    -- former ui2 keys. "hit-enter" (or wait:{ms}) is required.
    vim.opt.messagesopt = 'hit-enter,history:500,progress:c,maxheight:50,timeout:4500'
end

require("sethy.core")
require("sethy.pack")
require("sethy.commands")
require("current-theme")
