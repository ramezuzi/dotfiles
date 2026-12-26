-- lua/sethy/plugins/lsp/progress.lua
-- Bottom-right checklist of LSP progress tasks. Completed tasks get a warm
-- checkmark, running tasks a braille spinner, and the first running task with
-- a percentage also gets a 21-cell progress bar behind the first part of its
-- line. Each row ends with the bold client name, right-aligned above the
-- statusline.

local M = {}

local uv = vim.uv or vim.loop

local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local spinner_ms = 80
local bar_width = 21
local max_lines = 15
local done_ttl_ms = 15000
local hide_delay_ms = 2500
local edit_suppress_ms = 2000
local right_margin = 1

local palette = {
    bg = "#0E0B00", -- matches the terminal background so the float has no card edge
    client = "#93AEE4",
    message = "#C8CEE1",
    title = "#5F6978",
    check = "#CFB09B",
    spinner = "#B9BCC8",
    bar_fill = "#3E5869",
    bar_track = "#292B3F",
}

local base_hl = {
    Normal = { fg = palette.message, bg = palette.bg },
    Fill = { bg = palette.bar_fill },
    Track = { bg = palette.bar_track },
    Message = { fg = palette.message },
    Spinner = { fg = palette.spinner },
    Title = { fg = palette.title },
    Client = { fg = palette.client, bold = true },
    Check = { fg = palette.check },
}

local function define_highlights()
    for name, def in pairs(base_hl) do
        vim.api.nvim_set_hl(0, "LspProgress" .. name, def)
    end
    for _, bg in ipairs({ "Fill", "Track" }) do
        for _, fg in ipairs({ "Message", "Spinner", "Title", "Client", "Check" }) do
            local def = vim.tbl_extend("force", {}, base_hl[fg], { bg = base_hl[bg].bg })
            vim.api.nvim_set_hl(0, "LspProgress" .. bg .. fg, def)
        end
    end
end

local state = {
    tasks = {},
    seq = 0,
    buf = nil,
    win = nil,
    win_w = nil,
    win_h = nil,
    win_row = nil,
    win_col = nil,
    timer = nil,
    last_edit = 0,
    ns = vim.api.nvim_create_namespace("sethy_lsp_progress"),
}

local function now_ms()
    return uv.now()
end

local function split_chars(text)
    local out = {}
    local i, n = 1, #text
    while i <= n do
        local b = text:byte(i)
        local len = 1
        if b >= 0xF0 then
            len = 4
        elseif b >= 0xE0 then
            len = 3
        elseif b >= 0xC0 then
            len = 2
        end
        local ch = text:sub(i, i + len - 1)
        out[#out + 1] = { bytes = len, width = vim.fn.strdisplaywidth(ch) }
        i = i + len
    end
    return out
end

-- Byte offset (0-based) of the display cell boundary `target` in `line`.
local function cell_to_byte(line, target)
    if target <= 0 then
        return 0
    end
    local byte, cell = 0, 0
    for _, c in ipairs(split_chars(line)) do
        if cell >= target or cell + c.width > target then
            break
        end
        cell = cell + c.width
        byte = byte + c.bytes
    end
    return byte
end

local function task_key(client_id, token)
    return tostring(client_id) .. ":" .. type(token) .. ":" .. tostring(token)
end

-- pyright/basedpyright report every re-analysis with an empty title and a
-- "N file(s) to analyze" message. That would pop the checklist up on every
-- edit, so ignore untitled progress that carries no useful information.
local function is_uninformative_progress(value)
    if value.title and value.title ~= "" then
        return false
    end
    if value.percentage ~= nil then
        return false
    end
    local message = value.message
    if message and message ~= "" and not message:match("^%d+ files? to analyze$") then
        return false
    end
    return true
end

-- Python type checkers emit untitled progress for background analysis.
local function is_python_analysis(name, value)
    if name ~= "basedpyright" and name ~= "pyright" then
        return false
    end
    if value.title and value.title ~= "" then
        return false
    end
    return value.percentage == nil
end

local function collect_visible()
    local now = now_ms()
    local tasks = {}
    for key, t in pairs(state.tasks) do
        if vim.lsp.get_client_by_id(t.client_id) == nil then
            state.tasks[key] = nil
        elseif t.done and t.done_at and (now - t.done_at > done_ttl_ms) then
            state.tasks[key] = nil
        else
            tasks[#tasks + 1] = t
        end
    end
    table.sort(tasks, function(a, b)
        return a.seq < b.seq
    end)

    -- Keep the panel compact: shed old completed tasks first.
    while #tasks > max_lines do
        local drop = 1
        for i, t in ipairs(tasks) do
            if t.done then
                drop = i
                break
            end
        end
        state.tasks[tasks[drop].key] = nil
        table.remove(tasks, drop)
    end

    local active = 0
    for _, t in ipairs(tasks) do
        if not t.done then
            active = active + 1
        end
    end
    return tasks, active
end

local function close_window()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        pcall(vim.api.nvim_win_close, state.win, true)
    end
    state.win = nil
    state.win_w, state.win_h, state.win_row, state.win_col = nil, nil, nil, nil
end

local function ensure_window(width, height)
    local row = vim.o.lines - 2
    local col = vim.o.columns - right_margin
    width = math.max(1, math.min(width, math.max(1, col)))
    height = math.max(1, math.min(height, math.max(1, row)))

    local cfg = {
        relative = "editor",
        anchor = "SE",
        row = row,
        col = col,
        width = width,
        height = height,
        style = "minimal",
        border = "none",
        focusable = false,
        zindex = 60,
        noautocmd = true,
    }

    if state.win and vim.api.nvim_win_is_valid(state.win) then
        if state.win_w ~= width or state.win_h ~= height or state.win_row ~= row or state.win_col ~= col then
            vim.api.nvim_win_set_config(state.win, cfg)
        end
    else
        local buf = state.buf
        if not (buf and vim.api.nvim_buf_is_valid(buf)) then
            buf = vim.api.nvim_create_buf(false, true)
            vim.bo[buf].bufhidden = "hide"
            vim.bo[buf].swapfile = false
            vim.bo[buf].undolevels = -1
            state.buf = buf
        end
        state.win = vim.api.nvim_open_win(buf, false, cfg)
        local wo = vim.wo[state.win]
        wo.winhl = "Normal:LspProgressNormal,NormalFloat:LspProgressNormal"
        wo.wrap = false
        wo.cursorline = false
        wo.cursorcolumn = false
        wo.number = false
        wo.relativenumber = false
        wo.signcolumn = "no"
        wo.foldcolumn = "0"
        wo.list = false
        wo.spell = false
        wo.winblend = 0
    end

    state.win_w, state.win_h, state.win_row, state.win_col = width, height, row, col
end

local function render(tasks)
    local spinner = frames[math.floor(now_ms() / spinner_ms) % #frames + 1]
    local entries = {}
    local width = 0
    local bar_idx = nil

    for i, t in ipairs(tasks) do
        local segs = {}
        local function add(text, suffix)
            if text == nil or text == "" then
                return
            end
            segs[#segs + 1] = { text = text, suffix = suffix }
        end

        if t.done then
            add("✓", "Check")
            add(" ", nil)
            if t.title and t.title ~= "" then
                add(t.title, "Title")
                add(" ", nil)
            end
            add(t.client_name or "LSP", "Client")
        else
            if t.message and t.message ~= "" then
                local msg = t.message
                if vim.fn.strchars(msg) > 72 then
                    msg = vim.fn.strcharpart(msg, 0, 69) .. "..."
                end
                add(msg .. "  ", "Message")
            end
            if t.percentage ~= nil then
                add("(" .. tostring(math.floor(t.percentage + 0.5)) .. "%) ", "Message")
            end
            add(spinner, "Spinner")
            add(" ", nil)
            if t.title and t.title ~= "" then
                add(t.title, "Title")
                add(" ", nil)
            end
            add(t.client_name or "LSP", "Client")
        end

        local entry = { task = t, segs = segs, width = 0 }
        for _, seg in ipairs(segs) do
            seg.width = vim.fn.strdisplaywidth(seg.text)
            entry.width = entry.width + seg.width
        end
        entries[i] = entry
        if not bar_idx and not t.done and t.percentage ~= nil then
            bar_idx = i
        end
        if entry.width > width then
            width = entry.width
        end
    end

    if bar_idx then
        width = math.max(width, bar_width)
    end

    local fill_cells = 0
    if bar_idx then
        local pct = entries[bar_idx].task.percentage or 0
        fill_cells = math.floor(pct * bar_width / 100 + 0.5)
        fill_cells = math.max(0, math.min(bar_width, fill_cells))
    end

    local lines, marks = {}, {}
    for row, entry in ipairs(entries) do
        local pad = width - entry.width
        local is_bar = (row == bar_idx)
        local parts = {}
        if pad > 0 then
            parts[1] = string.rep(" ", pad)
        end

        local cell, byte = pad, pad
        local seg_marks = {}
        for _, seg in ipairs(entry.segs) do
            parts[#parts + 1] = seg.text
            if seg.suffix then
                seg_marks[#seg_marks + 1] = {
                    cell = cell,
                    byte = byte,
                    text = seg.text,
                    suffix = seg.suffix,
                }
            end
            cell = cell + seg.width
            byte = byte + #seg.text
        end

        local line = table.concat(parts)
        lines[row] = line
        local r = row - 1

        if is_bar then
            local fill_byte = cell_to_byte(line, fill_cells)
            local bar_byte = cell_to_byte(line, bar_width)
            if fill_byte > 0 then
                marks[#marks + 1] = { r, 0, fill_byte, "LspProgressFill", 10 }
            end
            if bar_byte > fill_byte then
                marks[#marks + 1] = { r, fill_byte, bar_byte, "LspProgressTrack", 10 }
            end
            for _, sm in ipairs(seg_marks) do
                local cur_cell, cur_byte = sm.cell, sm.byte
                local run_hl, run_byte = nil, nil
                for _, c in ipairs(split_chars(sm.text)) do
                    local hl
                    if cur_cell < bar_width then
                        local bg = cur_cell < fill_cells and "Fill" or "Track"
                        hl = "LspProgress" .. bg .. sm.suffix
                    else
                        hl = "LspProgress" .. sm.suffix
                    end
                    if run_hl ~= hl then
                        if run_hl then
                            marks[#marks + 1] = { r, run_byte, cur_byte, run_hl, 20 }
                        end
                        run_hl, run_byte = hl, cur_byte
                    end
                    cur_byte = cur_byte + c.bytes
                    cur_cell = cur_cell + c.width
                end
                if run_hl then
                    marks[#marks + 1] = { r, run_byte, cur_byte, run_hl, 20 }
                end
            end
        else
            for _, sm in ipairs(seg_marks) do
                marks[#marks + 1] = { r, sm.byte, sm.byte + #sm.text, "LspProgress" .. sm.suffix, 20 }
            end
        end
    end

    ensure_window(width, #lines)
    local buf = state.buf
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.api.nvim_buf_clear_namespace(buf, state.ns, 0, -1)
    for _, m in ipairs(marks) do
        if m[3] > m[2] then
            vim.api.nvim_buf_set_extmark(buf, state.ns, m[1], m[2], {
                end_col = m[3],
                hl_group = m[4],
                priority = m[5],
            })
        end
    end
    vim.bo[buf].modifiable = false
end

local stop_timer

local function tick()
    local tasks, active = collect_visible()
    if #tasks == 0 then
        close_window()
        stop_timer()
        return
    end

    if active == 0 then
        local last_done = 0
        for _, t in ipairs(tasks) do
            if t.done_at and t.done_at > last_done then
                last_done = t.done_at
            end
        end
        if last_done > 0 and now_ms() - last_done >= hide_delay_ms then
            state.tasks = {}
            close_window()
            stop_timer()
            return
        end
    end

    render(tasks)
end

local function ensure_timer()
    if state.timer then
        return
    end
    local timer = uv.new_timer()
    state.timer = timer
    timer:start(spinner_ms, spinner_ms, function()
        vim.schedule(function()
            if state.timer ~= timer then
                return
            end
            tick()
        end)
    end)
end

stop_timer = function()
    if state.timer then
        local timer = state.timer
        state.timer = nil
        pcall(function()
            timer:stop()
            timer:close()
        end)
    end
end

local function handle_progress(kind, client_id, token, value)
    local client = vim.lsp.get_client_by_id(client_id)
    local client_name = client and client.name or nil

    -- basedpyright/pyright reuse the same untitled "N file(s) to analyze"
    -- progress for startup analysis and for every edit. Show it when a file is
    -- opened, collapse all of its tokens into one row, and skip edit bursts.
    if client_name and is_python_analysis(client_name, value) then
        if now_ms() - state.last_edit < edit_suppress_ms then
            return
        end
        local key = "analyze:" .. tostring(client_id)
        local task = state.tasks[key]
        local token_key = tostring(token)

        if kind == "begin" or kind == "report" then
            if not task then
                state.seq = state.seq + 1
                task = {
                    key = key,
                    client_id = client_id,
                    client_name = client_name,
                    title = "",
                    done = false,
                    seq = state.seq,
                    tokens = {},
                }
                state.tasks[key] = task
            end
            task.tokens[token_key] = true
            task.client_name = client_name
            if value.message ~= nil then
                task.message = value.message
            end
            if value.percentage ~= nil then
                task.percentage = value.percentage
            end
            task.done = false
            task.done_at = nil
            task.updated_at = now_ms()
        elseif kind == "end" and task then
            task.tokens[token_key] = nil
            task.updated_at = now_ms()
            if next(task.tokens) == nil then
                task.done = true
                task.done_at = now_ms()
            end
        end
        return
    end

    local key = task_key(client_id, token)
    local task = state.tasks[key]
    if not task and is_uninformative_progress(value) then
        return
    end
    local name = client_name or (task and task.client_name) or "LSP"

    if kind == "begin" then
        state.seq = state.seq + 1
        state.tasks[key] = {
            key = key,
            client_id = client_id,
            client_name = name,
            title = value.title or (task and task.title) or "",
            message = value.message,
            percentage = value.percentage,
            done = false,
            seq = state.seq,
            updated_at = now_ms(),
        }
    elseif kind == "report" then
        if not task then
            state.seq = state.seq + 1
            task = {
                key = key,
                client_id = client_id,
                client_name = name,
                title = "",
                done = false,
                seq = state.seq,
            }
            state.tasks[key] = task
        end
        if client then
            task.client_name = client.name
        end
        if value.title and value.title ~= "" then
            task.title = value.title
        end
        if value.message ~= nil then
            task.message = value.message
        end
        if value.percentage ~= nil then
            task.percentage = value.percentage
        end
        task.done = false
        task.done_at = nil
        task.updated_at = now_ms()
    elseif kind == "end" then
        if not task then
            if not (value.title and value.title ~= "") then
                return
            end
            state.seq = state.seq + 1
            state.tasks[key] = {
                key = key,
                client_id = client_id,
                client_name = name,
                title = value.title,
                done = true,
                seq = state.seq,
                done_at = now_ms(),
                updated_at = now_ms(),
            }
            return
        end
        task.done = true
        task.done_at = now_ms()
        task.updated_at = now_ms()
    end
end

M.tick = tick
M.refresh = tick

function M.setup()
    define_highlights()

    local group = vim.api.nvim_create_augroup("SethyLspProgress", { clear = true })
    vim.api.nvim_create_autocmd("LspProgress", {
        group = group,
        callback = function(ev)
            local data = ev.data
            if not data or data.client_id == nil then
                return
            end
            local params = data.params or {}
            local value = type(params.value) == "table" and params.value or {}
            local kind = value.kind or ev.match
            local client_id = data.client_id
            local token = params.token
            local snapshot = {
                title = value.title,
                message = value.message,
                percentage = value.percentage,
            }
            vim.schedule(function()
                handle_progress(kind, client_id, token, snapshot)
                tick()
                ensure_timer()
            end)
        end,
    })
    vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        callback = function()
            define_highlights()
        end,
    })
    local function mark_edit()
        state.last_edit = now_ms()
    end
    for _, event in ipairs({ "TextChanged", "TextChangedI", "TextChangedP", "BufWritePost" }) do
        vim.api.nvim_create_autocmd(event, {
            group = group,
            callback = mark_edit,
        })
    end
    vim.api.nvim_create_autocmd("LspNotify", {
        group = group,
        callback = function(ev)
            local method = ev.data and ev.data.method
            if method == "textDocument/didChange" or method == "textDocument/didSave" then
                mark_edit()
            end
        end,
    })
    vim.api.nvim_create_autocmd("VimResized", {
        group = group,
        callback = function()
            state.win_w = nil
            if state.win and vim.api.nvim_win_is_valid(state.win) then
                tick()
            end
        end,
    })
    vim.api.nvim_create_autocmd("VimLeavePre", {
        group = group,
        callback = function()
            stop_timer()
            close_window()
        end,
    })
end

return M
