require("sniprun").setup({
    -- Show stdout/stderr in a split and successful results as virtual text.
    display = {
        "Classic",
        "VirtualTextOk",
        "VirtualTextErr",
    },
})

-- Visual mode: run only the selected lines/code.
vim.keymap.set("v", "<leader>sr", ":SnipRun<CR>", {
    silent = true,
    desc = "Run selected code (SnipRun)",
})

-- Normal mode: run the entire current file.
vim.keymap.set("n", "<leader>sf", ":%SnipRun<CR>", {
    silent = true,
    desc = "Run whole file (SnipRun)",
})
