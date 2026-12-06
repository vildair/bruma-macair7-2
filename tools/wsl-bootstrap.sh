#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Bruma contributors
# Prepara la distro WSL de Arch para construir los paquetes de Bruma.
# Uso (como root dentro de WSL): wsl-bootstrap.sh
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecuta este script como root." >&2; exit 1; }

# Claves de pacman (solo la primera vez)
if [[ ! -s /etc/pacman.d/gnupg/trustdb.gpg ]]; then
    pacman-key --init
    pacman-key --populate archlinux
fi

pacman -Syu --noconfirm --needed base-devel git
