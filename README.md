# omarchaphine

**Amphetamine for your Omarchy bar.** One click keeps your screen awake — indefinitely, or for the next 1, 2, or 4 hours. No extra daemon, no build step, nothing resident beyond the Omarchy shell you already run.

![License](https://img.shields.io/github/license/WillCraig/omarchaphine)
![Omarchy plugin](https://img.shields.io/badge/Omarchy-shell%20plugin-8b93a7)
![Platform](https://img.shields.io/badge/platform-Linux%20%C2%B7%20Wayland-8b93a7)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)

| Sleeping (`○`) | Staying awake (`●`) |
| --- | --- |
| ![Stay awake off](assets/stay-awake-off.png) | ![Stay awake on](assets/stay-awake-on.png) |

Named (inevitably) for **Omar**ch**y** + **amphetamine** — the macOS menu-bar app that does one thing: stop your Mac from falling asleep. This is the same idea for [Omarchy](https://omarchy.org/) (Hyprland + Quickshell).

## Install — one command

```bash
omarchy plugin add https://github.com/WillCraig/omarchaphine.git --enable --yes
omarchy bar put delvargo.stayawake --section right
```

That's it. Omarchy clones the plugin, validates it, and puts it on your bar. Updates are `omarchy plugin update delvargo.stayawake`; removal is below. No compiler, no package manager, no root.

## Use

Left-click the circle in your bar to drop the menu:

- **Stay Awake** — toggle sleep prevention on/off (checkmark = on)
- **For 1 hour / 2 hours / 4 hours** — timed sessions that release automatically, with a notification when they end

Right-click is a quick shortcut: it toggles between off and indefinite stay-awake without opening the menu.

The button turns into a filled, urgent-coloured `●` while sleep is blocked and stays in sync with every other way of flipping the same switch (the built-in StayAwake indicator, `omarchy toggle idle`, a keybinding…) because it reads the live state every 3 seconds.

## How it works

Third-party bar widgets can't reach the shell's first-party `omarchy.idle` service object, so omarchaphine drives the same state through the public CLI: `omarchy toggle idle stay-awake|allow-idle` touches/removes `~/.local/state/omarchy/indicators/stay-awake`, which the idle service watches and applies — the exact state the built-in indicator uses, persisted across shell restarts. Live state is read back from `omarchy shell idle status` every 3 seconds. Timed sessions run on a one-second QML timer and release the toggle when they expire.

It runs **inside** the already-running `omarchy-shell` (Quickshell) process, so the resident cost is effectively zero: no separate process sitting in memory pretending to be lightweight.

## Uninstall

```bash
omarchy plugin remove delvargo.stayawake
```

## Requirements

- Omarchy (Hyprland + the Omarchy shell) — that's the whole list.

## Limitations

- **Timed sessions don't survive a shell restart.** The countdown lives in a QML timer; if the shell restarts mid-session, stay-awake simply stays on until you toggle it off. The plain on/off toggle persists correctly.
- It blocks the screen → screensaver → lock idle cycle. It does not prevent you from suspending manually (lid close, power menu, `systemctl suspend`).

## License

MIT — see [LICENSE](LICENSE).
