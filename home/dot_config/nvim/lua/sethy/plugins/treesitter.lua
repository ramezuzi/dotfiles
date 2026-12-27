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

-- No built-in indent script or treesitter indents query exists for these;
-- Vim's C indenter handles their brace-delimited blocks.
local use_cindent = {
    prisma = true,
}

-- Treesitter fallback languages that also contain HTML tags need `<>>` in
-- 'indentkeys' so typed closing tags dedent.
local markup_fallback = {
    svelte = true,
}

local indent = require("sethy.core.indent")
local PYTHON_INDENT = "v:lua.require'sethy.core.indent'.python()"
local WRAPPED_INDENT = "v:lua.require'sethy.core.indent'.wrapped()"
local TREESITTER_INDENT = "v:lua.require'nvim-treesitter'.indentexpr()"

-- Neovim ships indent scripts (indentexpr) and cindent rules for most
-- languages. Those run on FileType before this callback; keep them instead of
-- overriding them with the experimental treesitter indentexpr.
local function has_builtin_indent(buf)
    return vim.bo[buf].indentexpr ~= "" or vim.bo[buf].cindent
end

local function wrap_builtin_indent(buf)
    local expr = vim.bo[buf].indentexpr
    if expr ~= "" and expr ~= WRAPPED_INDENT and expr ~= PYTHON_INDENT and expr ~= TREESITTER_INDENT then
        indent.wrap(buf, expr)
    end
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "*",
    callback = function(args)
        local buf = args.buf
        local ft = vim.bo[buf].filetype

        -- Extend Python's bundled indentexpr with `match`/`case` support.
        if ft == "python" then
            vim.b[buf].sethy_indentexpr = nil
            vim.bo[buf].indentexpr = PYTHON_INDENT
        end

        local lang = vim.treesitter.language.get_lang(ft)

        if not lang then
            if ft ~= "python" then
                wrap_builtin_indent(buf)
            end
            return
        end

        -- language.add() returns nil (instead of throwing) when the parser is
        -- not installed. If it is missing, leave the built-in ftplugin/indent
        -- settings alone so auto-indent still works.
        local loaded = vim.treesitter.language.add(lang)
        if not loaded then
            if ft ~= "python" then
                wrap_builtin_indent(buf)
            end
            return
        end

        -- Start treesitter highlighting. It clears 'syntax' and sets
        -- b:ts_highlight, which makes Neovim's syntaxset autocmd skip loading
        -- regex syntax. Many built-in indent scripts (Python, JS/TS, HTML,
        -- GraphQL, ...) use synID()/synstack() to ignore brackets inside
        -- strings and comments, so keep regex syntax loaded alongside
        -- treesitter highlighting whenever a built-in indent script is used
        -- and a syntax file exists.
        if pcall(vim.treesitter.start, buf, lang) then
            local uses_indentexpr = vim.bo[buf].indentexpr ~= ""
            if uses_indentexpr and vim.api.nvim_get_runtime_file("syntax/" .. ft .. ".vim", false)[1] then
                vim.bo[buf].syntax = ft
            end
        end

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
            vim.b[buf].sethy_indentexpr = nil
            vim.bo[buf].indentexpr = TREESITTER_INDENT
            vim.bo[buf].smartindent = false
            vim.bo[buf].cindent = false
            if markup_fallback[ft] and not vim.bo[buf].indentkeys:find("<>>", 1, true) then
                vim.bo[buf].indentkeys = vim.bo[buf].indentkeys .. ",<>>"
            end
        elseif use_cindent[ft] and not has_builtin_indent(buf) then
            vim.bo[buf].cindent = true
            vim.bo[buf].smartindent = false
        elseif ft ~= "python" then
            -- Built-in indent scripts rely on Vim's syntax state, which can
            -- lag behind insert-mode edits. Refresh it from a wrapper.
            wrap_builtin_indent(buf)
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
