# Liquid Glass (KDE Plasma 6 global themes, dark and light)

A dark and a light macOS-style global theme made to go with
[Liquid Shell](../liquid-shell) (the liquid glass dock and top bar). It packages the desktop look
that was put together by hand: the colours, Kvantum widget style, Plasma style, window decoration,
app icons, wallpaper and splash, plus GTK, fonts and a few KWin settings that a global theme
can't set by itself.

Plasma can switch between the two by time of day (see [Light and dark mode](#light-and-dark-mode)).

## Install

### Prerequisites

KDE Plasma 6. On Arch (CachyOS, or Manjaro, EndeavourOS), `yay`: the installer uses it for
Apple's SF fonts and for the WhiteSur GTK theme, icons and cursors. Without it (or off Arch) it
builds WhiteSur from its git repos (needs `git`; their installers can ask for their own build
tools) and doesn't install the SF fonts.

### Running it

```sh
./install.sh
```

Everything goes into your home directory (`~/.local/share`, `~/.config`); nothing needs root,
except installing missing dependencies through your package manager. The script:

1. checks for Kvantum, the WhiteSur GTK theme, icons and cursors, and Apple's SF Pro / SF Mono
   fonts, and offers to install the missing ones (pacman, or the AUR through `yay`;
   elsewhere from the upstream git repos; the fonts only through `yay`, see
   [Fonts](#fonts));
2. copies the theme parts (see below);
3. backs up your current settings to `~/.config/liquid-glass-backup/<date>/`;
4. applies the global theme, then sets each part explicitly (a global theme only sets defaults,
   so anything you once changed by hand would otherwise stay);
5. sets Kvantum, the GTK theme, SF Pro fonts (if installed), the wallpaper on the desktop and the
   lock screen.

It asks before replacing your panels and before the KWin tweaks (Enter, and `-y`, mean yes to
both), whether to switch between Light and Dark by time of day (Enter, and `-y`, mean no: it
stays on Dark), and before adding the dock to autostart. Options:

| Option | |
|---|---|
| `-y`, `--yes` | No questions, take the defaults: install missing dependencies and apply the theme, the panel layout and the KWin tweaks, and stay on Dark (automatic light/dark switching still needs `--auto-mode`, the dock at login `--dock`) |
| `--no-deps` | Only report missing dependencies |
| `--no-apply` | Only copy files; pick the theme later in System Settings → Colors & Themes → Global Theme |
| `--layout` / `--no-layout` | Replace / keep your panels |
| `--tweaks` / `--no-tweaks` | Apply / skip blur, Magic Lamp (600 ms), rounded-corner settings, animations 4× faster |
| `--dock` | Start `liquid-dock` at login |
| `--auto-mode` / `--no-auto-mode` | Switch between Light and Dark by time of day / stay on Dark (the default) |
| `--uninstall` | Remove the installed theme files (settings stay as they are) |

Restart open apps afterwards so they pick up the Kvantum and GTK styles.

## What's in it

| Part | Name | Based on |
|---|---|---|
| Global theme | `com.github.marakusa.liquidglass-dark` / `-light` | — |
| Colours | `LiquidGlassDark` / `LiquidGlassLight` | SilverGate 27 Dark (Dharam Dhurandhar), as tuned in `kdeglobals`; Light from MacVentura Light (Vince Liuice) with the same accent |
| Plasma style | `LiquidGlass-Dark` / `LiquidGlass-Light` | MacVentura-Dark (Vince Liuice). Light holds only the recoloured backgrounds, tooltips and buttons and falls back to Dark for the rest, which follows the colour scheme |
| Window decoration (Aurorae) | `LiquidGlass-Dark` / `LiquidGlass-Light` | McMojave (Vince Liuice) with a flat title bar (`#363636`, or white in Light) and flat traffic-light buttons, buttons on the left, no side borders |
| Widget style (Kvantum) | `LiquidGlass` (light) with `LiquidGlassDark` beside it | KSilverGate / MacVentura Kvantum (Vince Liuice). The `kvantum` widget style uses the light one, `kvantum-dark` the dark one |
| Icons | `LiquidGlass` / `LiquidGlass-Light` | Custom app icons in `icons-src/`, inherits WhiteSur-dark (or WhiteSur-light) for everything else |
| Cursors | WhiteSur-cursors | installed as a dependency |
| GTK | WhiteSur-Dark / WhiteSur-Light | installed as a dependency; switched by `liquid-glass-gtk-sync` |
| Splash | in the global theme | MacVentura-Dark splash |
| Wallpaper | `LiquidGlassNight` | Golden Gate at night |
| Fonts | SF Pro Display 10, SF Mono 10 | not included: AUR `apple-sf-fonts` on Arch, used only if installed |

### Light and dark mode

Both global themes are installed, and the installer registers them as Plasma's light and dark
themes (`DefaultLightLookAndFeel` / `DefaultDarkLookAndFeel` in `kdeglobals`). With automatic
switching on (it asks, default no; `--auto-mode`), Plasma moves between them by time of day; change the
times, or turn it off, in System Settings → Colors & Themes → Global Theme. Without it, pick
Liquid Glass Light or Dark there by hand.

A global theme can't change the GTK theme, so the installer also starts `liquid-glass-gtk-sync`
at login (`~/.local/bin`, `~/.config/autostart`). It watches for the colour scheme changing and
sets WhiteSur-Light or WhiteSur-Dark to match; with any other colour scheme it does nothing.
Restart Qt and GTK apps after a switch if they don't follow by themselves.

Both modes use the same wallpaper and splash.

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

`./tools/build-icons.sh` also writes `icons/LiquidGlass-Light`, which links to the same app icons.

`tools/gen-aurorae-buttons.py` regenerates the window buttons:

```sh
./tools/gen-aurorae-buttons.py aurorae/LiquidGlass-Dark
./tools/gen-aurorae-buttons.py aurorae/LiquidGlass-Light --light
```

## Fonts

On Arch (CachyOS, for example) with `yay`, the installer offers to install the AUR package
[`apple-sf-fonts`](https://aur.archlinux.org/packages/apple-sf-fonts) (`yay -S apple-sf-fonts`),
which downloads the fonts from Apple's developer site when it's built. Elsewhere, get SF Pro and
SF Mono from <https://developer.apple.com/fonts/> yourself; the installer uses them if
`fc-list` finds "SF Pro Display" and "SF Mono", and keeps your current fonts otherwise.

## Licences

The theme parts derived from Vince Liuice's MacVentura/McMojave themes and from Silver Gate 27 are
GPL-3.0, like this repository (see `LICENSE`). The app icons in `icons-src/` reproduce other
companies' logos and the wallpaper is someone else's artwork; check their terms before
publishing this repository. Apple's SF fonts are not included; the installer only offers to
install them through the AUR package, and Apple's font licence applies to them.
