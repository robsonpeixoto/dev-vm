#!/bin/sh
# Installs rex from its own apt repo (https://pkgs.superlogical.com/rex/apt).
# Runs as root on every boot, so it must be idempotent: once the repo and rex
# are in place the whole block is skipped; upgrading rex is a manual apt-get
# upgrade.
set -eux

export DEBIAN_FRONTEND=noninteractive

keyring=/etc/apt/keyrings/rex-archive-keyring.gpg
sources=/etc/apt/sources.list.d/rex.sources
preferences=/etc/apt/preferences.d/rex

rex_installed() {
    dpkg-query -W -f='${db:Status-Status}' rex 2>/dev/null | grep -qx installed
}

if [ ! -s "$keyring" ] || [ ! -f "$sources" ] || [ ! -f "$preferences" ] || ! rex_installed; then
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL https://pkgs.superlogical.com/rex/keys/rex-archive-keyring.gpg |
        install -m 0644 /dev/stdin "$keyring"

    printf 'Types: deb\nURIs: https://pkgs.superlogical.com/rex/apt\nSuites: stable\nComponents: main\nSigned-By: %s\n' "$keyring" |
        install -m 0644 /dev/stdin "$sources"

    # Priority 1001 makes the rex repo win even over a newer rex from another
    # origin; --allow-downgrades lets apt act on that.
    printf 'Package: rex\nPin: origin pkgs.superlogical.com\nPin-Priority: 1001\n' |
        install -m 0644 /dev/stdin "$preferences"

    apt-get update
    apt-get install -y --allow-downgrades rex
fi
