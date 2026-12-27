require("sniprun").setup({
    -- "Classic" echoed results into the shared command-line area, which ui2
    -- styles with MsgArea: its background is the terminal's, and fixing it
    -- there would restyle every other message in Neovim. Instead let
    -- SnipRun open its own floating window ("TempFloatingWindow"): floats
    -- draw on the NormalFloat popup surface (the same one as Pmenu, fff and
    -- FloatBorder), so only SnipRun's output gets the popup background and
    -- everything else keeps the transparent terminal background. Results
    -- also repeat as virtual text on the ran lines.
    display = {
        "TempFloatingWindow",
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
