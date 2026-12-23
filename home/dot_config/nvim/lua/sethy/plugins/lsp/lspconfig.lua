-- NOTE: LSP loading notification (bottom-right, once per server load)
-- mini.notify owns vim.notify and renders at the bottom (see mini.lua);
-- the Snacks notifier stays disabled so it cannot move these to the top.
-- Servers send $/progress while they index. Shown naively that pops up
-- again for every buffer/token and keeps reacting while typing, so here
-- all reports for one load update a single notification in place. The
-- buffer is deliberately not part of the key, and once a client has
-- finished loading nothing is shown for it again in this session.
-- Servers that never send progress get one "is ready" fallback instead.
local lsp_progress_notifs = {} -- "name|token" -> MiniNotify id
local lsp_progress_titles = {} -- token -> title (only sent on "begin")
local lsp_progress_clients = {} -- client_id -> true (progress popup seen)
local lsp_done_clients = {} -- client_id -> true (load already announced once)

local orig_lsp_progress = vim.lsp.handlers["$/progress"]
vim.lsp.handlers["$/progress"] = function(err, result, ctx, cfg)
    -- Keep Neovim's own handling (the LspProgress autocmd used by ui2);
    -- never let a failure there break the popup below.
    if vim.is_callable(orig_lsp_progress) then
        pcall(orig_lsp_progress, err, result, ctx, cfg)
    end
    if err ~= nil or type(result) ~= "table" or type(result.value) ~= "table" then
        return
    end
    local client = ctx and vim.lsp.get_client_by_id(ctx.client_id)
    if client == nil or lsp_done_clients[client.id] then
        return
    end

    local value = result.value
    local token = result.token
    if value.title and token ~= nil then
        lsp_progress_titles[token] = value.title
    end
    local title = (token ~= nil and lsp_progress_titles[token]) or value.title or ""
    local key = client.name .. "|" .. tostring(token ~= nil and token or title)
    local pct = value.kind == "end" and 100 or value.percentage
    local parts = { client.name .. ":" }
    if title ~= "" then
        parts[#parts + 1] = title
    end
    if value.message and value.message ~= "" then
        parts[#parts + 1] = value.message
    end
    parts[#parts + 1] = string.format("(%s%%)", pct or 0)
    local msg = table.concat(parts, " ")
    local mini = require("mini.notify")
    local id = lsp_progress_notifs[key]

    if value.kind == "end" then
        lsp_done_clients[client.id] = true
        lsp_progress_notifs[key] = nil
        if token ~= nil then
            lsp_progress_titles[token] = nil
        end
        if id and pcall(mini.update, id, { msg = msg }) then
            vim.defer_fn(function()
                mini.remove(id)
            end, 1000)
        else
            local new_id = mini.add(msg, "INFO", "MiniNotifyLspProgress")
            vim.defer_fn(function()
                mini.remove(new_id)
            end, 1000)
        end
        return
    end

    -- "begin"/"report": create the one popup for this load, then update it.
    lsp_progress_clients[client.id] = true
    if id and pcall(mini.update, id, { msg = msg }) then
        return
    end
    lsp_progress_notifs[key] = mini.add(msg, "INFO", "MiniNotifyLspProgress")
end

-- NOTE: LSP Keybinds
vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("UserLspConfig", {}),
    callback = function(ev)
        -- Fallback for servers that never send $/progress: announce once
        -- per client session (not per buffer). Silent if the progress
        -- popup above already appeared or finished, so each load gets
        -- exactly one bottom notification.
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and not lsp_done_clients[client.id] and not lsp_progress_clients[client.id] then
            local client_id, client_name = client.id, client.name
            vim.defer_fn(function()
                if not lsp_done_clients[client_id] and not lsp_progress_clients[client_id] then
                    lsp_done_clients[client_id] = true
                    vim.notify(client_name .. " is ready", vim.log.levels.INFO, { title = "LSP" })
                end
            end, 5000)
        end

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

