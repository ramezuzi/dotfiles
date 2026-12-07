## MPD on Arch Linux

Install:

```bash
sudo pacman -S mpd mpc rmpc
```

This repo links `~/.config/mpd/mpd.conf` and a user service at
`~/.config/systemd/user/mpd.service`.

```bash
systemctl --user enable --now mpd
systemctl --user status mpd
```

The database, log, pid and state live in `~/.local/share/mpd/`, playlists in
`~/.local/share/mpd/playlists/`, and music is read from `~/Music`.

## Manually run mpd

```bash
mpd ~/.config/mpd/mpd.conf
```

Three ways to check whether MPD is running:

- `mpc status` (an error logs "Connection refused" when it is not running)
- `lsof -i TCP:6600` (6600 is the port in the config)
- `pgrep -fl mpd`

## Restart

```bash
pkill mpd
mpd ~/.config/mpd/mpd.conf
# or, with the user service:
systemctl --user restart mpd
```

The `mpds` alias in `.zshrc` also starts it with the custom config.
