# Liquid Glass Dark (KDE Plasma 6 global theme)

A dark, macOS-style global theme made to go with
[Liquid Shell](../liquid-shell) (the liquid glass dock and top bar). It packages the desktop look
that was put together by hand: the colours, Kvantum widget style, Plasma style, window decoration,
app icons, wallpaper and splash, plus GTK, fonts and a few KWin settings that a global theme
can't set by itself.

## Install

```sh
./install.sh
```

Everything goes into your home directory (`~/.local/share`, `~/.config`); nothing needs root,
except installing missing dependencies through your package manager. The script:

1. checks for Kvantum and the WhiteSur GTK theme, icons and cursors, and offers to install the
   missing ones (pacman, or the AUR through `paru`/`yay`; elsewhere from the upstream git repos);
2. copies the theme parts (see below);
3. backs up your current settings to `~/.config/liquid-glass-backup/<date>/`;
4. applies the global theme, then sets each part explicitly (a global theme only sets defaults,
   so anything you once changed by hand would otherwise stay);
5. sets Kvantum, the GTK theme, SF Pro fonts (if installed), the wallpaper on the desktop and the
   lock screen.

It asks before replacing your panels, before the KWin tweaks and before adding the dock to
autostart. Options:

| Option | |
|---|---|
| `-y`, `--yes` | No questions: install missing dependencies and apply (layout, tweaks and dock still need their flags) |
| `--no-deps` | Only report missing dependencies |
| `--no-apply` | Only copy files; pick the theme later in System Settings → Colors & Themes → Global Theme |
| `--layout` / `--no-layout` | Replace / keep your panels |
| `--tweaks` | Blur, Magic Lamp (600 ms), rounded-corner settings, animations 4× faster |
| `--dock` | Start `liquid-dock` at login |
| `--uninstall` | Remove the installed theme files (settings stay as they are) |

Restart open apps afterwards so they pick up the Kvantum and GTK styles.

## What's in it

| Part | Name | Based on |
|---|---|---|
| Global theme | `com.github.marakusa.liquidglass-dark` | — |
| Colours | `LiquidGlassDark` | SilverGate 27 Dark (Dharam Dhurandhar), as tuned in `kdeglobals` |
| Plasma style | `LiquidGlass-Dark` | MacVentura-Dark (Vince Liuice) |
| Window decoration (Aurorae) | `LiquidGlass-Dark` | McMojave (Vince Liuice) with glossy "Golden Gate" buttons, buttons on the left, no side borders |
| Widget style (Kvantum) | `LiquidGlass` / `LiquidGlassDark` | KSilverGate / MacVentura Kvantum (Vince Liuice) |
| Icons | `LiquidGlass` | Custom app icons in `icons-src/`, inherits WhiteSur-dark for everything else |
| Cursors | WhiteSur-cursors | installed as a dependency |
| GTK | WhiteSur-Dark | installed as a dependency |
| Splash | in the global theme | MacVentura-Dark splash |
| Wallpaper | `LiquidGlassNight` | Golden Gate at night |
| Fonts | SF Pro Display 10, SF Mono 10 | not included, used only if installed |

### Layout

With "desktop and window layout" ticked (or `--layout`), the primary screen gets the Liquid Shell
top bar, other screens a slim top bar with a clock, and all desktops get the wallpaper. The dock
is the `liquid-dock` app, not a panel, so it's started from autostart (`--dock`). Without
Liquid Shell installed, the primary screen gets a stock Plasma top panel (launcher, global menu,
system tray, clock) instead.

## Icons

`icons-src/` holds the source images (about 206 px, from macOSicons-style sets), and
`icons-src/icons.map` says which icon names each one provides. An app's icon changes when its
`.desktop` file's `Icon=` value is in the map; to cover another app, add its `Icon=` value to the
line and rebuild:

```sh
./tools/build-icons.sh
```

That renders `icons/LiquidGlass/apps/<size>/` at 16–256 px (aliases are symlinks) and writes
`index.theme`. It needs ImageMagick 7. The built theme is committed, so installing doesn't.

Apps whose `.desktop` file has an absolute `Icon=` path (Docker Desktop's, for one, or a copy in
`~/.local/share/applications` edited to point at an image) ignore the icon theme.

`tools/gen-aurorae-buttons.py` regenerates the window buttons.

## Licences

The theme parts derived from Vince Liuice's MacVentura/McMojave themes and from Silver Gate 27 are
GPL-3.0, like this repository (see `LICENSE`). The app icons in `icons-src/` reproduce other
companies' logos and the wallpaper is someone else's artwork; check their terms before
publishing this repository. Apple's SF fonts are not included.
