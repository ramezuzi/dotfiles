local flash = require("flash")

flash.setup({
    modes = {
        -- Keep normal / and ? search unchanged unless <C-s> is pressed.
        search = { enabled = false },
        -- Enhance f/F/t/T with labels when there are multiple matches.
        char = { enabled = true },
    },
})

-- s: type a few characters, then a label to jump directly to that location.
vim.keymap.set({ "n", "x", "o" }, "s", flash.jump, { desc = "Flash jump" })
-- S: select a function/class/block using Treesitter labels.
vim.keymap.set({ "n", "x", "o" }, "S", flash.treesitter, { desc = "Flash Treesitter selection" })
-- Operator-pending remote jump, e.g. ds followed by a label to delete remotely.
vim.keymap.set("o", "r", flash.remote, { desc = "Flash remote operation" })
vim.keymap.set({ "x", "o" }, "R", flash.treesitter_search, { desc = "Flash Treesitter search" })
-- During / or ?, toggle labeled search matches.
vim.keymap.set("c", "<C-s>", flash.toggle, { desc = "Toggle Flash search" })
