require("blink.cmp").setup({
    fuzzy = {
        -- Use the Rust matcher when the installer has built it; otherwise
        -- blink falls back to its Lua implementation without breaking.
        implementation = "rust",
    },
    -- keymaps 
    keymap = { preset = "default" },

    -- editor insert mode completions
    completion = {
        menu = {
            auto_show = true, -- show on type
        },
        documentation = {
            auto_show = true, -- show function signature / docs 
        },
        ghost_text = {
            enabled = true,
            show_with_menu = true,
        },
    },

    -- cmdline completions
    cmdline = {
        enabled = true,
        keymap = { preset = "cmdline" },
        completion = {
            menu = { auto_show = true },
        },
    },

    sources = {
        default = { "lsp", "path", "buffer", "snippets" },
        providers = {
            lsp = {
                opts = {
                    tailwind_color_icon = "󱓻"  -- or "󱓻" if you prefer the nerd font icon
                }
            }
        }
    },

    appearance = {
        use_nvim_cmp_as_default = false,
        nerd_font_variant = "mono",
    },

    snippets = {
        preset = "luasnip"
    },
})

require("luasnip.loaders.from_vscode").lazy_load() -- load friendly snippets collection

