# Disk Usage — Omarchy bar plugin

A minimal Omarchy shell plugin: a bar icon that opens a popup showing **used and free space** for every real filesystem — with a fill bar and percentage per disk.

![preview](preview.png)

## Features

- One row per real filesystem (mount): name, mount path, fill bar, `used · free · %`
- Btrfs subvolumes of the same device are deduplicated (only the first mount is shown) — no `/home`, `/var/log`, `/var/cache/pacman/pkg` noise
- Small mounts (EFI, recovery) are filtered out (< 4 GiB)
- Refresh interval configurable (2–300 s, default 10 s)
- English / Russian, follows the Omarchy language live
- Built the Omarchy way: `Panel` + `KeyboardPanel`, i18n catalogs, `Text.PlainText` everywhere

## Install

```bash
omarchy plugin add https://github.com/zod1ak/omarchy-disk-usage --enable
```

The icon appears in the bar (default section: right). Click it for the popup.

## Settings

| Key | Type | Default | Description |
|---|---|---|---|
| `refreshSeconds` | integer | 10 | How often to poll `df` |

## Uninstall

```bash
omarchy plugin remove zero.disk-usage
```

## License

MIT
