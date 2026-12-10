#!/usr/bin/env bash
# Liquid Glass: installs the Dark and Light global themes and their parts for the current user,
# then applies Dark (and, if you like, automatic switching between the two).
# Run ./install.sh --help for the options.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
LNF_ID="com.github.marakusa.liquidglass-dark"
LNF_LIGHT_ID="com.github.marakusa.liquidglass-light"
# Shell package holding only the Liquid Glass lock screen; the rest falls back to Plasma's own.
SHELL_ID="com.github.marakusa.liquidglass.desktop"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"

# source in this repo -> destination
declare -A DEST=(
    ["look-and-feel/$LNF_ID"]="$DATA/plasma/look-and-feel/$LNF_ID"
    ["look-and-feel/$LNF_LIGHT_ID"]="$DATA/plasma/look-and-feel/$LNF_LIGHT_ID"
    ["shell/$SHELL_ID"]="$DATA/plasma/shells/$SHELL_ID"
    ["desktoptheme/LiquidGlass-Dark"]="$DATA/plasma/desktoptheme/LiquidGlass-Dark"
    ["desktoptheme/LiquidGlass-Light"]="$DATA/plasma/desktoptheme/LiquidGlass-Light"
    ["aurorae/LiquidGlass-Dark"]="$DATA/aurorae/themes/LiquidGlass-Dark"
    ["aurorae/LiquidGlass-Light"]="$DATA/aurorae/themes/LiquidGlass-Light"
    ["color-schemes/LiquidGlassDark.colors"]="$DATA/color-schemes/LiquidGlassDark.colors"
    ["color-schemes/LiquidGlassLight.colors"]="$DATA/color-schemes/LiquidGlassLight.colors"
    ["kvantum/LiquidGlass"]="$CONFIG/Kvantum/LiquidGlass"
    ["icons/LiquidGlass"]="$DATA/icons/LiquidGlass"
    ["icons/LiquidGlass-Light"]="$DATA/icons/LiquidGlass-Light"
    ["wallpapers/LiquidGlassNight"]="$DATA/wallpapers/LiquidGlassNight"
)

GTK_THEME="WhiteSur-Dark"
GTK_THEME_LIGHT="WhiteSur-Light"
WHITESUR_ICONS="WhiteSur-dark"
WHITESUR_ICONS_LIGHT="WhiteSur-light"
# Switches the GTK theme with light/dark mode (a global theme can't); started at login.
GTK_SYNC="$HOME/.local/bin/liquid-glass-gtk-sync"
GTK_SYNC_AUTOSTART="$CONFIG/autostart/liquid-glass-gtk-sync.desktop"
CURSORS="WhiteSur-cursors"
WALLPAPER="$DATA/wallpapers/LiquidGlassNight/contents/images/7396x3900.jpg"
# The lock screen (kscreenlocker, started by KWin) takes its shell package from
# PLASMA_DEFAULT_SHELL. Setting it on KWin's service alone reaches the lock screen but not
# plasmashell, whose desktop layout file is named after its shell.
LOCK_DROPIN="$CONFIG/systemd/user/plasma-kwin_wayland.service.d/liquid-glass-lockscreen.conf"
SDDM_THEME="LiquidGlass"
SDDM_CONF="/etc/sddm.conf.d/10-liquid-glass.conf"

YES=0 DEPS=1 APPLY=1 LAYOUT="" WALLPAPER_SET=0 TWEAKS="" DOCK="" AUTO="" LOGIN="" LOGIN_ONLY=0 UNINSTALL=0

usage() {
    cat <<EOF
Usage: $0 [options]

Installs Liquid Glass Dark and Light into your home directory and switches the desktop to Dark.

  -y, --yes        Don't ask questions: take the default answers (install missing
                   dependencies, apply the theme, the panel layout and the KWin tweaks; stay
                   on Dark; the dock at login still needs --dock)
      --no-deps    Don't install missing dependencies, only report them
      --no-apply   Only copy the files; pick the theme later in System Settings
      --layout     Also replace your panels with the theme's layout (Liquid Shell top bar)
      --no-layout  Keep your panels as they are
      --wallpaper  Also set the Liquid Glass wallpaper on the desktop and the lock screen
                   (without it your wallpaper is left as it is, even with --yes)
      --tweaks     KWin extras: blur, Magic Lamp, rounded corners settings, faster animations
      --no-tweaks  Leave your KWin settings as they are
      --dock       Start liquid-dock at login (needs Liquid Shell installed)
      --auto-mode  Switch between Light and Dark automatically by time of day
      --no-auto-mode  Stay on Dark, the default (Light is still installed and can be picked by hand)
      --login-screen   Also use the Liquid Glass login screen: installs SDDM if needed with its
                   theme, copies your monitor layout, keyboard layout and picture to it, and
                   (after asking) makes SDDM your login manager. Needs sudo.
      --no-login-screen  Leave the login screen as it is (the default with --yes)
      --login-screen-only  Only do the login screen part; run it again after changing monitors
      --uninstall  Remove the installed theme files (your current settings stay as they are)
  -h, --help       Show this help
EOF
}

while (($#)); do
    case "$1" in
        -y|--yes) YES=1 ;;
        --no-deps) DEPS=0 ;;
        --no-apply) APPLY=0 ;;
        --layout) LAYOUT=1 ;;
        --no-layout) LAYOUT=0 ;;
        --wallpaper) WALLPAPER_SET=1 ;;
        --no-wallpaper) WALLPAPER_SET=0 ;;
        --tweaks) TWEAKS=1 ;;
        --no-tweaks) TWEAKS=0 ;;
        --dock) DOCK=1 ;;
        --auto-mode) AUTO=1 ;;
        --no-auto-mode) AUTO=0 ;;
        --login-screen) LOGIN=1 ;;
        --no-login-screen) LOGIN=0 ;;
        --login-screen-only) LOGIN=1 LOGIN_ONLY=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

bold=$'\e[1m' dim=$'\e[2m' yellow=$'\e[33m' green=$'\e[32m' reset=$'\e[0m'
[[ -t 1 ]] || bold="" dim="" yellow="" green="" reset=""
step() { printf '%s==>%s %s\n' "$bold" "$reset" "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '    %swarning:%s %s\n' "$yellow" "$reset" "$*"; }

# ask "question" default(y/n) -> 0 for yes
ask() {
    local q="$1" def="$2" reply
    if ((YES)) || [[ ! -t 0 ]]; then [[ "$def" == y ]]; return; fi
    local hint="[y/N]"; [[ "$def" == y ]] && hint="[Y/n]"
    read -r -p "    $q $hint " reply
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[Yy] ]]
}

have() { command -v "$1" >/dev/null 2>&1; }

kwrite() { kwriteconfig6 --notify "$@"; }

# --- login screen (SDDM) ---------------------------------------------------------------------
# The Liquid Glass login screen is an SDDM theme. This installs SDDM if needed and the theme,
# points SDDM at it with a Wayland greeter on KWin, gives SDDM's KWin your monitor and keyboard
# layout, and (after asking) makes SDDM the login manager. Every step that needs root uses sudo.
pkg_install() { # pkg_install name
    if have pacman; then sudo pacman -S --needed "$1"
    elif have apt-get; then sudo apt-get install -y "$1"
    elif have dnf; then sudo dnf install -y "$1"
    elif have zypper; then sudo zypper install -y "$1"
    else warn "install $1 with your package manager"; return 1; fi
}

setup_login_screen() {
    step "Login screen"
    if ! have sddm; then
        info "the Liquid Glass login screen needs SDDM"
        pkg_install sddm || { warn "SDDM isn't installed; skipping the login screen"; return; }
    fi
    if ! getent passwd sddm >/dev/null; then
        warn "SDDM's user 'sddm' doesn't exist; skipping the login screen"
        return
    fi

    local tmp
    tmp="$(mktemp -d)"
    "$ROOT/tools/assemble-sddm-theme.sh" "$tmp/LiquidGlass"
    sudo mkdir -p /usr/share/sddm/themes
    sudo rm -rf -- /usr/share/sddm/themes/LiquidGlass
    sudo cp -R "$tmp/LiquidGlass" /usr/share/sddm/themes/
    sudo chmod -R a+rX /usr/share/sddm/themes/LiquidGlass
    [[ "$(basename -- "$tmp")" == tmp.* ]] && rm -rf -- "$tmp"
    info "${dim}/usr/share/sddm/themes/LiquidGlass${reset}"

    local cursor=""
    has_icons "$CURSORS" && cursor="CursorTheme=$CURSORS"
    sudo mkdir -p "$(dirname "$SDDM_CONF")"
    sudo tee "$SDDM_CONF" >/dev/null <<EOF
# Written by liquid-glass-theme/install.sh --login-screen
[General]
DisplayServer=wayland
GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell

[Theme]
Current=$SDDM_THEME
$cursor

[Wayland]
CompositorCommand=kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1
EOF
    info "${dim}$SDDM_CONF${reset}"

    # SDDM's KWin reads its own copies of these: with yours, the login screen shows up on
    # the same monitor, with the same arrangement and keyboard layout as your desktop.
    local home f copied=()
    home="$(getent passwd sddm | cut -d: -f6)"
    if [[ -n "$home" && "$home" == /?* ]]; then
        sudo install -d -o sddm -g sddm -m 755 "$home/.config"
        for f in kwinoutputconfig.json kxkbrc kcminputrc; do
            if [[ -f "$CONFIG/$f" ]]; then
                sudo install -o sddm -g sddm -m 644 "$CONFIG/$f" "$home/.config/$f"
                copied+=("$f")
            fi
        done
        ((${#copied[@]})) && info "copied ${copied[*]} to SDDM; run $0 --login-screen-only again after changing monitors"
    fi

    # SDDM's own "primary screen" is whichever monitor KWin announced first, so tell the theme
    # which one is primary on your desktop (its connector name, e.g. DP-3).
    local primary=""
    if have kscreen-doctor; then
        primary="$(kscreen-doctor -o 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' \
            | awk '/^Output:/ { name = $3 } /^[[:space:]]*priority 1[[:space:]]*$/ { print name; exit }')"
    fi
    if [[ -n "$primary" ]]; then
        printf '[General]\nprimaryScreen=%s\n' "$primary" \
            | sudo tee "/usr/share/sddm/themes/$SDDM_THEME/theme.conf.user" >/dev/null
        info "login screen on $primary (your primary monitor)"
    else
        warn "couldn't tell your primary monitor (kscreen-doctor); the login screen uses SDDM's first one"
    fi

    # Your picture: SDDM and the lock screen read AccountsService's copy.
    local icon="/var/lib/AccountsService/icons/$USER"
    if [[ ! -e "$icon" && -f "$HOME/.face.icon" ]]; then
        sudo install -D -m 644 "$HOME/.face.icon" "$icon"
        info "your picture: $icon"
    fi

    local current
    current="$(systemctl show -p Id --value display-manager.service 2>/dev/null || true)"
    if [[ "$current" == sddm.service ]]; then
        info "SDDM is already your login manager"
    elif ask "Make SDDM your login manager${current:+ instead of ${current%.service}} (from the next boot)?" y; then
        if [[ -n "$current" ]]; then sudo systemctl disable "$current"; fi
        sudo systemctl enable --force sddm.service
        info "SDDM is your login manager from the next boot"
        [[ -n "$current" ]] && info "to go back: sudo systemctl disable sddm && sudo systemctl enable --force $current"
    else
        info "SDDM is set up but not enabled; to enable it: sudo systemctl enable --force sddm.service"
    fi
}

# Removes one of our own install directories. Refuses anything outside $HOME or not ours.
remove_ours() {
    local path="$1"
    [[ -n "$path" && "$path" == "$HOME"/* ]] || { echo "refusing to remove '$path'" >&2; exit 1; }
    case "$(basename -- "$path")" in
        "$LNF_ID"|"$LNF_LIGHT_ID"|"$SHELL_ID"|LiquidGlass|LiquidGlass-Dark|LiquidGlass-Light|LiquidGlassDark.colors|\
        LiquidGlassLight.colors|LiquidGlassNight) ;;
        *) echo "refusing to remove '$path'" >&2; exit 1 ;;
    esac
    rm -rf -- "$path"
}

# ---------------------------------------------------------------------------------------------
if ((UNINSTALL)); then
    step "Removing Liquid Glass"
    for src in "${!DEST[@]}"; do
        dst="${DEST[$src]}"
        if [[ -e "$dst" || -L "$dst" ]]; then remove_ours "$dst"; info "removed $dst"; fi
    done
    pkill -f "$GTK_SYNC" 2>/dev/null || true
    for f in "$GTK_SYNC" "$GTK_SYNC_AUTOSTART" "$LOCK_DROPIN"; do
        if [[ -e "$f" ]]; then rm -f -- "$f"; info "removed $f"; fi
    done
    kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel false
    systemctl --user daemon-reload 2>/dev/null || true
    info "The stock lock screen comes back at your next login."
    info "Your settings still point at the theme. Pick another global theme in System Settings."
    if [[ -e /usr/share/sddm/themes/$SDDM_THEME || -e $SDDM_CONF ]]; then
        info "The Liquid Glass login screen is still set up. To remove it:"
        info "  sudo rm -rf /usr/share/sddm/themes/$SDDM_THEME $SDDM_CONF"
        info "and to go back to Plasma Login Manager (if that's what you used before):"
        info "  sudo systemctl disable sddm && sudo systemctl enable --force plasmalogin"
    fi
    exit 0
fi

for tool in kwriteconfig6 plasma-apply-lookandfeel; do
    have "$tool" || { echo "$tool not found: this needs KDE Plasma 6." >&2; exit 1; }
done

if ((LOGIN_ONLY)); then
    setup_login_screen
    exit 0
fi

# --- dependencies ----------------------------------------------------------------------------
find_dir() { # find_dir name dir... -> 0 if <dir>/<name> exists in any
    local name="$1"; shift
    local d; for d in "$@"; do [[ -d "$d/$name" ]] && return 0; done; return 1
}
has_gtk_theme() { # has_gtk_theme [name], default the dark one
    find_dir "${1:-$GTK_THEME}" "$HOME/.themes" "$DATA/themes" /usr/share/themes /usr/local/share/themes
}
has_icons() { find_dir "$1" "$HOME/.icons" "$DATA/icons" /usr/share/icons /usr/local/share/icons; }
has_kvantum() { have kvantummanager || [[ -d /usr/share/Kvantum ]]; }
has_sf_fonts() { have fc-list && fc-list -q "SF Pro Display" && fc-list -q "SF Mono"; }


# Clones a WhiteSur repo into a temp dir and runs its installer (user-local install).
from_git() {
    local repo="$1"; shift
    have git || { warn "git is needed to fetch $repo"; return 1; }
    local tmp status=0
    tmp="$(mktemp -d)"
    info "fetching https://github.com/vinceliuice/$repo"
    { git clone --quiet --depth 1 "https://github.com/vinceliuice/$repo.git" "$tmp/$repo" \
        && (cd "$tmp/$repo" && ./install.sh "$@"); } || status=$?
    [[ -n "$tmp" && -d "$tmp" && "$(basename -- "$tmp")" == tmp.* ]] && rm -rf -- "$tmp"
    return "$status"
}

install_missing() {
    local missing=()
    has_kvantum || missing+=(kvantum)
    { has_gtk_theme && has_gtk_theme "$GTK_THEME_LIGHT"; } || missing+=(whitesur-gtk)
    { has_icons "$WHITESUR_ICONS" && has_icons "$WHITESUR_ICONS_LIGHT"; } || missing+=(whitesur-icons)
    has_icons "$CURSORS" || missing+=(whitesur-cursors)
    has_sf_fonts || missing+=(sf-fonts)

    if ((${#missing[@]} == 0)); then info "all present"; return; fi
    info "missing: ${missing[*]}"
    [[ " ${missing[*]} " == *" sf-fonts "* ]] &&
        info "(sf-fonts: Apple's SF Pro and SF Mono, AUR apple-sf-fonts; Apple's font licence applies)"
    if ((!DEPS)) || ! ask "Install them now?" y; then
        warn "skipped; the theme will fall back to Breeze for those parts"
        return
    fi

    local m
    for m in "${missing[@]}"; do
        case "$m" in
            kvantum)
                if have pacman; then sudo pacman -S --needed kvantum
                elif have apt-get; then sudo apt-get install -y qt6-style-kvantum
                elif have dnf; then sudo dnf install -y kvantum
                elif have zypper; then sudo zypper install -y kvantum-qt6
                else warn "install Kvantum with your package manager"; fi ;;
            whitesur-gtk)
                if have yay; then yay -S --needed whitesur-gtk-theme
                else from_git WhiteSur-gtk-theme -c dark -c light; fi ;;
            whitesur-icons)
                if have yay; then yay -S --needed whitesur-icon-theme
                else from_git WhiteSur-icon-theme; fi ;;
            whitesur-cursors)
                if have yay; then yay -S --needed whitesur-cursor-theme-git
                else from_git WhiteSur-cursors; fi ;;
            sf-fonts)
                if have yay; then yay -S --needed apple-sf-fonts
                else warn "SF fonts: install yay, then apple-sf-fonts from the AUR, or get them from https://developer.apple.com/fonts/"; fi ;;
        esac || warn "installing $m failed"
    done
}

step "Checking dependencies"
install_missing

HAS_SF=0
has_sf_fonts && HAS_SF=1
((HAS_SF)) || warn "SF Pro Display / SF Mono fonts not found; keeping your current fonts"

HAS_SHELL=0
compgen -G '/usr/lib*/qt6/plugins/plasma/applets/org.kde.liquidshell.topbar.so' >/dev/null && HAS_SHELL=1
((HAS_SHELL)) || warn "Liquid Shell (top bar + dock) isn't installed; the layout falls back to a stock top panel"

# --- copy files ------------------------------------------------------------------------------
step "Installing theme files"
for src in "${!DEST[@]}"; do
    dst="${DEST[$src]}"
    mkdir -p "$(dirname "$dst")"
    [[ -e "$dst" ]] && remove_ours "$dst"
    # -L: the checkout shares files between packages through symlinks (login/glass)
    cp -RL --preserve=mode,timestamps "$ROOT/$src" "$dst"
    info "${dim}$dst${reset}"
done
if have gtk-update-icon-cache; then
    for t in LiquidGlass LiquidGlass-Light; do
        gtk-update-icon-cache -q -f -t "$DATA/icons/$t" 2>/dev/null || true
    done
fi
mkdir -p "$(dirname "$GTK_SYNC")" "$(dirname "$GTK_SYNC_AUTOSTART")"
install -m 755 "$ROOT/bin/liquid-glass-gtk-sync" "$GTK_SYNC"
cat >"$GTK_SYNC_AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=Liquid Glass GTK sync
Comment=Switches the GTK theme with Liquid Glass light/dark mode
Exec=$GTK_SYNC
NoDisplay=true
X-KDE-autostart-phase=2
EOF
info "${dim}$GTK_SYNC (started at login)${reset}"

# Lock screen: KWin starts it, so only KWin's service gets the variable (see LOCK_DROPIN).
mkdir -p "$(dirname "$LOCK_DROPIN")"
cat >"$LOCK_DROPIN" <<EOF
# Liquid Glass lock screen (liquid-glass-theme). Delete this file for Plasma's own lock screen.
[Service]
Environment=PLASMA_DEFAULT_SHELL=$SHELL_ID
EOF
systemctl --user daemon-reload 2>/dev/null || true
info "${dim}$LOCK_DROPIN (lock screen, from your next login)${reset}"
if [[ "$(kreadconfig6 --file startkderc --group General --key systemdBoot 2>/dev/null)" == false ]]; then
    warn "Plasma isn't started through systemd here, so the Liquid Glass lock screen isn't used"
fi

if [[ -z "$LOGIN" ]]; then
    LOGIN=0
    ((!YES)) && [[ -t 0 ]] && ask "Use the Liquid Glass login screen too (switches your login manager to SDDM; needs sudo)?" y && LOGIN=1
fi
((LOGIN)) && setup_login_screen

if ((!APPLY)); then
    step "Done. Pick ${bold}Liquid Glass Dark${reset} or ${bold}Light${reset} in System Settings → Colors & Themes → Global Theme."
    exit 0
fi

# --- apply -----------------------------------------------------------------------------------
if [[ -z "$LAYOUT" ]]; then
    LAYOUT=0
    info "The theme's layout replaces ALL your panels and desktop widgets with the top bar."
    ask "Apply the panel layout too?" y && LAYOUT=1
fi

BACKUP="$CONFIG/liquid-glass-backup/$(date +%Y%m%d-%H%M%S)"
step "Backing up your current settings to $BACKUP"
mkdir -p "$BACKUP"
for f in kdeglobals kwinrc plasmarc kcminputrc ksplashrc kscreenlockerrc plasmashellrc \
         plasma-org.kde.plasma.desktop-appletsrc Kvantum/kvantum.kvconfig \
         gtk-3.0/settings.ini gtk-4.0/settings.ini xsettingsd/xsettingsd.conf; do
    if [[ -f "$CONFIG/$f" ]]; then
        mkdir -p "$BACKUP/$(dirname "$f")"
        cp -a "$CONFIG/$f" "$BACKUP/$f"
    fi
done

# Plasma builds the desktop for the current activity. When the activity manager has none (its
# saved state names an activity that no longer exists), a layout reset makes a desktop that
# belongs to no activity: the screen keeps its old look and wallpaper changes do nothing.
ensure_current_activity() {
    have qdbus6 || return 0
    local am=(qdbus6 org.kde.ActivityManager /ActivityManager/Activities) current first
    current="$("${am[@]}" CurrentActivity 2>/dev/null)" || return 0
    [[ -n $current ]] && return 0
    first="$("${am[@]}" ListActivities 2>/dev/null | head -n1)"
    if [[ -n $first ]] && "${am[@]}" SetCurrentActivity "$first" >/dev/null 2>&1; then
        info "no activity was current; switched to $("${am[@]}" ActivityName "$first" 2>/dev/null || echo "$first")"
        sleep 1   # let Plasma make the desktop for it
    else
        warn "Plasma has no current activity, so the desktop and wallpaper may not change"
    fi
}

step "Applying the global theme"
ensure_current_activity
lnf_args=(-a "$LNF_ID")
((LAYOUT)) && lnf_args+=(--resetLayout)
plasma-apply-lookandfeel "${lnf_args[@]}" >/dev/null

# The global theme only sets defaults; settings you changed by hand win over them. Set each part
# explicitly so the result is the same whatever was there before.
plasma-apply-colorscheme LiquidGlassDark >/dev/null 2>&1 || true
plasma-apply-desktoptheme LiquidGlass-Dark >/dev/null 2>&1 || true
has_icons "$CURSORS" && { plasma-apply-cursortheme "$CURSORS" >/dev/null 2>&1 || true; }
# kvantum-dark picks the theme's dark variant (LiquidGlassDark); Light's global theme sets kvantum.
kwrite --file kdeglobals --group KDE --key widgetStyle kvantum-dark
if [[ -x /usr/lib/plasma-changeicons ]]; then
    /usr/lib/plasma-changeicons LiquidGlass >/dev/null 2>&1 || true
else
    kwrite --file kdeglobals --group Icons --key Theme LiquidGlass
fi
kwrite --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwrite --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__LiquidGlass-Dark
kwrite --file kwinrc --group org.kde.kdecoration2 --key BorderSize NoSides
kwrite --file kwinrc --group org.kde.kdecoration2 --key BorderSizeAuto false
kwrite --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kwrite --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
kwrite --file ksplashrc --group KSplash --key Engine KSplashQML
kwrite --file ksplashrc --group KSplash --key Theme "$LNF_ID"
info "colors, Plasma style, icons, cursors, window decoration, splash"

step "Kvantum"
mkdir -p "$CONFIG/Kvantum"
# One theme with a Dark variant beside it: the kvantum / kvantum-dark widget style picks the variant.
kwriteconfig6 --file "$CONFIG/Kvantum/kvantum.kvconfig" --group General --key theme LiquidGlass
info "LiquidGlass, dark variant (restart apps to see it)"

step "GTK"
if has_gtk_theme; then
    if qdbus6 org.kde.GtkConfig /GtkConfig org.kde.GtkConfig.setGtkTheme "$GTK_THEME" >/dev/null 2>&1; then
        info "$GTK_THEME"
    else
        for v in 3.0 4.0; do
            kwriteconfig6 --file "$CONFIG/gtk-$v/settings.ini" --group Settings --key gtk-theme-name "$GTK_THEME"
        done
        info "$GTK_THEME (written to settings.ini; log out and in if GTK apps don't change)"
    fi
    for v in 3.0 4.0; do
        kwriteconfig6 --file "$CONFIG/gtk-$v/settings.ini" --group Settings --key gtk-application-prefer-dark-theme true
    done
else
    warn "$GTK_THEME isn't installed, GTK apps keep their theme"
fi
has_gtk_theme "$GTK_THEME_LIGHT" || warn "$GTK_THEME_LIGHT isn't installed, GTK apps stay dark in light mode"

step "Light and dark mode"
kwrite --file kdeglobals --group KDE --key DefaultDarkLookAndFeel "$LNF_ID"
kwrite --file kdeglobals --group KDE --key DefaultLightLookAndFeel "$LNF_LIGHT_ID"
if [[ -z "$AUTO" ]]; then
    AUTO=0
    ask "Switch between Liquid Glass Light and Dark automatically by time of day?" n && AUTO=1
fi
if ((AUTO)); then
    kwrite --file kdeglobals --group KDE --key AutomaticLookAndFeel true
    info "automatic (System Settings → Colors & Themes → Global Theme sets the times)"
else
    kwrite --file kdeglobals --group KDE --key AutomaticLookAndFeel false
    info "staying on Dark; pick Liquid Glass Light in System Settings for light mode"
fi
pkill -f "$GTK_SYNC" 2>/dev/null || true
setsid -f "$GTK_SYNC" >/dev/null 2>&1 </dev/null || true

if ((HAS_SF)); then
    step "Fonts"
    f=",-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kwrite --file kdeglobals --group General --key font "SF Pro Display,10$f"
    kwrite --file kdeglobals --group General --key menuFont "SF Pro Display,10$f"
    kwrite --file kdeglobals --group General --key toolBarFont "SF Pro Display,10$f"
    kwrite --file kdeglobals --group General --key smallestReadableFont "SF Pro Display,8$f"
    kwrite --file kdeglobals --group General --key fixed "SF Mono,10$f"
    kwrite --file kdeglobals --group WM --key activeFont "SF Pro Display,10$f"
    info "SF Pro Display 10, SF Mono 10"
fi

# The wallpaper is yours: it's only changed when asked for with --wallpaper.
if ((WALLPAPER_SET)); then
    step "Wallpaper"
    plasma-apply-wallpaperimage "$WALLPAPER" >/dev/null 2>&1 || warn "couldn't set the desktop wallpaper (is plasmashell running?)"
    # plasma-apply-wallpaperimage reports success even when Plasma has no desktop to put it on.
    if have qdbus6 && [[ $(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
            'print(desktops().length)' 2>/dev/null) == 0 ]]; then
        warn "Plasma has no desktop for the current activity, so the wallpaper didn't change; log out and back in, then run this again"
    fi
    kwrite --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALLPAPER"
    kwrite --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key PreviewImage "file://$WALLPAPER"
    info "desktop and lock screen"
fi

if [[ -z "$TWEAKS" ]]; then
    TWEAKS=0
    ask "Apply the KWin tweaks too (blur, Magic Lamp, rounded corners, faster animations)?" y && TWEAKS=1
fi
if ((TWEAKS)); then
    step "KWin tweaks"
    kwrite --file kwinrc --group Plugins --key blurEnabled true
    kwrite --file kwinrc --group Plugins --key magiclampEnabled true
    kwrite --file kwinrc --group Effect-magiclamp --key AnimationDuration 600
    kwrite --file kdeglobals --group KDE --key AnimationDurationFactor 0.25
    # Rounded corners and window shadows come from Liquid Rounded Corners (its defaults match
    # macOS Tahoe); the older KDE Rounded Corners effect would round the same windows twice.
    kwrite --file kwinrc --group Plugins --key liquidroundedcornersEnabled true
    kwrite --file kwinrc --group Plugins --key kwin4_effect_shapecornersEnabled false
    if ! compgen -G '/usr/lib*/qt6/plugins/kwin/effects/plugins/liquidroundedcorners.so' >/dev/null; then
        info "rounded corners need Liquid Rounded Corners (github.com/liquid-de/liquid-rounded-corners)"
    fi
    info "blur, Magic Lamp, rounded corners, animations 4x faster"
fi

if [[ -z "$DOCK" ]]; then
    DOCK=0
    ((!YES)) && [[ -t 0 ]] && ((HAS_SHELL)) && [[ ! -f "$CONFIG/autostart/org.kde.liquiddock.desktop" ]] \
        && ask "Start liquid-dock at login?" y && DOCK=1
fi
if ((DOCK)); then
    step "Dock"
    if [[ -f /usr/share/applications/org.kde.liquiddock.desktop ]]; then
        mkdir -p "$CONFIG/autostart"
        cp /usr/share/applications/org.kde.liquiddock.desktop "$CONFIG/autostart/"
        info "liquid-dock starts at login"
    else
        warn "liquid-dock isn't installed"
    fi
fi

have qdbus6 && qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

step "${green}Done.${reset}"
info "Restart open apps to pick up the Kvantum and GTK styles."
info "Your previous settings are in $BACKUP"
