#!/bin/bash
# SPDX-License-Identifier: MIT
# Run from the OpenWrt source directory; called after package/settings overrides.
set -euo pipefail

ROOT=${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}
TAILSCALE_LUCI_REV=534eb3f3acba24dac4e6fee9fa33049b004ef121
XXMESH_REV=dfa7abb8bd021463d7dbf68a1e1638ce18e42a71
XXMESH_AGENT_REV=a5181cd4c22c9b7c99aff51b7a6cb4f208ca4377

enabled() { [[ "${!1:-false}" == true ]]; }

clone_pinned() {
    local repo=$1 rev=$2 dest=$3
    # A fresh build tree is expected; never leave duplicate feed definitions.
    git clone --no-checkout "https://github.com/$repo.git" "$dest"
    git -C "$dest" checkout --detach "$rev"
}

packages() {
    # Remove only exact package directories/symlinks, not similarly named apps.
    local name
    # These repositories expose zmesh package names, not xxmesh package names.
    for name in zmesh zmesh-agent luci-app-zmesh; do
        find ./feeds ./package/feeds -name "$name" -prune -exec rm -rf {} +
    done
    clone_pinned xxxpush/xxmesh "$XXMESH_REV" ./package/xxmesh
    clone_pinned xxxpush/xxmesh-agent "$XXMESH_AGENT_REV" ./package/xxmesh-agent
    find ./feeds ./package/feeds -name luci-app-tailscale -prune -exec rm -rf {} +
    clone_pinned asvow/luci-app-tailscale "$TAILSCALE_LUCI_REV" ./package/luci-app-tailscale
    # The requested UI owns these files; do not install a second copy from
    # the daemon package (as documented by the UI upstream).
    sed -i '/\/etc\/init\.d\/tailscale/d; /\/etc\/config\/tailscale/d' ./feeds/packages/net/tailscale/Makefile

}

set_config() {
    local symbol=$1 value=$2
    sed -i "/^${symbol}=/d; /^# ${symbol} is not set$/d" .config
    if [[ "$value" == n ]]; then
        printf '# %s is not set\n' "$symbol" >> .config
    else
        printf '%s=%s\n' "$symbol" "$value" >> .config
    fi
}

configure() {
    local line symbol value
    while IFS= read -r line; do
        [[ "$line" == CONFIG_*=* ]] || continue
        symbol=${line%%=*}; value=${line#*=}
        set_config "$symbol" "$value"
    done < "$ROOT/Config/COMMON.txt"

}

verify() {
    # defconfig silently drops unknown or unavailable packages. Fail visibly.
    local line symbol value failed=0
    while IFS= read -r line; do
        [[ "$line" == CONFIG_*=* ]] || continue
        symbol=${line%%=*}; value=${line#*=}
        if [[ "$value" == y ]]; then
            if ! grep -qxF "$line" .config; then
                echo "::error::Required option missing after defconfig: $line"
                failed=1
            fi
        elif grep -qxF "$symbol=y" .config || grep -qxF "$symbol=m" .config; then
            echo "::error::Disabled option still selected: $symbol"
            failed=1
        fi
    done < "$ROOT/Config/COMMON.txt"
    return "$failed"
}

case "${1:-}" in
    packages) packages ;;
    config) configure ;;
    verify) verify ;;
    *) echo 'Usage: Extras.sh packages|config|verify' >&2; exit 2 ;;
esac
