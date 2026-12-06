#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Bruma contributors
# Generates the default macbook-air-arch-setup files for the bruma-macbook
# package, with pcie-camera-l1, ac-switch, thunderbolt-off, ltr-off,
# trackpad-idle and shell-pause enabled by default.
# Usage: tools/macbook-files.sh <macbook-air-arch-setup> packages/bruma-macbook/files
# Run it again whenever the MacBook script is updated; the files are kept
# in Git. Prints the boot parameters (KPARAMS) that bruma-setup has to add
# to Limine.
set -euo pipefail
SRC=$1 OUT=$2
MBA_SOURCE_ONLY=1 MBA_CONFIG=/nonexistent source "$SRC"
detail() { :; }
zram_active() { return 0; }          # assumes zram is already set up by the system
i915_known() { return 0; }           # enable_fbc and enable_ips exist in i915
w() { # mode path content
  install -Dm"$1" /dev/null "$OUT$2"
  printf '%s\n' "$3" >"$OUT$2"
  echo "$1 $2"
}
w 644 /etc/modprobe.d/broadcom-wl-blacklist.conf "$WIFI_BLACKLIST"
w 644 /etc/modules-load.d/broadcom-wl.conf 'wl'
w 644 "$HID_APPLE_CONF" "options hid_apple fnmode=${FN_MODE}"
w 755 /usr/local/bin/macbook-no-lid-wake.sh "$(lid_wake_script)"
w 644 /etc/systemd/system/macbook-no-lid-wake.service "$LID_WAKE_SERVICE"
# No zz-lid-suspend.conf or zz-no-hibernate.conf: the lid and hibernation
# are handled by this package (logind.conf.d/zz-bruma-lid.conf and
# sleep.conf.d/zz-bruma-sleep.conf) and the script leaves them alone (LID_SLEEP=keep).
w 644 "$UPOWER_DROPIN_PATH" "$UPOWER_DROPIN"
w 644 /etc/sysctl.d/99-tuning.conf "$(sysctl_content)"
w 644 /etc/modprobe.d/i915-power.conf "$(i915_content)"
w 755 "$HOOK_SCRIPT_PATH" "$(pstate_hook_content)"
w 644 /etc/systemd/system/intel_pstate-profile-hook.service "$HOOK_SERVICE_CONTENT"
w 755 "$DKMS_SCRIPT_PATH" "$DKMS_SCRIPT_CONTENT"
w 644 /etc/pacman.d/hooks/90-macbook-dkms-check.hook "$DKMS_HOOK_CONTENT"
w 644 /etc/udev/rules.d/90-macbook-usb-autosuspend.rules "$(usb_as_content)"
w 755 /usr/local/bin/mbpfan-restore-smc.sh "$RESTORE_SCRIPT"
w 644 /etc/systemd/system/mbpfan.service.d/10-restore-smc.conf "$MBPFAN_DROPIN"
w 644 /etc/mbpfan.conf "[general]
# Curve for MacBookAir7,2 with a clean fan.
# After cleaning the heatsink and replacing the paste it can be relaxed to 55 / 62 / 80.
low_temp = ${FAN_LOW_TEMP}
high_temp = ${FAN_HIGH_TEMP}
max_temp = ${FAN_MAX_TEMP}
polling_interval = ${FAN_POLLING}"
w 644 /etc/modules-load.d/facetimehd.conf "$FACETIME_MODULE"
echo "KPARAMS: intel_pstate=active $PCIE_ASPM_PARAMS"
# Optional, enabled by default in Bruma: FaceTime HD camera L1, so the
# package reaches C6 with a usable camera (same files as
# --enable pcie-camera-l1). pcie-aspm, which it needs, is already a default.
w 755 "$PCIE_CAMERA_SCRIPT_PATH" "$PCIE_CAMERA_SCRIPT_CONTENT"
w 644 /etc/systemd/system/macbook-camera-l1.service "$PCIE_CAMERA_SERVICE_CONTENT"
w 644 /etc/systemd/system/macbook-camera-l1-resume.service "$PCIE_CAMERA_RESUME_SERVICE_CONTENT"
w 755 /usr/lib/systemd/system-sleep/60-macbook-camera-l1 "$PCIE_CAMERA_SLEEP_CONTENT"
# Optional, enabled by default: ac-switch (power profile depending on the charger;
# same files as --enable ac-switch). It is enabled as a dependency of
# power-profiles-daemon.service.
w 755 "$AC_SCRIPT_PATH" "$(ac_script_content)"
w 644 /etc/systemd/system/macbook-ac-switch.service "$AC_SERVICE_CONTENT"
w 644 /etc/udev/rules.d/90-macbook-ac-switch.rules "$AC_UDEV_CONTENT"
# Optional, enabled by default: thunderbolt-off (loses the Thunderbolt 2 port
# and mini DisplayPort; same files as --enable thunderbolt-off). After
# suspend it is removed by the pcie-camera-l1 coordinator.
w 644 /etc/modprobe.d/90-macbook-thunderbolt-off.conf "$THUNDERBOLT_CONF_CONTENT"
w 755 "$THUNDERBOLT_SCRIPT_PATH" "$THUNDERBOLT_SCRIPT_CONTENT"
w 644 /etc/systemd/system/macbook-thunderbolt-off.service "$THUNDERBOLT_SERVICE_CONTENT"
w 755 /usr/lib/systemd/system-sleep/61-macbook-thunderbolt-off "$THUNDERBOLT_SLEEP_CONTENT"
# Optional, enabled by default since Bruma 2.1 after testing them on the
# MacBook: ltr-off, trackpad-idle and shell-pause (Package C7/C10
# with the screen off). Same files as --enable ltr-off,trackpad-idle,shell-pause.
w 755 "$LTR_SCRIPT_PATH" "$LTR_SCRIPT_CONTENT"
w 644 /etc/udev/rules.d/91-macbook-ltr-off.rules "$LTR_UDEV_CONTENT"
w 755 /usr/lib/systemd/system-sleep/62-macbook-ltr-off "$LTR_SLEEP_CONTENT"
w 755 "$TRACKPAD_SCRIPT_PATH" "$TRACKPAD_SCRIPT_CONTENT"
w 644 /etc/systemd/system/macbook-trackpad-idle.service "$TRACKPAD_SERVICE_CONTENT"
w 755 "$SHELL_PAUSE_SCRIPT_PATH" "$SHELL_PAUSE_SCRIPT_CONTENT"
w 644 /etc/systemd/system/macbook-shell-pause.service "$SHELL_PAUSE_SERVICE_CONTENT"
# Script state for optional components, so --status and --verify treat them as requested.
w 644 /etc/macbook-air-options.conf "# Components enabled by macbook-air-arch-setup
opt_pcie_camera_l1_state=enabled
opt_ac_switch_state=enabled
opt_thunderbolt_off_state=enabled
opt_lts_state=enabled
opt_ltr_off_state=enabled
opt_trackpad_idle_state=enabled
opt_shell_pause_state=enabled"
