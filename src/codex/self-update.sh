#!/bin/bash
# Run by poststart.sh in the background: updates Codex, then deletes installed releases
# that neither the current link nor a running process uses, since each update leaves
# another release on the volume. A running codex still executes bwrap and rg from its
# release, so a session started before the update finished keeps its release.
# Paths are compared resolved because ~/.codex itself links to the volume.
set -uo pipefail
export PATH="$HOME/.local/bin:$PATH"

codex update
status=$?

# An explicit daemon update can undo a pin or override disabled automatic updates.
# The installer records the selected latest-channel release in auto-update-version.
daemon_auto_update_enabled() {
    local codex_home="${CODEX_HOME:-$HOME/.codex}"
    local daemon="$codex_home/packages/app-server-daemon"
    local settings="$codex_home/app-server-daemon/settings.json"
    local release
    [ -x "$daemon/current/bin/codex" ] && [ -s "$daemon/auto-update-version" ] || return 1
    release="$(cat "$daemon/auto-update-version")" || return 1
    [ "$daemon/current" -ef "$daemon/releases/$release" ] || return 1
    # A dangling link still counts as present so it fails closed below.
    [ -e "$settings" ] || [ -L "$settings" ] || return 0
    if ! command -v jq >/dev/null; then
        echo "Skipping daemon update because jq is not installed to read $settings." >&2
        return 1
    fi
    # Fail closed on empty or malformed settings rather than override a possible opt-out.
    local enabled
    enabled="$(jq -c '.updater.autoUpdateEnabled | if . == null then true else . end' "$settings")" || enabled=invalid
    case "$enabled" in
        true) return 0 ;;
        false) return 1 ;;
        *) echo "Skipping daemon update because $settings has no valid update preference." >&2; return 1 ;;
    esac
}

if [ "$status" -eq 0 ] && daemon_auto_update_enabled; then
    # Bounded so a stalled update service cannot block the release cleanup below.
    timeout 300 codex app-server daemon update || status=$?
fi

root="$HOME/.codex/packages/standalone"
keep=()
[ -L "$root/current" ] && keep+=("$(readlink -f "$root/current")")
for exe in /proc/[0-9]*/exe; do
    target="$(readlink -f "$exe" 2>/dev/null)" && keep+=("$target")
done
releases="$(readlink -f "$root/releases")"
for release in "$root"/releases/*; do
    # Only real release directories; a link could point at user data outside releases/.
    [ -d "$release" ] && [ ! -L "$release" ] || continue
    release="$(readlink -f "$release")"
    [ "${release%/*}" = "$releases" ] || continue
    used=false
    for target in "${keep[@]}"; do
        [[ "$target" = "$release" || "$target" = "$release"/* ]] && used=true
    done
    if [ "$used" = false ]; then
        echo "Removing unused $release"
        rm -rf "$release"
    fi
done
exit "$status"
