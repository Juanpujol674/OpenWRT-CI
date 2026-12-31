#!/bin/bash
# SPDX-License-Identifier: MIT
# Host smoke build: execute the pinned OpenWrt package build/install recipes.
# This checks source compilation and package paths, not target SDK compatibility.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf -- "$WORK"' EXIT

for item in 'xxmesh:XXMESH_REV' 'xxmesh-agent:XXMESH_AGENT_REV'; do
    repo=${item%%:*}
    revision=$(sed -n "s/^${item#*:}=//p" "$ROOT/Scripts/Extras.sh")
    [[ "$revision" =~ ^[0-9a-f]{40}$ ]]
    git clone --no-checkout "https://github.com/xxxpush/$repo.git" "$WORK/$repo"
    git -C "$WORK/$repo" checkout --detach "$revision"
done

mkdir -p "$WORK/sdk/include"
cat > "$WORK/sdk/rules.mk" <<'MAKE'
INCLUDE_DIR:=$(TOPDIR)/include
TARGET_CC:=gcc
TARGET_CFLAGS:=-Os
CP:=cp -fpR
INSTALL_DIR:=install -d -m0755
INSTALL_BIN:=install -m0755
INSTALL_DATA:=install -m0644
INSTALL_CONF:=install -m0600
MAKE
# Package registration is unnecessary for this host-only recipe check.
: > "$WORK/sdk/include/package.mk"
cat > "$WORK/smoke.mk" <<'MAKE'
.PHONY: smoke
smoke:
	$(call Build/Prepare)
	$(call Build/Compile)
	$(call Package/zmeshd-ir/install,$(DESTDIR))
	$(call Package/zmeshd/install,$(DESTDIR))
	$(call Package/zmesh-ctl/install,$(DESTDIR))
	$(call Package/zmesh-agent/install,$(DESTDIR))
MAKE

make -C "$WORK/xxmesh/zmesh" -f Makefile -f "$WORK/smoke.mk" smoke \
    TOPDIR="$WORK/sdk" PKG_BUILD_DIR="$WORK/build-controller" DESTDIR="$WORK/rootfs" \
    CONFIG_ZMESH_BUILD_FULL=y CONFIG_ZMESH_ENABLE_DLOPEN=y
make -C "$WORK/xxmesh-agent/zmesh-agent" -f Makefile -f "$WORK/smoke.mk" smoke \
    TOPDIR="$WORK/sdk" PKG_BUILD_DIR="$WORK/build-agent" DESTDIR="$WORK/rootfs" \
    CONFIG_ZMESH_AGENT_MOD_ZWRT=y

for path in usr/sbin/zmeshd usr/sbin/zmesh-agent usr/bin/zmesh-ctl \
    usr/sbin/zmesh-upgrade usr/lib/libzmeshd_ir.so \
    etc/init.d/zmeshd etc/init.d/zmesh-agent usr/libexec/zmesh/sync-local-wifi; do
    test -x "$WORK/rootfs/$path"
done
test -s "$WORK/rootfs/etc/config/zmesh"
grep -Eq "^[[:space:]]*option enabled '0'" "$WORK/rootfs/etc/config/zmesh"
test -s "$WORK/xxmesh/luci-app-zmesh/Makefile"
echo 'xxmesh controller/agent host build and installation paths passed; Mesh defaults disabled.'
