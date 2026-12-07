-- lua/sethy/plugins/neoscroll.lua
-- Smooth, Neovide-style scrolling.
--
-- Neovide animates in pixels with a critically damped spring over 0.3s. A
-- terminal can only scroll whole lines, so the goal here is a fast, constant
-- line rate instead of a spring curve. The named Neoscroll easings are all
-- ease-out curves that give the final line a very long delay (for a half-page
-- scroll the last line alone can take ~90ms), which reads as a stutter. The
-- implicit "linear" easing keeps every line at the same interval, which is the
-- smoothest result a terminal can produce.

-- Neovide already animates every scroll itself. Running Neoscroll inside the
-- GUI would animate the same motion twice, so leave the keys native there and
-- let Neovide handle the smoothing.
if vim.g.neovide then
    return
end

local neoscroll = require("neoscroll")

-- ~12ms per line: a half page lands around 130-150ms, which feels immediate
-- but still reads as motion.
local function duration_for(lines)
    return math.max(60, math.floor(lines * 12))
end

neoscroll.setup({
    mappings = {}, -- custom mappings below
    hide_cursor = false, -- keep the block cursor visible like Neovide
    stop_eof = true,
    respect_scrolloff = false,
    cursor_scrolls_alone = true,
    duration_multiplier = 1.0,
    easing = "linear",
    performance_mode = false,
    ignored_events = { "WinScrolled", "CursorMoved" },
})

local function map(keys, rhs, desc)
    vim.keymap.set({ "n", "v", "x" }, keys, rhs, { silent = true, desc = desc })
end

map("<C-d>", function()
    neoscroll.ctrl_d({ duration = duration_for(vim.wo.scroll), easing = "linear" })
end, "Smooth half-page down (Neoscroll)")

map("<C-u>", function()
    neoscroll.ctrl_u({ duration = duration_for(vim.wo.scroll), easing = "linear" })
end, "Smooth half-page up (Neoscroll)")

map("<C-f>", function()
    neoscroll.ctrl_f({ duration = duration_for(vim.fn.winheight(0)), easing = "linear" })
end, "Smooth full-page down (Neoscroll)")

map("<C-b>", function()
    neoscroll.ctrl_b({ duration = duration_for(vim.fn.winheight(0)), easing = "linear" })
end, "Smooth full-page up (Neoscroll)")

map("<C-y>", function()
    neoscroll.scroll(-0.1, { move_cursor = false, duration = 60, easing = "linear" })
end, "Smooth scroll up (Neoscroll)")

map("<C-e>", function()
    neoscroll.scroll(0.1, { move_cursor = false, duration = 60, easing = "linear" })
end, "Smooth scroll down (Neoscroll)")

map("zt", function()
    neoscroll.zt({ half_win_duration = 90, easing = "linear" })
end, "Smooth scroll cursor line to top (Neoscroll)")

map("zz", function()
    neoscroll.zz({ half_win_duration = 90, easing = "linear" })
end, "Smooth scroll cursor line to center (Neoscroll)")

map("zb", function()
    neoscroll.zb({ half_win_duration = 90, easing = "linear" })
end, "Smooth scroll cursor line to bottom (Neoscroll)")
