-- Match the muted no-RGB Rose Pine look used by the terminal and tmux: snap
-- every colorscheme highlight to the nearest xterm-256 palette colour instead
-- of emitting exact 24-bit RGB hexes. Surfaces stay opaque; they just use the
-- 256-colour Rose Pine approximations.
local xterm_palette = {}
do
    local base = {
        { 0, 0, 0 }, { 128, 0, 0 }, { 0, 128, 0 }, { 128, 128, 0 },
        { 0, 0, 128 }, { 128, 0, 128 }, { 0, 128, 128 }, { 192, 192, 192 },
        { 128, 128, 128 }, { 255, 0, 0 }, { 0, 255, 0 }, { 255, 255, 0 },
        { 0, 0, 255 }, { 255, 0, 255 }, { 0, 255, 255 }, { 255, 255, 255 },
    }
    for _, rgb in ipairs(base) do
        xterm_palette[#xterm_palette + 1] = rgb
    end
    local levels = { 0, 95, 135, 175, 215, 255 }
    for _, r in ipairs(levels) do
        for _, g in ipairs(levels) do
            for _, b in ipairs(levels) do
                xterm_palette[#xterm_palette + 1] = { r, g, b }
            end
        end
    end
    for i = 0, 23 do
        local v = 8 + i * 10
        xterm_palette[#xterm_palette + 1] = { v, v, v }
    end
end

local function no_rgb(color)
    if type(color) ~= "string" or not color:match("^#%x%x%x%x%x%x$") then
        return color
    end
    local r = tonumber(color:sub(2, 3), 16)
    local g = tonumber(color:sub(4, 5), 16)
    local b = tonumber(color:sub(6, 7), 16)
    local best, best_dist
    for _, rgb in ipairs(xterm_palette) do
        local d = (r - rgb[1]) ^ 2 + (g - rgb[2]) ^ 2 + (b - rgb[3]) ^ 2
        if best_dist == nil or d < best_dist then
            best, best_dist = rgb, d
        end
    end
    return string.format("#%02x%02x%02x", best[1], best[2], best[3])
end

-- NOTE: Rose pine
require("rose-pine").setup({
    variant = "main", -- auto, main, moon, or dawn
    dark_variant = "main", -- main, moon, or dawn
    dim_inactive_windows = false,
    disable_float_background = false,
    extend_background_behind_borders = true,
    styles = {
        bold = true,
        italic = false,
        transparency = false,
    },
    enable = {
        terminal = true,
        legacy_highlights = true,
        migrations = true,  -- Handle deprecated options automatically
    },
    before_highlight = function(_, highlight, palette)
        if highlight.blend ~= nil and type(highlight.bg) == "string" and highlight.bg:match("^#") then
            highlight.bg = require("rose-pine.utilities").blend(
                highlight.bg,
                highlight.blend_on or palette.base,
                highlight.blend / 100
            )
            highlight.blend = nil
        end
        highlight.fg = no_rgb(highlight.fg)
        highlight.bg = no_rgb(highlight.bg)
        highlight.sp = no_rgb(highlight.sp)
    end,
    highlight_groups = {
        ColorColumn = { bg = "#1C1C21" },
        -- Match ThePrimeagen: only the editor background is transparent.
        -- Popup surfaces keep their normal opaque Rose Pine backgrounds
        -- (quantized to the muted no-RGB palette above so they match the
        -- terminal and tmux). Selected rows stay visible on the overlay bg.
        Normal = { fg = "text", bg = "none" },
        NormalNC = { fg = "text", bg = "none" },
        PmenuSel = { fg = "text", bg = "overlay" },
        -- ui2 maps the cmdline/message window's Normal to MsgArea. Left
        -- undefined, SnipRun's Classic output falls through to the terminal
        -- background; give it the same popup surface as NormalFloat/Pmenu.
        MsgArea = { fg = "text", bg = "surface" },
    },
    groups = {
        border = "muted",
        link = "iris",
        panel = "surface",
        error = "love",
        hint = "iris",
        info = "foam",
        note = "pine",
        todo = "rose",
        warn = "gold",
        git_add = "foam",
        git_change = "rose",
        git_delete = "love",
        git_dirty = "rose",
        git_ignore = "muted",
        git_merge = "iris",
        git_rename = "pine",
        git_stage = "iris",
        git_text = "rose",
        git_untracked = "subtle",
        h1 = "iris",
        h2 = "foam",
        h3 = "rose",
        h4 = "gold",
        h5 = "pine",
        h6 = "foam",
    },
})
-- HACK: set this on the color you want to be persistent
-- when quit and reopening nvim
-- vim.cmd("colorscheme rose-pine")

-- NOTE: gruvbox
require("gruvbox").setup({
    terminal_colors = true,
    undercurl = true,
    underline = true,
    bold = true,
    italic = {
        strings = false,
        emphasis = false,
        comments = false,
        folds = false,
        operators = false,
    },
    strikethrough = true,
    invert_selection = false,
    invert_signs = false,
    invert_tabline = false,
    invert_intend_guides = false,
    inverse = true, -- invert background for search, diffs, statuslines and errors
    contrast = "",  -- can be "hard", "soft" or empty string
    palette_overrides = {},
    overrides = {
        NormalFloat = { bg = "#282828" },
        PmenuSel = { bg="#504945", fg = "NONE" }, -- highlighted completion item
        Pmenu = { bg = "#1d2021" }, -- completion menu background
    },
    dim_inactive = false,
    transparent_mode = true,
})

-- NOTE: Kanagwa
require('kanagawa').setup({
    compile = false,
    undercurl = true,
    commentStyle = { italic = true },
    functionStyle = {},
    keywordStyle = { italic = false },
    statementStyle = { bold = true },
    typeStyle = {},
    transparent = true,
    dimInactive = false,
    terminalColors = true,
    colors = { -- modify theme and palette colors
        palette = {},
        theme = {
            wave = {},
            dragon = {},
            all = {
                ui = {
                    bg_gutter = "none",
                    border = "rounded"
                }
            }
        },
    },
    overrides = function(colors) -- modify highlights
        local theme = colors.theme
        return {
            -- NormalFloat = { bg = "none" },
            -- FloatBorder = { bg = "none" },
            FloatTitle = { bg = "none" },
            Pmenu = { fg = theme.ui.shade0, bg = "NONE", blend = vim.o.pumblend }, -- add `blend = vim.o.pumblend` to enable transparency
            PmenuSel = { fg = "NONE", bg = theme.ui.bg_p2 },
            PmenuSbar = { bg = theme.ui.bg_m1 },
            PmenuThumb = { bg = theme.ui.bg_p2 },

            NormalDark = { fg = theme.ui.fg_dim, bg = theme.ui.bg_m3 },

            LazyNormal = { bg = theme.ui.bg_m3, fg = theme.ui.fg_dim },
            MasonNormal = { bg = theme.ui.bg_m3, fg = theme.ui.fg_dim },
            TelescopeTitle = { fg = theme.ui.special, bold = true },
            TelescopePromptBorder = { fg = theme.ui.special, },
            TelescopeResultsNormal = { fg = theme.ui.fg_dim, },
            TelescopeResultsBorder = { fg = theme.ui.special, },
            TelescopePreviewBorder = { fg = theme.ui.special },
        }
    end,
    theme = "wave",    -- load "wave" theme when 'background' option is not set
    background = {     -- map the value of background option to a theme
        dark = "wave",
    },
})

-- NOTE: neosolarized
require("solarized-osaka").setup({
    transparent = true,
    terminal_colors = true,
    styles = {
        -- Style to be applied to different syntax groups
        -- Value is any valid attr-list value for `:help nvim_set_hl`
        comments = { italic = true },
        keywords = { italic = false },
        functions = {},
        variables = {},
        -- Background styles. Can be "dark", "transparent" or "normal"
        sidebars = "dark",            -- style for sidebars, see below
        floats = "dark",              -- style for floating windows
    },
    sidebars = { "qf", "help" },      -- Set a darker background on sidebar-like windows
    day_brightness = 0.3,
    hide_inactive_statusline = false, -- Enabling this option, will hide inactive statuslines and replace them with a thin border instead. Should work with the standard **StatusLine** and **LuaLine**.
    dim_inactive = false,             -- dims inactive windows
    lualine_bold = false,             -- When `true`, section headers in the lualine theme will be bold
    on_highlights = function(hl, c)
        local prompt = "#2d3149"
        hl.TelescopeNormal = {
            bg = c.bg_dark,
            fg = c.fg_dark,
        }
        hl.TelescopeBorder = {
            bg = c.bg_dark,
            fg = c.bg_dark,
        }
        hl.TelescopePromptNormal = {
            bg = c.bg_dark,
        }
        hl.TelescopePromptBorder = {
            bg = c.bg_dark,
            fg = c.bg_dark,
        }
        hl.TelescopePromptTitle = {
            bg = prompt,
            fg = "#2C94DD",
        }
        hl.TelescopePreviewTitle = {
            bg = c.bg_dark,
            fg = c.bg_dark,
        }
        hl.TelescopeResultsTitle = {
            bg = c.bg_dark,
            fg = c.bg_dark,
        }
    end,
})

-- NOTE : tokyonight
local transparent = true
local bg = "#011628"
local bg_dark = "#011423"
local bg_highlight = "#143652"
local bg_search = "#0A64AC"
local bg_visual = "#275378"
local fg = "#CBE0F0"
local fg_dark = "#B4D0E9"
local fg_gutter = "#627E97"
local border = "#547998"

require("tokyonight").setup({
    style = "night",
    transparent = transparent,

    styles = {
        comments = { italic = false },
        keywords = { italic = false },
        sidebars = transparent and "transparent" or "dark",
        floats = transparent and "transparent" or "dark",
    },
    on_colors = function(colors)
        colors.bg = transparent and colors.none or bg
        colors.bg_dark = transparent and colors.none or bg_dark
        colors.bg_float = bg_dark
        colors.bg_highlight = bg_highlight
        colors.bg_popup = bg_dark
        colors.bg_search = bg_search
        colors.bg_sidebar = transparent and colors.none or bg_dark
        colors.bg_statusline = transparent and colors.none or bg_dark
        colors.bg_visual = bg_visual
        colors.border = border
        colors.fg = fg
        colors.fg_dark = fg_dark
        colors.fg_float = fg
        colors.fg_gutter = fg_gutter
        colors.fg_sidebar = fg_dark
    end,
})

-- NOTE: monokai-pro
require("monokai-pro").setup({
    transparent_background = true,
})

-- NOTE: catppuccin 
require("catppuccin").setup({
    flavour = "mocha",
    background = {
        light = "latte",
        dark = "mocha",
    },
    transparent_background = true,
    dim_inactive = {
        enabled = false,
        shade = "dark",
        percentage = 0.15,
    },
    styles = {
        comments = { "italic" },
        conditionals = { "italic" },
        loops = {},
        functions = {},
        keywords = { "bold" },
        strings = {},
        variables = {},
        numbers = {},
        booleans = {},
        properties = {},
        types = {},
        operators = {},
    },
    custom_highlights = function(colors)
        return {
            ColorColumn = { bg = "#1C1C21" },

            -- Pmenu styling (similar to your rose-pine)
            Pmenu = { bg = colors.transparent_background, fg = colors.text },
            PmenuSel = { bg = colors.surface2, fg = "NONE" },
            PmenuSbar = { bg = colors.surface0 },
            PmenuThumb = { bg = colors.overlay2 },

            -- For fully transparent
            -- Normal = { bg = "none" },
            NormalFloat = { bg = "none" },
        }
    end,
    integrations = {
        treesitter = true,
        native_lsp = {
            enabled = true,
            virtual_text = { errors = { "italic" }, hints = { "italic" } },
        },
        lsp_trouble = true,
        lsp_saga = true,
        cmp = true,
        telescope = true,
        which_key = true,
        gitsigns = true,
        markdown = true,
        mini = true,
        dap = true,
        dap_ui = true,
        -- terminal = false,
    },
})
--NOTE: vague
require('vague').setup({
  terminal_colors = true,
  transparent = true, -- If true, background is not set
  bold = true, -- Disable bold globally
  italic = false, -- Disable italic globally
    on_highlights = function(hl, colors)
        hl.CursorLineNr = {
            fg = colors.warning,
            bold = true,
        }
    end,
    colors = {
    bg = '#141415',
    inactiveBg = '#1c1c24',
    fg = '#cdcdcd',
    floatBorder = '#878787',
    line = '#252530',
    comment = '#606079',
    builtin = '#b4d4cf',
    func = '#c48282',
    string = '#e8b589',
    number = '#e0a363',
    property = '#c3c3d5',
    constant = '#aeaed1',
    parameter = '#bb9dbd',
    visual = '#333738',
    error = '#d8647e',
    warning = '#f3be7c',
    hint = '#7e98e8',
    operator = '#90a0b5',
    keyword = '#6e94b2',
    type = '#9bb4bc',
    search = '#405065',
    plus = '#7fa563',
    delta = '#f3be7c',
  },
})
