#!/bin/bash
# SPDX-License-Identifier: MIT
# Run from the OpenWrt source directory; called after package/settings overrides.
set -euo pipefail

ROOT=${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}
ONU_REV=3cb13560459f1d51136dac662baa1f399028b2b4
TAILSCALE_LUCI_REV=534eb3f3acba24dac4e6fee9fa33049b004ef121
XXMESH_REV=dfa7abb8bd021463d7dbf68a1e1638ce18e42a71
XXMESH_AGENT_REV=a5181cd4c22c9b7c99aff51b7a6cb4f208ca4377

enabled() { [[ "${!1:-false}" == true ]]; }
is_airoha() { [[ "${WRT_CONFIG:-}" == AIROHA || "${WRT_CONFIG:-}" == AIROHA-AN758* ]]; }
onu_enabled() { is_airoha && [[ "${WRT_ONU_APP:-true}" != false ]]; }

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
    if is_airoha && { onu_enabled || enabled WRT_ONU_DEBUG || enabled WRT_ONU_STATUS; }; then
        for name in luci-app-onu airoha-ponctl airoha-pond airoha-pon-daemons airoha-pon-debug luci-app-pon-status; do
            find ./feeds ./package/feeds -name "$name" -prune -exec rm -rf {} +
        done
        clone_pinned naoki66/OpenWrt_ONU_CONFIG "$ONU_REV" ./package/onu-config
    fi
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

    if [[ "${WRT_CONFIG:-}" == AIROHA-AN7581 ]]; then
        # sound-core depends on this feature gate without selecting it.
        # Selecting the codec alone is silently discarded by defconfig.
        set_config CONFIG_PACKAGE_audio-support y
        # Build the Multi-EVB audio dependency without adding it to every
        # device rootfs. Preserve an explicit built-in selection if provided.
        if ! grep -qxF 'CONFIG_PACKAGE_kmod-sound-soc-an7581-wm8960=y' .config; then
            set_config CONFIG_PACKAGE_kmod-sound-soc-an7581-wm8960 m
        fi
    fi

    if is_airoha; then
        if onu_enabled; then
            # ONU incorporates the old PON/IPTV UI and ships the same helpers.
            # Device defaults can reinstall those packages despite .config=n.
            "${PYTHON3:-python3}" "$ROOT/Scripts/prepare-onu.py"
            for symbol in luci-app-pon luci-app-iptv luci-i18n-pon-zh-cn luci-i18n-iptv-zh-cn; do
                set_config "CONFIG_PACKAGE_$symbol" n
            done
        fi
        # luci-app-onu requires both Rust backends; they are not optional extras.
        value=n; if onu_enabled; then value=y; fi
        set_config CONFIG_PACKAGE_luci-app-onu "$value"
        set_config CONFIG_PACKAGE_airoha-ponctl "$value"
        set_config CONFIG_PACKAGE_airoha-pond "$value"
        value=n; if enabled WRT_ONU_DEBUG; then value=y; fi
        set_config CONFIG_PACKAGE_airoha-pon-debug "$value"
        value=n; if enabled WRT_ONU_STATUS; then value=y; fi
        set_config CONFIG_PACKAGE_luci-app-pon-status "$value"
    fi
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
    if [[ "${WRT_CONFIG:-}" == AIROHA-AN7581 ]]; then
        if ! grep -qxF 'CONFIG_PACKAGE_audio-support=y' .config; then
            echo '::error::AN7581 audio-support must be enabled; sound-core and the Multi-EVB codec depend on it'
            failed=1
        fi
        if ! grep -qxE 'CONFIG_PACKAGE_kmod-sound-soc-an7581-wm8960=[my]' .config; then
            echo '::error::AN7581 Multi-EVB requires kmod-sound-soc-an7581-wm8960; it was dropped by defconfig'
            failed=1
        fi
    fi
    if is_airoha; then
        if onu_enabled; then
            for symbol in luci-app-pon luci-app-iptv luci-i18n-pon-zh-cn luci-i18n-iptv-zh-cn; do
                if grep -qxF "CONFIG_PACKAGE_$symbol=y" .config || grep -qxF "CONFIG_PACKAGE_$symbol=m" .config; then
                    echo "::error::Legacy package conflicts with luci-app-onu: $symbol"
                    failed=1
                fi
            done
        fi
        local entry
        for entry in "luci-app-onu:WRT_ONU_APP" "airoha-ponctl:WRT_ONU_APP" "airoha-pond:WRT_ONU_APP" "airoha-pon-debug:WRT_ONU_DEBUG" "luci-app-pon-status:WRT_ONU_STATUS"; do
            symbol=CONFIG_PACKAGE_${entry%%:*}
            value=n
            if [[ "${entry#*:}" == WRT_ONU_APP ]]; then
                if onu_enabled; then value=y; fi
            elif enabled "${entry#*:}"; then value=y; fi
            if [[ "$value" == y ]]; then
                if ! grep -qxF "$symbol=y" .config; then
                    echo "::error::ONU dependency unavailable: $symbol"; failed=1
                fi
            elif grep -qxF "$symbol=y" .config || grep -qxF "$symbol=m" .config; then
                echo "::error::ONU option disabled but selected: $symbol"; failed=1
            fi
        done
    fi
    return "$failed"
}

case "${1:-}" in
    packages) packages ;;
    config) configure ;;
    verify) verify ;;
    *) echo 'Usage: Extras.sh packages|config|verify' >&2; exit 2 ;;
esac
