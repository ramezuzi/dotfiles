-- NOTE: pack hooks early autocmds

-- build step for fff.nvim
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(event)
        local spec = event.data.spec
        if not spec or spec.name ~= "fff.nvim" then
            return
        end
        if event.data.updated or vim.fn.isdirectory(vim.fn.stdpath("data") .. "/site/pack/core/opt/fff.nvim/target") == 0 then
            local ok, download = pcall(require, "fff.download")
            if ok then
                download.download_or_build_binary()
            end
        end
    end,
})

-- build LuaSnip/blink/SnipRun native helpers after their plugin is installed
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(event)
        local spec = event.data.spec
        if not spec then
            return
        end
        if spec.name == "LuaSnip" or spec.name == "blink.cmp" or spec.name == "sniprun" then
            require("sethy.plugins.native-build").ensure()
        end
    end,
})

-- auto run :TSUpdate on first install or when parsers change
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(event)
        -- only run on nvim-treesitter updates/installs
        if event.data.spec and event.data.spec.name == "nvim-treesitter" then
            -- force load plugin if it's not active yet (for vim.pack)
            if not event.data.active then
                vim.cmd.packadd("nvim-treesitter")
            end
            -- run :TSUpdate (:TSUpdateSync for blocking)
            vim.cmd("TSUpdate")
        end
    end,
})

