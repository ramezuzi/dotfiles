-- Build the small native helpers that some plugins need.
-- Safe to run repeatedly: each build is skipped when its artifact exists.

local M = {}

local function build(name, cmd, cwd, artifact)
    if artifact and vim.fn.filereadable(artifact) == 1 then
        return
    end
    if vim.fn.executable(cmd[1]) == 0 then
        vim.notify(("Skipping %s: %s is not installed"):format(name, cmd[1]), vim.log.levels.WARN)
        return
    end

    local ok, result = pcall(function()
        return vim.system(cmd, { cwd = cwd }):wait()
    end)

    if not ok or result.code ~= 0 then
        local err = ok and (result.stderr or result.stdout) or result
        vim.notify(("Could not build %s: %s"):format(name, tostring(err)), vim.log.levels.WARN)
    end
end

function M.ensure()
    local root = vim.fn.stdpath("data") .. "/site/pack/core/opt"

    -- LuaSnip needs jsregexp for snippet transformations.
    local luasnip = root .. "/LuaSnip"
    if vim.fn.isdirectory(luasnip) == 1 then
        build("LuaSnip jsregexp", { "make", "install_jsregexp" }, luasnip, luasnip .. "/deps/luasnip-jsregexp.so")
    end

    -- blink.cmp's optional Rust fuzzy matcher. The Lua fallback still works.
    local blink = root .. "/blink.cmp"
    if vim.fn.isdirectory(blink) == 1 then
        build(
            "blink.cmp fuzzy matcher",
            { "cargo", "build", "--release" },
            blink,
            blink .. "/target/release/libblink_cmp_fuzzy.so"
        )
    end

    -- SnipRun ships a prebuilt backend downloader.
    local sniprun = root .. "/sniprun"
    if vim.fn.isdirectory(sniprun) == 1 then
        build("SnipRun backend", { "bash", "install.sh" }, sniprun, sniprun .. "/target/release/sniprun")
    end
end

return M
