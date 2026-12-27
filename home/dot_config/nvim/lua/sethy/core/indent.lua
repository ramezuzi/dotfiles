local M = {}

local WRAPPED_EXPR = "v:lua.require'sethy.core.indent'.wrapped()"

local function shiftwidth()
    local sw = vim.bo.shiftwidth
    if sw == 0 then
        sw = vim.bo.tabstop
    end
    return sw
end

-- Built-in indent scripts often call synID()/synstack() to ignore brackets
-- inside strings and comments. Right after insert-mode edits those syntax
-- states can be a line behind, so refresh the previous line before indenting.
local function refresh_syntax(lnum)
    if lnum <= 1 or vim.fn.has("syntax_items") == 0 then
        return
    end
    local prev = vim.fn.getline(lnum - 1)
    if prev ~= "" then
        vim.fn.synstack(lnum - 1, #prev)
    end
end

local function strip_python_comment(line)
    local i = 1
    local quote = nil
    while i <= #line do
        local char = line:sub(i, i)
        if quote then
            if char == "\\" then
                i = i + 1
            elseif line:sub(i, i + #quote - 1) == quote then
                i = i + #quote - 1
                quote = nil
            end
        elseif char == "#" then
            return line:sub(1, i - 1)
        elseif char == '"' or char == "'" then
            local triple = line:sub(i, i + 2)
            if triple == char:rep(3) then
                quote = triple
                i = i + 2
            else
                quote = char
            end
        end
        i = i + 1
    end
    return line
end

-- Python's bundled indent script does not know about `match`/`case` (both are
-- soft keywords since Python 3.10). When a `case` clause is typed, align it
-- under the nearest enclosing `match` statement, just like `elif`/`else`.
function M.python()
    local lnum = vim.v.lnum
    local line = strip_python_comment(vim.fn.getline(lnum))

    if line:match("^%s*case%f[%W]") and line:match(":%s*$") then
        local indent = vim.fn.indent(lnum)
        local equal_match
        for l = lnum - 1, 1, -1 do
            local text = strip_python_comment(vim.fn.getline(l))
            if text:match("^%s*match%f[%W]") and text:match(":%s*$") then
                local match_indent = vim.fn.indent(l)
                if match_indent < indent then
                    return match_indent + shiftwidth()
                elseif match_indent == indent and not equal_match then
                    equal_match = match_indent
                end
            end
        end
        if equal_match then
            return equal_match + shiftwidth()
        end
    end

    refresh_syntax(lnum)
    return vim.fn["python#GetIndent"](lnum)
end

-- Wrap a built-in indentexpr so its syntax checks see up-to-date state.
function M.wrap(buf, expr)
    vim.b[buf].sethy_indentexpr = expr
    vim.bo[buf].indentexpr = WRAPPED_EXPR
end

function M.wrapped()
    local lnum = vim.v.lnum
    refresh_syntax(lnum)
    local expr = vim.b.sethy_indentexpr
    if not expr or expr == "" then
        return -1
    end
    return vim.fn.eval(expr)
end

return M
