# zsh-vi-mode options. Sourced from ~/.zshrc before the plugin loads.
# Docs: https://github.com/jeffreytse/zsh-vi-mode

# Use jk in insert mode to go back to normal mode.
ZVM_VI_INSERT_ESCAPE_BINDKEY=jk

# Start every new command line in insert mode.
# zsh-vi-mode expects the mode value "i" here (not the word "insert").
ZVM_LINE_INIT_MODE=i

# Keep cursor shape per mode, but use a fat, steady block in every mode.
# zvm_config runs after the plugin defines its cursor constants.
ZVM_CURSOR_STYLE_ENABLED=true
zvm_config() {
  ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_BLOCK
  ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
  ZVM_VISUAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
  ZVM_VISUAL_LINE_MODE_CURSOR=$ZVM_CURSOR_BLOCK
  ZVM_OPPEND_MODE_CURSOR=$ZVM_CURSOR_BLOCK
}

# Text-object selection colours (Catppuccin Mocha).
ZVM_VI_HIGHLIGHT_FOREGROUND=#cdd6f4
ZVM_VI_HIGHLIGHT_BACKGROUND=#585b70

# Commands to run after zsh-vi-mode finishes initialising.
zvm_after_init_commands+=(
  'bindkey -M viins "^r" atuin-search-viins'
)
