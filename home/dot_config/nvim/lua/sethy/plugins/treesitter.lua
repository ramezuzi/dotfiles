local treesitter = require("nvim-treesitter")

local ensure_installed = {
    "json", "javascript", "typescript", "tsx", "go", "yaml", "html", "css", "python", "http",
    "prisma", "markdown", "markdown_inline", "svelte", "graphql", "bash", "lua", "vim",
    "dockerfile", "gitignore", "toml", "query", "vimdoc", "c", "java", "rust", "ron",
    "regex",
}

treesitter.install(ensure_installed)

-- Languages whose built-in indentation is more reliable than the treesitter
-- indent query.
local keep_builtin_indent = {
    yaml = true,
    markdown = true,
}

-- Neovim ships indent scripts (indentexpr) and cindent rules for most
-- languages. Those run on FileType before this callback; keep them instead of
-- overriding them with the experimental treesitter indentexpr.
local function has_builtin_indent(buf)
    return vim.bo[buf].indentexpr ~= "" or vim.bo[buf].cindent
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "*",
    callback = function(args)
        local buf = args.buf
        local ft = vim.bo[buf].filetype
        local lang = vim.treesitter.language.get_lang(ft)

        if not lang then
            return
        end

        -- language.add() returns nil (instead of throwing) when the parser is
        -- not installed. If it is missing, leave the built-in ftplugin/indent
        -- settings alone so auto-indent still works.
        local loaded = vim.treesitter.language.add(lang)
        if not loaded then
            return
        end

        -- start treesitter safely
        pcall(vim.treesitter.start, buf, lang)

        -- Use treesitter indentation only as a fallback: the language needs an
        -- indents query, and there must be no built-in indent setting. Without
        -- a query indentexpr() returns 0 for every line, and languages with
        -- built-in indent scripts (HTML, Vue, GraphQL, PHP, Vim, etc.) are
        -- indented more reliably by those scripts.
        if
            not keep_builtin_indent[ft]
            and not has_builtin_indent(buf)
            and vim.treesitter.query.get(lang, "indents")
        then
            vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            vim.bo[buf].smartindent = false
            vim.bo[buf].cindent = false
        end
    end,
})

-- force treesitter indentation
-- vim.api.nvim_create_autocmd("FileType", {
--     pattern = "*",
--     callback = function()
--         -- only set if the language has a parser
--         local lang = vim.treesitter.language.get_lang(vim.bo.filetype)
--         if lang and vim.treesitter.get_parser(0, lang, { error = false }) then
--             vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
--             -- disable old indents that may conflict
--             vim.bo.smartindent = false
--             vim.bo.cindent = false
--         end
--     end,
-- })

-- -- NOTE: js,ts,jsx,tsx Auto Close Tags
-- -- Independent nvim-ts-autotag setup
require("nvim-ts-autotag").setup({
    opts = {
        enable_close = true,           -- Auto-close tags
        enable_rename = true,          -- Auto-rename pairs
        enable_close_on_slash = false, -- Disable auto-close on trailing `</`
    },
    per_filetype = {
        ["html"] = {
            enable_close = true, -- Disable auto-closing for HTML
        },
        ["typescriptreact"] = {
            enable_close = true, -- Explicitly enable auto-closing (optional, defaults to `true`)
        },
    },
})
