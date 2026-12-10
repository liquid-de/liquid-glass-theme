#!/usr/bin/env bash
# Preview the Liquid Glass login screen, lock screen or splash straight from this checkout,
# in a nested KWin window: nothing is installed and your session isn't locked or logged out.
#
#   tools/preview.sh lock      lock screen (unlock it with your password, or close the window)
#   tools/preview.sh login     SDDM login screen, in SDDM's test mode if sddm is installed,
#                              else with stand-ins for SDDM (the password "test" logs in)
#   tools/preview.sh splash    the splash screen shown while Plasma starts
#
# Environment: PREVIEW_WIDTH / PREVIEW_HEIGHT (default 1600x1000), PREVIEW_OUTPUTS (default 1;
# 2 shows the screen on two nested monitors), PREVIEW_SCALE (default 1), PREVIEW_SHOT=file.png
# (save a screenshot of the nested screen after PREVIEW_SHOT_DELAY seconds, default 4, then quit),
# PREVIEW_PRIMARY (login: the nested monitor for the login controls, e.g. WL-1).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LNF_ID="com.github.marakusa.liquidglass-dark"
LNF="$ROOT/look-and-feel/$LNF_ID"
what="${1:-}"

case "$what" in
    lock|login|splash) ;;
    *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
esac

state="$(mktemp -d "${TMPDIR:-/tmp}/liquid-glass-preview.XXXXXX")"
trap 'rm -rf -- "$state"' EXIT

# A data dir that is your own ~/.local/share (fonts, wallpapers, icons) except that the Liquid
# Glass look-and-feel packages come from this checkout.
data="$state/share"
mkdir -p "$data/plasma/look-and-feel" "$data/plasma/shells"
real_data="${XDG_DATA_HOME:-$HOME/.local/share}"
for entry in "$real_data"/*; do
    [[ "$(basename -- "$entry")" == plasma ]] && continue
    ln -s "$entry" "$data/"
done
if [[ -d "$real_data/plasma" ]]; then
    for entry in "$real_data/plasma"/*; do
        case "$(basename -- "$entry")" in look-and-feel|shells) continue ;; esac
        ln -s "$entry" "$data/plasma/"
    done
fi
for pkg in "$ROOT"/look-and-feel/*; do
    ln -s "$pkg" "$data/plasma/look-and-feel/"
done
for pkg in "$ROOT"/shell/*; do
    ln -s "$pkg" "$data/plasma/shells/"
done

# Config: copies of the files these screens read, pointing the global theme at Liquid Glass.
config="$state/config"
mkdir -p "$config"
real_config="${XDG_CONFIG_HOME:-$HOME/.config}"
for f in kdeglobals kscreenlockerrc kxkbrc kcminputrc plasmarc fontconfig; do
    [[ -e "$real_config/$f" ]] && cp -r "$real_config/$f" "$config/"
done
kwriteconfig6 --file "$config/kdeglobals" --group KDE --key LookAndFeelPackage "$LNF_ID"
# KWin of the nested session: no lock screen of its own.
kwriteconfig6 --file "$config/kwinrc" --group Plugins --key blurEnabled true

case "$what" in
    lock)
        cmd=(env PLASMA_DEFAULT_SHELL=com.github.marakusa.liquidglass.desktop /usr/lib/kscreenlocker_greet --testing)
        ;;
    splash)
        cmd=(ksplashqml --test --window "$LNF_ID")
        ;;
    login)
        theme="$state/sddm-theme"
        "$ROOT/tools/assemble-sddm-theme.sh" "$theme"
        # PREVIEW_PRIMARY=WL-1: the login controls on that nested monitor, as install.sh sets it
        if [[ -n "${PREVIEW_PRIMARY:-}" ]]; then
            printf '[General]\nprimaryScreen=%s\n' "$PREVIEW_PRIMARY" > "$theme/theme.conf.user"
        fi
        greeter="$(command -v sddm-greeter-qt6 || true)"
        if [[ -n "$greeter" && -z "${PREVIEW_MOCK:-}" ]]; then
            cmd=("$greeter" --test-mode --theme "$theme")
        else
            # No SDDM (or PREVIEW_MOCK=1): stand-ins for SDDM's objects; the password "test" works.
            name="$(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1)"
            icon="/var/lib/AccountsService/icons/$USER"
            [[ -r "$icon" ]] || icon="$HOME/.face.icon"
            [[ -r "$icon" ]] || icon=""
            cmd=(qml6 "$ROOT/tools/sddm-mock/Mock.qml" -- "$theme" "${name:-$USER}" "$icon")
        fi
        ;;
esac

export XDG_DATA_HOME="$data" XDG_CONFIG_HOME="$config"
export XDG_CACHE_HOME="$state/cache" QML_DISABLE_DISK_CACHE=1

session="$state/session.sh"
{
    echo '#!/usr/bin/env bash'
    if [[ -n "${PREVIEW_SHOT:-}" ]]; then
        printf ' %q' "${cmd[@]}"; echo ' &'
        echo "sleep ${PREVIEW_SHOT_DELAY:-4}"
        printf 'spectacle --background --nonotify --fullscreen --output %q\n' "$(realpath -m -- "$PREVIEW_SHOT")"
        echo 'kill %1 2>/dev/null; wait'
    else
        printf 'exec'; printf ' %q' "${cmd[@]}"; echo
    fi
} > "$session"
chmod +x "$session"

log="${XDG_RUNTIME_DIR:-/tmp}/liquid-glass-preview.log"
echo "Opening the $what preview (KWin's output: $log)"
dbus-run-session -- kwin_wayland --socket "liquid-glass-preview-$$" --no-lockscreen \
    --width "${PREVIEW_WIDTH:-1600}" --height "${PREVIEW_HEIGHT:-1000}" \
    --output-count "${PREVIEW_OUTPUTS:-1}" --scale "${PREVIEW_SCALE:-1}" \
    --exit-with-session "$session" >"$log" 2>&1
