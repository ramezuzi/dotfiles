-- import mason and mason_lspconfig
local mason = require("mason")
local mason_lspconfig = require("mason-lspconfig")
local mason_tool_installer = require("mason-tool-installer")

mason.setup({
    ui = {
        icons = {
            package_installed = "✓",
            package_pending = "➜",
            package_uninstalled = "✗",
        },
    },
})

mason_lspconfig.setup({
    -- Enable every server installed by Mason. It starts automatically when a
    -- matching filetype is opened; custom settings live in lspconfig.lua.
    -- basedpyright is the Python type checker, so don't also start pyright if
    -- its Mason package happens to be installed.
    automatic_enable = {
        exclude = { "pyright" },
    },
    ensure_installed = {
        "lua_ls",
        "ts_ls",
        "denols",
        "html",
        "cssls",
        "jsonls",
        "yamlls",
        "tailwindcss",
        "gopls",
        "basedpyright",
        "ruff",
        "bashls",
        "clangd",
        "rust_analyzer",
        "angularls",
        "astro",
        "svelte",
        "vue_ls",
        "dockerls",
        "docker_compose_language_service",
        "taplo",
        "prismals",
        "graphql",
        "vimls",
        "texlab",
        "tinymist",
        "intelephense",
        "neocmake",
        "emmet_ls",
        "emmet_language_server",
        "marksman",
    },
})

mason_tool_installer.setup({
    ensure_installed = {
        -- LSP servers (also listed in mason-lspconfig above). Keeping them
        -- here as well lets MasonToolsInstallSync install everything at once.
        "lua_ls",
        "ts_ls",
        "denols",
        "html",
        "cssls",
        "jsonls",
        "yamlls",
        "tailwindcss",
        "gopls",
        "basedpyright",
        "bashls",
        "angularls",
        "astro",
        "svelte",
        "vue_ls",
        "dockerls",
        "docker_compose_language_service",
        "taplo",
        "prismals",
        "graphql",
        "vimls",
        "texlab",
        "tinymist",
        "intelephense",
        "neocmake",
        "emmet_ls",
        "emmet_language_server",
        "marksman",
        "rust-analyzer",
        "clangd",
        -- formatters / linters / tools
        "biome",
        "prettier",
        "stylua",
        "ruff",
        "uv",
        "markdownlint-cli2",
        "markdown-toc",
        "mdformat",
    },
})
