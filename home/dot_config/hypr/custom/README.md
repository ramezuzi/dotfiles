# Hyprland custom overrides

Files in this folder are loaded by `~/.config/hypr/hyprland.lua` right after
the module with the same name in `modules/`. They are meant for local
overrides and are not required: a missing file is skipped.

For example, `custom/input.lua`:

```lua
hl.config({
    input = {
        touchpad = { natural_scroll = true },
    },
})
```

`custom/keybinds.lua` can add or replace binds:

```lua
hl.bind("SUPER + D", hl.dsp.exec_cmd("dolphin"), { description = "Applications · Dolphin" })
```

Chezmoi does not manage the files you add here, so `chezmoi apply` will not
overwrite them. The repo only manages this README.
