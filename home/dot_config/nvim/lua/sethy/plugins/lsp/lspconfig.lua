-- NOTE: LSP load progress (one bottom-right notification, Snacks-owned)
-- Servers report $/progress while indexing. Combine every active server/token
-- into one notification that updates in place, then hide it once loading ends.
-- There is no per-server "is ready" popup; surviving progress ends silently.
local lsp_progress = {}
local lsp_progress_id = "lsp_progress"
local lsp_spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
-- Keep fast progress reports (e.g. basedpyright's instant "1 file to analyze")
-- on screen long enough to actually see instead of hiding in the same frame.
local lsp_min_visible_ms = 2500
local lsp_shown_at = nil
local lsp_hide_timer = vim.uv.new_timer()

local function hide_lsp_progress()
    require("snacks.notifier").hide(lsp_progress_id)
    lsp_shown_at = nil
end

local function hide_lsp_progress_if_idle()
    if #lsp_progress == 0 then
        hide_lsp_progress()
    end
end

local function render_lsp_progress()
    lsp_hide_timer:stop()
    local active, lines = {}, {}
    for _, item in ipairs(lsp_progress) do
        if not item.done then
            active[#active + 1] = item
            lines[#lines + 1] = item.msg
        end
    end
    lsp_progress = active
    if #lines == 0 then
        if not lsp_shown_at then
            return
        end
        local elapsed_ms = (vim.uv.hrtime() - lsp_shown_at) / 1e6
        local remaining_ms = math.max(0, lsp_min_visible_ms - elapsed_ms)
        if remaining_ms == 0 then
            hide_lsp_progress()
        else
            lsp_hide_timer:start(remaining_ms, 0, vim.schedule_wrap(hide_lsp_progress_if_idle))
        end
        return
    end
    if not lsp_shown_at then
        lsp_shown_at = vim.uv.hrtime()
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, {
        id = lsp_progress_id,
        title = "LSP",
        timeout = 0,
        opts = function(notif)
            notif.icon = lsp_spinner[math.floor(vim.uv.hrtime() / (1e6 * 80)) % #lsp_spinner + 1] .. " "
        end,
    })
end

local lsp_progress_group = vim.api.nvim_create_augroup("UserLspProgress", { clear = true })

vim.api.nvim_create_autocmd("LspProgress", {
    group = lsp_progress_group,
    callback = function(ev)
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        local value = ev.data.params.value
        if not client or type(value) ~= "table" then
            return
        end
        local token = ev.data.params.token
        local entry
        for _, item in ipairs(lsp_progress) do
            if item.client_id == client.id and item.token == token then
                entry = item
                break
            end
        end
        if not entry then
            entry = { client_id = client.id, token = token }
            lsp_progress[#lsp_progress + 1] = entry
        end

        local pct = value.kind == "end" and 100 or value.percentage
        local parts = { client.name }
        if value.title and value.title ~= "" then
            parts[#parts + 1] = value.title
        end
        if value.message and value.message ~= "" then
            parts[#parts + 1] = value.message
        end
        if pct ~= nil then
            parts[#parts + 1] = string.format("(%d%%)", math.floor(pct + 0.5))
        end
        entry.msg = table.concat(parts, " ")
        entry.done = value.kind == "end"
        render_lsp_progress()
    end,
})

vim.api.nvim_create_autocmd("LspDetach", {
    group = lsp_progress_group,
    callback = function(ev)
        local kept = {}
        for _, item in ipairs(lsp_progress) do
            if item.client_id ~= ev.data.client_id then
                kept[#kept + 1] = item
            end
        end
        lsp_progress = kept
        render_lsp_progress()
    end,
})

-- NOTE: LSP Keybinds
vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("UserLspConfig", {}),
    callback = function(ev)
        -- Buffer local mappings
        local opts = { buffer = ev.buf, silent = true }
        -- Keymaps
        opts.desc = "Show LSP references" vim.keymap.set("n", "gR", "<cmd>Telescope lsp_references<CR>", opts)

        opts.desc = "Go to declaration"
        vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
        opts.desc = "Show LSP definitions"
        vim.keymap.set("n", "gd", "<cmd>Telescope lsp_definitions<CR>", opts)

        opts.desc = "Show LSP implementations"
        vim.keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts)

        opts.desc = "Show LSP type definitions"
        vim.keymap.set("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", opts)

        opts.desc = "See available code actions"
        vim.keymap.set({ "n", "v" }, "<leader>vca", function()
            vim.lsp.buf.code_action()
        end, opts)

        opts.desc = "Smart rename"
        vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

        opts.desc = "Show buffer diagnostics"
        vim.keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts)

        opts.desc = "Show line diagnostics"
        vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts)

        opts.desc = "Show documentation for what is under cursor"
        vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)

        opts.desc = "Restart LSP"
        vim.keymap.set("n", "<leader>rs", ":lsp restart<CR>", opts)

        opts.desc = "Show signature help"
        vim.keymap.set({ "i", "s" }, "<C-h>", function()
            local blink = require("blink.cmp")
            if blink.is_signature_visible() then
                blink.hide_signature()
            else
                blink.show_signature()
            end
        end, opts)

        opts.desc = "Previous diagnostic"
        vim.keymap.set("n", "[d", function()
            vim.diagnostic.jump({ count = -1, float = true })
        end, opts)
        opts.desc = "Next diagnostic"
        vim.keymap.set("n", "]d", function()
            vim.diagnostic.jump({ count = 1, float = true })
        end, opts)

        -- Optional parameter/type hints. Off by default to keep the buffer clean.
        opts.desc = "Toggle inline parameter/type hints"
        vim.keymap.set("n", "<leader>ih", function()
            local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
            vim.lsp.inlay_hint.enable(not enabled, { bufnr = ev.buf })
        end, opts)
    end,
})

-- Open the beginner/advanced LSP guide included with this config.
vim.api.nvim_create_user_command("LspGuide", function()
    vim.cmd.edit(vim.fn.stdpath("config") .. "/LSP-GUIDE.md")
end, { desc = "Open the simplified LSP guide" })

-- Neovim 0.12 removed the old :LspInfo command. Keep a small replacement so
-- the guide and muscle memory still work.
vim.api.nvim_create_user_command("LspInfo", function()
    local clients = vim.lsp.get_clients({ bufnr = 0 })
    if #clients == 0 then
        vim.notify("No LSP clients attached to this buffer", vim.log.levels.WARN, { title = "LSP" })
        return
    end

    local lines = { "LSP clients for this buffer:" }
    for _, client in ipairs(clients) do
        lines[#lines + 1] = string.format("  %s (id %d)", client.name, client.id)
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "LSP" })
end, { desc = "Show LSP clients attached to the current buffer" })

-- NOTE: Diagnostic Setup
-- Define sign icons for each severity
local signs = {
    [vim.diagnostic.severity.ERROR] = " ",
    [vim.diagnostic.severity.WARN] = " ",
    [vim.diagnostic.severity.HINT] = " ",
    [vim.diagnostic.severity.INFO] = "󱚊 ",
}

-- update diagnostic config function
vim.diagnostic.config({
    signs = { text = signs },
    virtual_text = true,
    underline = true,  -- Always on
    update_in_insert = false,
    float = {
        focusable = false,
        style = "minimal",
        border = "rounded",
        source = true,
    },
})

-- <leader>lx toggle for virtual text (no hover changes)
vim.keymap.set("n", "<leader>lx", function()
    local current = vim.diagnostic.config().virtual_text
    vim.diagnostic.config({ virtual_text = not current })
end, { desc = "Toggle LSP virtual text" })

-- NOTE: Setup servers
-- local cmp_nvim_lsp = require("cmp_nvim_lsp")
-- local capabilities = cmp_nvim_lsp.default_capabilities()

-- Native LSP capabilities (if drop cmp_nvim_lsp, works with blink too)
local capabilities = vim.lsp.protocol.make_client_capabilities()

-- call blink cmp and check
local ok, blink = pcall(require, "blink.cmp")
if ok then
    capabilities = blink.get_lsp_capabilities(capabilities)
end

-- Global LSP settings (applied to all servers)
vim.lsp.config('*', {
    capabilities = capabilities
})

-- Configure and enable LSP servers
-- lua_ls
vim.lsp.config("lua_ls", {
    settings = {
        Lua = {
            diagnostics = {
                globals = { "vim" },
            },
            completion = {
                callSnippet = "Replace",
            },
            -- workspace = {
            --     library = {
            --         [vim.fn.expand("$VIMRUNTIME/lua")] = true,
            --         [vim.fn.stdpath("config") .. "/lua"] = true,
            --     },
            -- },
        },
    },
})

-- emmet_language_server
vim.lsp.config("emmet_language_server", {
    filetypes = {
        "css",
        "html",
        "javascript",
        "javascriptreact",
        "less",
        "typescriptreact",
    },
    init_options = {
        includeLanguages = {},
        excludeLanguages = {},
        extensionsPath = {},
        preferences = {},
        showAbbreviationSuggestions = true,
        showExpandedAbbreviation = "always",
        showSuggestionsAsSnippets = false,
        syntaxProfiles = {},
        variables = {},
    },
})

-- emmet_ls
vim.lsp.config("emmet_ls", {
    filetypes = {
        "astro",
        "html",
        "typescriptreact",
        "javascriptreact",
        "css",
        "sass",
        "scss",
        "less",
        "svelte",
    },
})

-- ts_ls (TypeScript/JavaScript)
vim.lsp.config("ts_ls", {
    workspace_required = false,
    filetypes = {
        "javascript",
        "javascriptreact",
        "typescript",
        "typescriptreact",
    },
    single_file_support = true,
    init_options = {
        preferences = {
            includeCompletionsForModuleExports = true,
            includeCompletionsForImportStatements = true,
        },
    },
    settings = {
        typescript = {
            inlayHints = {
                includeInlayParameterNameHints = "all",
                includeInlayVariableTypeHints = true,
                includeInlayFunctionParameterTypeHints = true,
            },
        },
        javascript = {
            validate = {
                enable = true,
            },
            inlayHints = {
                includeInlayParameterNameHints = "all",
                includeInlayVariableTypeHints = true,
            },
        },
    },
})

-- gopls
vim.lsp.config("gopls", {
    filetypes = {
        "go",
        "gomod",
        "gowork",
        "gotmpl",
    },
    settings = {
        gopls = {
            analyses = {
                unusedparams = true,
            },
            staticcheck = true,
            gofumpt = true,
        },
    },
})

-- css
vim.lsp.config("cssls", {
    filetypes = { "css", "scss", "less" },
    init_options = { provideFormatter = true },
    single_file_support = true,
    settings = {
        css = {
            lint = {
                unknownAtRules = "ignore",
            },
            validate = true
        },
        scss = {
            lint = {
                unknownAtRules = "ignore"
            },
            validate = true
        },
        less = {
            lint = {
                unknownAtRules = "ignore"
            },
            validate = true
        },
    },
})

-- tailwind
vim.lsp.config("tailwindcss", {
    filetypes = {
        "html",
        "css",
        "javascript",
        "typescript",
        "javascriptreact",
        "typescriptreact",
        "svelte",
        "vue",
        "astro",
    },
    init_options = {
        userLanguages = {
            astro = "html",
        },
    },
})

vim.lsp.config("astro", {
    filetypes = { "astro" },
    init_options = {
        typescript = {
            tsdk = vim.fn.stdpath("data") .. "/mason/packages/typescript-language-server/node_modules/typescript/lib"
        }
    },
})

vim.lsp.config("marksman", {
    filetypes = { "markdown" },
})

-- rust
vim.lsp.config("rust_analyzer", {
    filetypes = { "rust" },
    settings = {
        ["rust-analyzer"] = {
            -- clippy is just better
            check = {
                command = "clippy",
            },
            -- off by default (very much needed)
            procMacro = {
                enable = true,
            },
            cargo = {
                buildScripts = {
                    enable = true,
                },
                allFeatures = true,
            },
        },
    },
})

-- All Mason-installed servers are enabled automatically by mason-lspconfig
-- (automatic_enable = true in mason.lua). They attach on the matching filetype.
-- The vim.lsp.config blocks above provide per-server settings and capabilities.

