# Liquid Glass (KDE Plasma 6 global themes, dark and light)

A dark and a light macOS-style global theme made to go with
[Liquid Shell](../liquid-shell) (the liquid glass dock and top bar). It packages the desktop look
that was put together by hand: the colours, Kvantum widget style, Plasma style, window decoration,
app icons, wallpaper and splash, plus GTK, fonts and a few KWin settings that a global theme
can't set by itself. It also brings a macOS-style lock screen, and optionally a matching login
screen (see [Login, lock and splash screens](#login-lock-and-splash-screens)).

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
5. sets Kvantum, the GTK theme and SF Pro fonts (if installed). Your wallpaper is left as it is:
   `--wallpaper` sets the Liquid Glass one on the desktop and the lock screen.

The Liquid Glass lock screen is installed with the theme files and is used from your next login.
The script also asks whether to set up the Liquid Glass login screen (Enter means yes, `-y`
means no); that part needs `sudo` and switches your login manager to SDDM.

It asks before replacing your panels and before the KWin tweaks (Enter, and `-y`, mean yes to
both), whether to switch between Light and Dark by time of day (Enter, and `-y`, mean no: it
stays on Dark), and before adding the dock to autostart. Options:

| Option | |
|---|---|
| `-y`, `--yes` | No questions, take the defaults: install missing dependencies and apply the theme, the panel layout and the KWin tweaks, and stay on Dark (automatic light/dark switching still needs `--auto-mode`, the dock at login `--dock`) |
| `--no-deps` | Only report missing dependencies |
| `--no-apply` | Only copy files; pick the theme later in System Settings → Colors & Themes → Global Theme |
| `--layout` / `--no-layout` | Replace / keep your panels |
| `--wallpaper` | Also set the Liquid Glass wallpaper on the desktop and the lock screen (off by default, also with `-y`) |
| `--tweaks` / `--no-tweaks` | Apply / skip blur, Magic Lamp (600 ms), rounded-corner settings, animations 4× faster |
| `--dock` | Start `liquid-dock` at login |
| `--auto-mode` / `--no-auto-mode` | Switch between Light and Dark by time of day / stay on Dark (the default) |
| `--login-screen` / `--no-login-screen` | Set up / skip the Liquid Glass login screen (SDDM, needs `sudo`; skipped by default with `-y`) |
| `--login-screen-only` | Only the login screen part. Run it again after changing your monitors, keyboard layout or picture |
| `--uninstall` | Remove the installed theme files (settings stay as they are) |

Restart open apps afterwards so they pick up the Kvantum and GTK styles.

## What's in it

| Part | Name | Based on |
|---|---|---|
| Global theme | `com.github.marakusa.liquidglass-dark` / `-light` | — |
| Colours | `LiquidGlassDark` / `LiquidGlassLight` | SilverGate 27 Dark (Dharam Dhurandhar), as tuned in `kdeglobals`; Light from MacVentura Light (Vince Liuice) with the same accent |
| Plasma style | `LiquidGlass-Dark` / `LiquidGlass-Light` | MacVentura-Dark (Vince Liuice). Light holds only the recoloured backgrounds, tooltips and buttons and falls back to Dark for the rest, which follows the colour scheme |
| Window decoration (Aurorae) | `LiquidGlass-Dark` / `LiquidGlass-Light` | McMojave (Vince Liuice) with a flat title bar (`#363636`, or white in Light) and glossy traffic-light buttons (gradient fill, darker rim, soft glow), buttons on the left, no side borders |
| Widget style (Kvantum) | `LiquidGlass` (light) with `LiquidGlassDark` beside it | KSilverGate / MacVentura Kvantum (Vince Liuice). The `kvantum` widget style uses the light one, `kvantum-dark` the dark one |
| Icons | `LiquidGlass` / `LiquidGlass-Light` | Custom app icons in `icons-src/`, inherits WhiteSur-dark (or WhiteSur-light) for everything else |
| Cursors | WhiteSur-cursors | installed as a dependency |
| GTK | WhiteSur-Dark / WhiteSur-Light | installed as a dependency; switched by `liquid-glass-gtk-sync` |
| Splash | in the global theme | Liquid Glass: the login screen's last picture, see below |
| Lock screen | shell package `com.github.marakusa.liquidglass.desktop` | Liquid Glass, see below |
| Login screen | SDDM theme `LiquidGlass` (optional) | Liquid Glass, see below |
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

### Login, lock and splash screens

All three use the same macOS layout and the same QML parts (`login/glass/`): the date and a large
clock in glass numerals at the top, your picture, name and a glass password field at the bottom,
and keyboard layout, battery and a power menu at the top right. The glass is drawn in QML (the
`liquidglass` KWin effect doesn't reach these screens): the wallpaper behind it, blurred and
brightened, with a lit rim.

- **Lock screen** (Meta+L, Lock, after suspend): Plasma 6 takes the lock screen from a *shell*
  package, not from the global theme. The theme installs one with only the lock screen
  (`shell/com.github.marakusa.liquidglass.desktop`; everything else falls back to Plasma's own)
  and points the lock screen at it with a systemd drop-in for KWin's service,
  `~/.config/systemd/user/plasma-kwin_wayland.service.d/liquid-glass-lockscreen.conf`
  (`PLASMA_DEFAULT_SHELL`). Only KWin gets that variable, so Plasma's desktop and panels are
  untouched. It applies from your next login; delete the file to get Plasma's lock screen back.
  It needs Plasma started through systemd (the default).
- **Login screen**: Plasma Login Manager can't be themed, so this is an SDDM theme
  (`sddm/LiquidGlass`). `--login-screen` installs SDDM if needed and the theme to
  `/usr/share/sddm/themes/LiquidGlass`, writes `/etc/sddm.conf.d/10-liquid-glass.conf` (the
  theme, and a Wayland greeter on KWin), copies your `kwinoutputconfig.json`, `kxkbrc` and
  `kcminputrc` to SDDM's home so the login screen uses your monitor arrangement and keyboard
  layout, puts the login controls on your desktop's primary monitor (`primaryScreen=DP-3` in the
  theme's `theme.conf.user`; SDDM's own choice is just the first monitor KWin finds), and then asks before making SDDM your login manager (from the next boot). It
  prints how to switch back.
- **Splash**: after you log in, the login screen fades to just your picture and a spinner. The
  splash starts on exactly that picture and KWin fades it into the desktop. The one black moment
  left is while SDDM's KWin hands the screens over to your session's KWin.

#### Trying them without logging out

```sh
tools/preview.sh lock     # the lock screen; unlock it with your password or close the window
tools/preview.sh login    # the login screen (SDDM's test mode, or stand-ins: password "test")
tools/preview.sh splash
```

Each opens in a nested KWin window and runs straight from this checkout, without installing
anything or locking your session. `PREVIEW_WIDTH`, `PREVIEW_HEIGHT`, `PREVIEW_SCALE` and
`PREVIEW_OUTPUTS=2` (two screens; with `PREVIEW_PRIMARY=WL-1` the login controls go on the
second) change the window; `PREVIEW_SHOT=file.png` saves a screenshot
and closes it.

### Layout

With "desktop and window layout" ticked (or `--layout`), the primary screen gets the Liquid Shell
top bar, other screens a slim top bar with a clock, and all desktops get the wallpaper. The dock
is the `liquid-dock` app, not a panel, so it's started from autostart (`--dock`). Without
Liquid Shell installed, the primary screen gets a stock Plasma top panel (launcher, global menu,
system tray, clock) instead.

## Icons

`icons-src/` holds the source images (from macOSicons-style sets, padded with a transparent margin
so the icon body fills 87.5% of the image, like WhiteSur's icons, to look the same size in the
dock), and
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

`tools/gen-aurorae-buttons.py` regenerates the window buttons (the colours and geometry are at the top of the script):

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
