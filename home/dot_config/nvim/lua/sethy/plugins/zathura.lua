-- Zathura PDF viewer integration.
--
--   <leader>zo  open the PDF under the cursor / beside the current TeX file
--               (or pick a PDF in the project when there is no obvious one)
--   <leader>zf  SyncTeX forward search: jump from the current TeX line to the
--               matching place in Zathura (compiles with tectonic if the PDF or
--               synctex data is missing/out of date)
--   <leader>zc  compile the current TeX file with SyncTeX data (tectonic)
--
-- Inverse search is handled on the Zathura side: Ctrl+Click in the PDF runs
-- ~/.local/bin/zathura-nvim-edit, which jumps this Neovim instance to the
-- source line.

local M = {}

local tex_exts = { tex = true, ltx = true, latex = true }

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "Zathura" })
end

local function is_file(path)
    local stat = vim.uv.fs_stat(path)
    return stat ~= nil and stat.type == "file"
end

local function find_zathura()
    local exe = vim.fn.exepath("zathura")
    if exe ~= "" then
        return exe
    end
    for _, candidate in ipairs({
        vim.fn.expand("~/.local/bin/zathura"),
        "/usr/bin/zathura",
    }) do
        if vim.fn.executable(candidate) == 1 then
            return candidate
        end
    end
    return nil
end

local function abs_path(path)
    return vim.fn.fnamemodify(path, ":p")
end

local function ext_of(path)
    return vim.fn.fnamemodify(path, ":e"):lower()
end

local function pdf_for_tex(tex)
    return vim.fn.fnamemodify(tex, ":r") .. ".pdf"
end

local function synctex_for_tex(tex)
    return vim.fn.fnamemodify(tex, ":r") .. ".synctex.gz"
end

local function render_path(path)
    return vim.fn.fnamemodify(path, ":~:.")
end

local function current_buffer_path()
    local name = vim.api.nvim_buf_get_name(0)
    if name == "" then
        return nil
    end
    return abs_path(name)
end

-- Return the path of the Oil entry under the cursor (if we are in Oil).
local function oil_cursor_path()
    if vim.bo.filetype ~= "oil" then
        return nil
    end
    local ok, oil = pcall(require, "oil")
    if not ok then
        return nil
    end
    local ok_entry, entry = pcall(oil.get_cursor_entry)
    local ok_dir, dir = pcall(oil.get_current_dir)
    if ok_entry and ok_dir and entry and dir and entry.name then
        return abs_path(dir .. "/" .. entry.name)
    end
    return nil
end

-- Expand a raw path from a command argument or <cfile> relative to both the
-- cwd and the current buffer's directory.
local function path_candidates(raw)
    raw = vim.trim(raw or "")
    raw = raw:gsub('^["\']', ""):gsub('["\']$', "")
    -- Markdown/LaTeX wrappers: (file.pdf), {file.pdf}, <file.pdf>
    raw = raw:gsub("^[({<]+", ""):gsub("[)}>]+$", "")
    if raw == "" then
        return {}
    end
    if raw:sub(1, 1) == "~" then
        raw = vim.fn.expand(raw)
    end

    local out, seen = {}, {}
    local function add(path)
        if not path or path == "" then
            return
        end
        local full = abs_path(path)
        if not seen[full] then
            seen[full] = true
            out[#out + 1] = full
        end
    end

    if raw:sub(1, 1) == "/" then
        add(raw)
    else
        add(raw) -- relative to cwd
        local buf = current_buffer_path()
        if buf then
            add(vim.fs.dirname(buf) .. "/" .. raw)
        end
        local oil_path = oil_cursor_path()
        if oil_path then
            add(vim.fs.dirname(oil_path) .. "/" .. raw)
        end
    end
    return out
end

-- Resolve a path to { pdf = ..., tex = ... } if it is a readable PDF, or a
-- TeX file whose sibling PDF exists.
local function resolve_path(path)
    if not path then
        return nil
    end
    local ext = ext_of(path)
    if ext == "pdf" then
        if is_file(path) then
            return { pdf = path, tex = nil }
        end
        return nil
    end
    if tex_exts[ext] and is_file(path) then
        local pdf = pdf_for_tex(path)
        if is_file(pdf) then
            return { pdf = pdf, tex = path }
        end
        return { pdf = nil, tex = path }
    end
    return nil
end

local function resolve_any(raw)
    for _, candidate in ipairs(path_candidates(raw)) do
        local hit = resolve_path(candidate)
        if hit and hit.pdf then
            return hit
        end
    end
    return nil
end

local function list_pdfs(cwd)
    local files = {}
    if vim.fn.executable("fd") == 1 then
        local ok, result = pcall(function()
            return vim.system(
                { "fd", "--type", "f", "--extension", "pdf", "--color", "never" },
                { cwd = cwd, text = true }
            ):wait(10000)
        end)
        if ok and result and result.code == 0 and result.stdout then
            for line in result.stdout:gmatch("[^\r\n]+") do
                files[#files + 1] = cwd .. "/" .. line
            end
        end
    end
    if #files == 0 then
        files = vim.fn.glob(cwd .. "/**/*.pdf", false, true)
    end
    table.sort(files)
    return files
end

local function launch_zathura(pdf, extra_args)
    local zathura = find_zathura()
    if not zathura then
        notify("zathura is not installed (or not in PATH).", vim.log.levels.ERROR)
        return false
    end
    local cmd = { zathura }
    for _, arg in ipairs(extra_args or {}) do
        cmd[#cmd + 1] = arg
    end
    cmd[#cmd + 1] = pdf
    local pid = vim.fn.jobstart(cmd, { detach = true })
    if pid <= 0 then
        notify("Could not launch zathura.", vim.log.levels.ERROR)
        return false
    end
    return true
end

local function pick_pdf(callback)
    local cwd = vim.fn.getcwd()
    local pdfs = list_pdfs(cwd)
    if #pdfs == 0 then
        notify("No PDF files found under " .. render_path(cwd), vim.log.levels.WARN)
        return
    end
    if #pdfs == 1 then
        callback(pdfs[1])
        return
    end
    local items = {}
    for _, pdf in ipairs(pdfs) do
        items[#items + 1] = vim.fn.fnamemodify(pdf, ":.")
    end
    vim.ui.select(items, { prompt = "Open PDF in Zathura" }, function(choice)
        if choice then
            callback(cwd .. "/" .. choice)
        end
    end)
end

-- Public: open a PDF (or the PDF belonging to a TeX file).
function M.open(arg)
    if arg and arg ~= "" then
        for _, candidate in ipairs(path_candidates(arg)) do
            local hit = resolve_path(candidate)
            if hit and hit.pdf then
                launch_zathura(hit.pdf)
                return
            end
            if hit and hit.tex and not hit.pdf then
                notify(
                    "PDF not found for " .. render_path(hit.tex) .. " — run :ZathuraCompile first.",
                    vim.log.levels.WARN
                )
                return
            end
        end
        notify("Not a readable PDF: " .. arg, vim.log.levels.WARN)
        return
    end

    -- Oil entry under the cursor.
    local oil_path = oil_cursor_path()
    if oil_path then
        local hit = resolve_path(oil_path)
        if hit and hit.pdf then
            launch_zathura(hit.pdf)
            return
        end
        if hit and hit.tex and not hit.pdf then
            notify(
                "PDF not found for " .. render_path(hit.tex) .. " — run :ZathuraCompile first.",
                vim.log.levels.WARN
            )
            return
        end
    end

    -- Current buffer: a PDF, or a TeX file with its sibling PDF.
    local buf = current_buffer_path()
    if buf then
        local hit = resolve_path(buf)
        if hit and hit.pdf then
            launch_zathura(hit.pdf)
            return
        end
        if hit and hit.tex and not hit.pdf then
            notify(
                "PDF not found for " .. render_path(hit.tex) .. " — run :ZathuraCompile first.",
                vim.log.levels.WARN
            )
            return
        end
    end

    -- File under the cursor (e.g. a .pdf/.tex path inside a markdown/TeX file).
    local cfile = vim.fn.expand("<cfile>")
    if cfile ~= "" then
        local hit = resolve_any(cfile)
        if hit and hit.pdf then
            launch_zathura(hit.pdf)
            return
        end
    end

    pick_pdf(function(pdf)
        launch_zathura(pdf)
    end)
end

local function current_tex()
    local buf = current_buffer_path()
    if not buf then
        notify("Current buffer has no file name.", vim.log.levels.WARN)
        return nil
    end
    if not tex_exts[ext_of(buf)] then
        notify("Current buffer is not a TeX file (.tex/.ltx/.latex).", vim.log.levels.WARN)
        return nil
    end
    return buf
end

local function save_if_modified(tex)
    local buf = current_buffer_path()
    if buf == tex and vim.bo.modified then
        local ok, err = pcall(vim.cmd, "silent write")
        if not ok then
            notify("Could not save " .. render_path(tex) .. ": " .. tostring(err), vim.log.levels.ERROR)
            return false
        end
    end
    return true
end

local function needs_build(tex, pdf)
    if not is_file(pdf) then
        return true
    end
    local synctex = synctex_for_tex(tex)
    local synctex_plain = vim.fn.fnamemodify(tex, ":r") .. ".synctex"
    local synctex_file = is_file(synctex) and synctex or (is_file(synctex_plain) and synctex_plain or nil)
    if not synctex_file then
        return true
    end
    local tex_stat = vim.uv.fs_stat(tex)
    local pdf_stat = vim.uv.fs_stat(pdf)
    local synctex_stat = vim.uv.fs_stat(synctex_file)
    if not tex_stat or not pdf_stat or not synctex_stat then
        return true
    end
    local built = math.max(pdf_stat.mtime.sec, synctex_stat.mtime.sec)
    return tex_stat.mtime.sec > built
end

local function compile_tex(tex)
    if vim.fn.executable("tectonic") == 0 then
        notify("tectonic is not installed (or not in PATH).", vim.log.levels.ERROR)
        return false
    end

    notify("Compiling " .. vim.fn.fnamemodify(tex, ":t") .. " with SyncTeX…")
    local ok, result = pcall(function()
        return vim.system(
            { "tectonic", "--synctex", tex },
            { cwd = vim.fs.dirname(tex), text = true }
        ):wait(600000)
    end)
    if not ok or not result then
        notify("tectonic failed to run.", vim.log.levels.ERROR)
        return false
    end
    if result.code ~= 0 then
        local output = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
        local lines = vim.split(output, "\n", { trimempty = true })
        local tail = {}
        for i = math.max(1, #lines - 7), #lines do
            tail[#tail + 1] = lines[i]
        end
        local msg = table.concat(tail, "\n")
        if msg == "" then
            msg = "tectonic exited with code " .. tostring(result.code)
        end
        notify("Compile failed:\n" .. msg, vim.log.levels.ERROR)
        return false
    end
    return true
end

-- Public: compile the current TeX file with SyncTeX data.
function M.compile()
    local tex = current_tex()
    if not tex then
        return nil
    end
    if not save_if_modified(tex) then
        return nil
    end
    if not compile_tex(tex) then
        return nil
    end
    local pdf = pdf_for_tex(tex)
    if not is_file(pdf) then
        notify("Compile finished but " .. render_path(pdf) .. " was not created.", vim.log.levels.ERROR)
        return nil
    end
    notify("Compiled " .. render_path(pdf))
    return tex, pdf
end

-- Public: SyncTeX forward search from the current TeX line to Zathura.
function M.forward()
    local tex = current_tex()
    if not tex then
        return
    end
    if not save_if_modified(tex) then
        return
    end

    local pdf = pdf_for_tex(tex)
    if needs_build(tex, pdf) then
        if not compile_tex(tex) then
            return
        end
    end
    if not is_file(pdf) then
        notify("PDF not found: " .. render_path(pdf), vim.log.levels.ERROR)
        return
    end

    local zathura = find_zathura()
    if not zathura then
        notify("zathura is not installed (or not in PATH).", vim.log.levels.ERROR)
        return
    end

    local cursor = vim.api.nvim_win_get_cursor(0)
    local line, column = cursor[1], cursor[2] + 1
    local position = string.format("%d:%d:%s", line, column, tex)
    local pid = vim.fn.jobstart(
        { zathura, "--synctex-forward", position, pdf },
        { detach = true }
    )
    if pid <= 0 then
        notify("Could not launch zathura.", vim.log.levels.ERROR)
    end
end

vim.api.nvim_create_user_command("ZathuraOpen", function(opts)
    M.open(opts.args)
end, { nargs = "?", complete = "file", desc = "Open a PDF (or the current TeX file's PDF) in Zathura" })

vim.api.nvim_create_user_command("ZathuraCompile", function()
    M.compile()
end, { desc = "Compile the current TeX file with SyncTeX data using tectonic" })

vim.api.nvim_create_user_command("ZathuraForward", function()
    M.forward()
end, { desc = "SyncTeX forward search: jump from the current TeX line to Zathura" })

vim.keymap.set("n", "<leader>zo", function()
    M.open()
end, { desc = "Open PDF in Zathura" })

vim.keymap.set("n", "<leader>zf", function()
    M.forward()
end, { desc = "Zathura SyncTeX forward search" })

vim.keymap.set("n", "<leader>zc", function()
    M.compile()
end, { desc = "Compile TeX with SyncTeX (tectonic)" })

return M
