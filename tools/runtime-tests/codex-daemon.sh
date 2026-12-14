#!/bin/bash
# Opt-in network test. Pass an older installed daemon release directory for this platform.
# Run with a standalone Codex CLI installed and access to the official update service.
set -euo pipefail
hook="$(realpath "$(dirname "$0")/../../src/codex/self-update.sh")"
standalone="$(realpath "${CODEX_HOME:-$HOME/.codex}/packages/standalone/current")"
previous="$(realpath "${1:?Pass an older daemon release directory}")"
test_home="$(mktemp -d "$HOME/codex-test.XXXXXXXX")"
export HOME="$test_home" CODEX_HOME="$test_home/.codex"
cli="$test_home/.local/bin/codex"
cleanup() {
    "$cli" app-server daemon stop || true
    rm -rf "$test_home"
}
trap cleanup EXIT

seed_package() {
    local root="$CODEX_HOME/packages/$1" release="$2"
    mkdir -p "$root/releases"
    cp -a "$release" "$root/releases/"
    ln -s "$root/releases/${release##*/}" "$root/current"
    printf '%s' "${release##*/}" > "$root/auto-update-version"
    printf '%s\n' "${release##*/}" > "$root/selection-history"
}

seed_package standalone "$standalone"
mkdir -p "$HOME/.local/bin"
ln -s "$CODEX_HOME/packages/standalone/current/bin/codex" "$cli"
daemon="$CODEX_HOME/packages/app-server-daemon"
for state in stopped running; do
    seed_package app-server-daemon "$previous"
    if [ "$state" = running ]; then
        "$cli" app-server daemon start
    fi
    for expected in updated noUpdate; do
        timeout 180 bash "$hook" </dev/null > "$HOME/result"
        jq -Rne --arg expected "$expected" --arg state "$state" '
            [inputs | fromjson? | objects | select(has("managedCodexPath"))] |
            length == 1 and (.[0] |
            .status == $expected and
            (if $state == "running" then .runningVersion == .installedVersion else .runningVersion == null end))' < "$HOME/result"
        [ "$daemon/current" -ef "$daemon/releases/$(cat "$daemon/auto-update-version")" ]
    done
    if [ "$state" = running ]; then
        "$cli" app-server daemon stop
    fi
    mv "$daemon" "$HOME/$state"
done
