-- Neovim 0.13's default CTRL-L clears search highlighting, updates diffs and
-- removes multicursors (|CTRL-L-default|). vim-tmux-navigator maps CTRL-L to
-- "navigate right", which otherwise hides that default. Keep both: while a
-- multicursor session is active, CTRL-L clears it; with no multicursors it
-- navigates right as before.
--
-- This lives in after/plugin so it runs after vim-tmux-navigator's mapping.

local mc_ns = vim.api.nvim_create_namespace('nvim.multicursor')

local function mc_active()
  return #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
end

vim.keymap.set('n', '<C-L>', function()
  local active = mc_active()

  vim.cmd('nohlsearch')
  vim.cmd('diffupdate')

  if active then
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    vim.cmd('redraw!')
    return
  end

  if vim.fn.exists(':TmuxNavigateRight') == 2 then
    vim.cmd('TmuxNavigateRight')
  else
    vim.cmd('wincmd l')
  end
end, { silent = true, desc = 'Clear multicursors / navigate right (CTRL-L)' })
