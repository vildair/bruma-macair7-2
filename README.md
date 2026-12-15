# bruma-macair7-2

Tweaks that make a **13" MacBook Air from 2015 (MacBookAir7,2)** run well on
an **Arch-based** system. It is a single script, `bruma`,
that installs what is missing from the repositories and the AUR and applies
the tweaks.

> [!WARNING]
> **Early version.** This project is only meant for the MacBookAir7,2 and has
> only been tested on that machine. It changes system files, kernel
> parameters, power management and drivers. Use it at your own risk: it comes
> with **no warranty**, and the authors are not liable for any damage, data
> loss or unbootable system it may cause (see sections 15 and 16 of the
> [license](LICENSE)). Make a backup or a snapshot before applying it; you can
> preview every change with `--dry-run`.

## What it does

- BCM4360 WiFi (`wl`), FaceTime HD camera (`facetimehd`) and fan (`mbpfan`).
- Fn keys, lid and UPower.
- i915 (FBC + IPS), `intel_pstate` and a power profile that follows the charger.
- Power saving to reach Package C6/C7: ASPM, camera L1, Thunderbolt off,
  no LTR and trackpad asleep while the screen is off.
- Suspend and hibernate: closing the lid suspends and, after `HIBERNATE_DELAY`
  (one hour by default) on battery, hibernates. `wl` and `facetimehd` are
  unloaded before hibernating.
- A pacman warning if `wl` or `facetimehd` fail to build for a kernel.

## Requirements

- A MacBookAir7,2 (13" MacBook Air, early 2015).
- An Arch-based system with `pacman` and `systemd`, `sudo` (or `doas`), and
  a network connection.
- A boot loader where you can add kernel parameters (the script handles
  limine, GRUB, systemd-boot and rEFInd).
- For hibernation: a disk swap at least as large as RAM, with `resume=` on
  the kernel command line, and `mkinitcpio` or `dracut` as the initramfs
  generator. If you do not have that, `--enable hibernate-setup` sets it up
  (see [Hibernation](#hibernation)); without it the lid only suspends.

Everything else is installed by the script itself, from the official
repositories and, for `mbpfan`, `facetimehd-dkms` and `facetimehd-firmware`,
from the AUR (it installs `base-devel` and `git` for that, plus the headers of
every installed kernel for DKMS). Nothing is hosted in this repository except
the script.

## Install

On the MacBook, as your normal user (not root: the script asks for the
password when it needs it):

```sh
curl -fsSLO https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/bruma && bash bruma
```

It downloads `bruma` to the current folder and runs it: it detects the
hardware, shows a menu with the components and only applies what is missing.
Reboot afterwards. To update, run the same line again.

## Stable and test versions

- **`bruma`** is the stable version: the one used and tested on CachyOS with
  limine. It is the one installed by the command above and it is left as it is.
- **`bruma-test`** is the test version. It is the same script with extended
  support for GRUB, systemd-boot and rEFInd (single-quoted or missing values,
  a boot partition that only root can read, plain Arch with dracut) and fixes in
  `hibernate-setup`. Those changes have been tested in simulation and in virtual
  machines, **not on real hardware**, so do not take it as validated on your
  machine.

If `bruma` does not work on your system, you can try the test version:

```sh
curl -fsSLO https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/bruma-test && bash bruma-test
```

If it fails too, run `bash bruma-test --verify` and attach the log (see
[If something fails](#if-something-fails)): it already holds the detail
needed to fix it in the main version.

## Tested on

- **Real MacBook Air 7,2:** `bruma` (the stable version), with CachyOS and
  limine, and with Omarchy. The hardware parts (undervolt, C-states, camera,
  ASPM, WiFi, fan, suspend, hibernation) were only validated there.
- **Virtual machines (booted for real):** the boot-loader handling and
  `hibernate-setup` on Arch with GRUB, systemd-boot, rEFInd and limine, mostly
  with `bruma-test` (the details say what the stable version did there).
  No Apple hardware is involved.
- **Simulated only:** other distributions and boot loaders. A simulation or a VM
  is **not** a validation of that distribution or boot loader on a real machine.

[Test details](#test-details) has the full table, with what each kind of test
cannot show. "Not tested" means exactly that: nobody has seen it work.

## Usage

Run these from the folder where you downloaded it (`bash bruma ...`):

| Command | What it does |
|---|---|
| `--dry-run --diff` | Shows what would change, file by file, without touching anything. |
| `--status` | Detected hardware and the state of every component (`--json` for scripts). |
| `--enable A,B` / `--disable A,B` | Turns components on or off. Your choice is remembered; disabling undoes that component. |
| `--auto` | No menu and no questions: applies the saved selection or the defaults. |
| `--debug` | Adds a full trace of every command to the log (same as `BRUMA_DEBUG=1`). Combine it with any other option. |
| `--verify` | After rebooting: checks that what was configured is active (including that `resume=` and `resume_offset=` match the swap) and measures for 10 s how deep the CPU sleeps (package PC2..PC10, cores C1..C7), reporting the deepest state reached. It also says whether suspend and hibernation have been tested; "pending" means not yet. It tells "reboot pending" (the boot entry already has it) apart from a real failure (the boot entry does not have it, or another entry was booted). |
| `--verify --test-sleep` | Really suspends for ~20 s (and hibernates, if set up) after asking, then checks the kernel log, WiFi and trackpad and stores OK or FAIL with the date. |
| `--revert` | Removes everything the script installed (it keeps the WiFi configuration unless you add `--revert-wifi`, because without it you have no WiFi after rebooting). |

Whatever needs root, the script asks for your password once, at the start, and
keeps it for the whole run (no need to run `sudo -v` first). With
`MBA_ASK_SUDO=0` it never asks and what only root can read is shown as
unconfirmed. Before changing anything it takes a snapper or Timeshift snapshot if there is one,
and it backs up every file it modifies (`/var/backups/bruma`).

## If something fails

Every run writes a log to `~/.local/state/bruma/run-DATE.log` (the last 20
are kept). It holds the system details, every command with its output and
exit code and, when something fails, the exact command, the line and the call
stack. When a run ends with errors the script prints the path of the log. To
report a failure, attach that file (run again with `--debug` for a full
trace). It contains no host name or user name.

When `--verify` finds something that does not add up, it also writes to the
log what is needed to diagnose it: the boot configuration
(`/etc/default/limine`, the `limine-entry-tool` drop-ins, the generated
`limine.conf` entry, `/etc/kernel/cmdline` or `/etc/default/grub`, depending on
your boot loader), the kernel command line in use, the effective initramfs
hooks and what the script decided. User name, host name, MAC addresses and
e-mails are masked.

## Components

`bash bruma --status` shows them all. Default is on unless stated:

| Component | What it does |
|---|---|
| `zram`, `sysctl` | Compressed swap in RAM if there is none; vm settings for it. On CachyOS it also installs a udev rule so the swappiness is not overridden by `cachyos-settings` at boot. |
| `i915`, `fstab` | GPU power saving (FBC + IPS); `lazytime` on the root filesystem. |
| `pstate`, `pstate-hook` | `intel_pstate=active`; turbo and frequency limits per power profile. |
| `ac-switch` | Power profile changes by itself when you plug or unplug the charger. Not used (nor `pstate-hook`) if `tlp`, `auto-cpufreq` or `tuned` already manage power. |
| `pcie-aspm` | Forces ASPM at boot: needed for the deep sleep states. |
| `pcie-camera-l1` | Camera link power saving, restored after every suspend. Excludes `camera-off`. |
| `ltr-off` | Removes LTR from WiFi and camera so the package reaches PC7. |
| `trackpad-idle` | Trackpad asleep while the screen is off (experimental). |
| `thunderbolt-off` | Turns Thunderbolt 2 off. **You lose the Thunderbolt port and the mini DisplayPort output.** |
| `usb-autosuspend` | Power saving on the internal SD card reader. |
| `dkms-check` | Pacman warning if `wl` or `facetimehd` fail to build. |
| `btrfs-scrub`, `smart`, `turbostat` | Monthly btrfs scrub; SSD health in `--status`; C-state report in `--verify`. |
| `camera-off` (off) | Removes the camera from the bus. **The camera stops working.** |
| `lts` (off) | Installs a fallback LTS kernel. |
| `hibernate-setup` (off) | `resume=` and the initramfs hook for hibernation; creates the swapfile if there is no swap. |
| `undervolt` (off) | CPU/cache -40 mV, GPU -20 mV. Experimental. |
| `mitigations` (off) | `mitigations=off`: faster, **less secure**. |
| `hardening` (off) | Security sysctl: restricts BPF, kernel pointers and dmesg. |
| `wifi-stable` (off) | Reloads `wl` after suspend. |
| `freezes` (off) | `intel_idle.max_cstate=1`, only if you have real freezes. |
| `hissing` (off) | PipeWire equalizer for the treble hiss. |

## Hibernation

Closing the lid suspends and, after one hour on battery, hibernates. If the
system already has a disk swap with `resume=`, nothing else is needed.
Otherwise the lid only suspends until you run:

```sh
bash bruma --enable hibernate-setup
```

- **A swap is already active** (partition or swapfile, at least as large as
  RAM) but without `resume=`: the script uses it as it is. It only adds
  `resume=` (and `resume_offset=` for a swapfile) and the resume hook to the
  initramfs (`mkinitcpio` or `dracut`); it creates and deletes nothing, and
  `--disable` leaves the swap alone.
- **There is no disk swap:** it creates a swapfile as large as RAM (on btrfs
  in its own `/swap` subvolume, left out of snapshots; otherwise `/swapfile`),
  adds it to `/etc/fstab` and does the same as above. The hook goes after the
  unlock hooks (`encrypt`, `lvm2`...) and before `filesystems`.

It backs up every file it changes, `--dry-run` shows the steps first and
`--disable hibernate-setup` undoes it. If something is not safe it refuses
and changes nothing, saying why: an unknown boot loader or an initramfs
generator other than `mkinitcpio`/`dracut`, a root filesystem other than
btrfs, ext4 or xfs, btrfs spread over several devices, a swap smaller than RAM,
an encrypted swap with a random key, or a swap in `/etc/fstab` that is not
active.

## Configuration

Optional. Copy the template with `bash bruma --print-config | sudo tee
/etc/bruma.conf` (root-owned, mode 644) and edit it; every line is commented
out and shows the default. The ones you are most likely to change:

| Variable | Default | Meaning |
|---|---|---|
| `LID_SLEEP` | `hibernate` | What closing the lid does: `hibernate` (suspend, then hibernate), `suspend` (never hibernate) or `keep` (leave it as it is). |
| `HIBERNATE_DELAY` | `1h` | Time suspended on battery before hibernating (`30min`, `2h30min`...). |
| `CHARGE_LIMIT` | empty | Battery charge limit, 50 to 100. |
| `FN_MODE` | `1` | `1` media keys first, `2` function keys first. |
| `WAKE_ENABLE` / `WAKE_DISABLE` | `LID0` / `XHC1` | What can wake the machine: opening the lid yes, USB no. |
| `UNDERVOLT_CPU`, `UNDERVOLT_GPU` | `-40`, `-20` | Offsets in mV, if you enable `undervolt`. |

## What it does not do

- It is not for other MacBook models or other hardware.
- It does not uninstall the packages it installed when you revert (they may
  be yours); it prints the command to remove them.
- It does not touch your files or your desktop settings, except for adding the
  Mac key bindings to your Hyprland, niri or Sway configuration.
- It does not replace your boot loader: it only adds kernel parameters.
  With `limine-entry-tool` it adds them in drop-ins of
  `/etc/limine-entry-tool.d/`. If `/etc/default/limine` fixes
  `KERNEL_CMDLINE[default]` with a plain `=` (which cancels the drop-ins), it
  adds them in a marked block with `+=` at the end of that file, keeps a copy
  as `/etc/default/limine.bruma-bak` and removes the block when you disable
  the component.
- It does not guarantee anything: see the warning at the top.

## Test details

Three kinds of test, from weakest to strongest:

- **Simulated**: the script runs against a fake root (no root, nothing booted)
  and the result is checked: detection, dry run, that the kernel parameters reach
  the generated command line, `--verify`, a second run and `--revert`. Only
  `limine-entry-tool` is run for real; for GRUB and `sdboot-manage` the command
  line is computed with a model of how they build it.
- **Booted in a VM**: official Arch Linux cloud image in QEMU/KVM with UEFI,
  reporting itself as a MacBookAir7,2 with a Broadwell CPU. Each configuration was
  really booted: `--auto`, reboot, `--verify`, a second `--auto`,
  `--enable hibernate-setup`, reboot, hibernate and resume, `--revert`, reboot,
  and a comparison of the boot configuration with the original one.
- **Real MacBook Air 7,2**: the only way to test the hardware parts (undervolt,
  C-states, camera, ASPM, WiFi, fan, suspend).

**"Not tested" means exactly that**: it may work, but nobody has seen it work.
Only `bruma` (the stable version) has been run on a real MacBook, and only on the
first two rows. `bruma-test` has **not** been run on real hardware.

| Boot loader / initramfs | Real MacBook | Booted in a VM | Simulated |
|---|---|---|---|
| CachyOS: limine with `limine-entry-tool` / mkinitcpio | `bruma` works (11.7 up to `c2c7e54`); `bruma-test` not tested | not tested | both pass, with real CachyOS files and the real `limine-entry-tool` |
| Omarchy: limine + LUKS + btrfs / mkinitcpio | `bruma` works (an earlier 11.7, commits `3f153ea` / `9a5a71e`; the latest not checked); `bruma-test` not tested | not tested | both pass, with real Omarchy files |
| Arch: limine with `limine-entry-tool`, mkinitcpio or dracut | not tested | not tested | both pass |
| Arch: limine, hand-written `limine.conf` / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` sets the kernel parameters but `hibernate-setup` fails | both pass |
| Arch: GRUB, double quotes / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` sets the kernel parameters but `hibernate-setup` fails | both pass (also with LUKS, and with the real Arch file) |
| Arch: GRUB without `GRUB_CMDLINE_LINUX_DEFAULT` / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` does not apply the parameters | only `bruma-test` passes |
| Arch: GRUB, single quotes / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` does not apply the parameters | not simulated on its own; see the next row |
| EndeavourOS, Garuda: GRUB, single quotes / dracut | not tested | not tested | only `bruma-test` passes (reconstructed profiles) |
| Arch: GRUB / dracut | not tested | `bruma-test` passes every step; `bruma` fails to regenerate the boot and does not apply the parameters | not simulated |
| Arch: `sdboot-manage`, double quotes / mkinitcpio | not tested | not tested | both pass |
| Arch: `sdboot-manage`, single quotes / mkinitcpio | not tested | not tested | only `bruma-test` passes |
| Arch: systemd-boot, hand-written entries / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` does not apply the parameters | both pass |
| CachyOS, EndeavourOS, Garuda: systemd-boot with `kernel-install` (`/etc/kernel/cmdline`) / mkinitcpio or dracut | not tested | `bruma-test` passes every step (Arch image); `bruma` sets the kernel parameters but `hibernate-setup` fails | both pass, with real distro files; only `bruma-test` handles a file without final newline or an extra `cmdline_fb` |
| Arch: rEFInd / mkinitcpio | not tested | `bruma-test` passes every step; `bruma` does not apply the parameters | both pass |

What the VM cannot test: a virtual machine has no Apple hardware, so the script
runs with `--force` (no Intel HD 6000), the fan phase fails, and the camera,
trackpad, WiFi, ASPM effect, C-states and `intel_pstate` are not tested. For the
`bruma` results, loading `applesmc` was faked, because the stable version stops
without it. The image keeps its boot partition readable only by root; that is why
`bruma` fails on some rows. CachyOS with `limine-entry-tool` was not booted in a
VM.

What the simulation cannot test: nothing is booted, and the files of some rows are
reconstructed, not copied from an installation. The "real distro files" are taken
from each distribution's packages or public repository (`os-release`,
`/etc/default/grub` of Arch, `kernel-install-for-dracut`, `garuda-common-settings`,
Omarchy's `limine-entry-tool` drop-ins and `mkinitcpio.conf.d`, and the format that
the CachyOS installer writes). What an installer writes at install time is not in
any package, so the kernel command line of EndeavourOS and Garuda,
`/etc/kernel/cmdline` and the `os-release` of Omarchy are still reconstructed.

A VM or simulated pass is **not** a validation of that distribution or boot
loader on a real machine.

If you try `bruma-test` on your own installation and it fails, you can open an
Issue and attach the log of `bash bruma-test --verify`.

## License

GPL-3.0-only (see [`LICENSE`](LICENSE)). The FaceTime HD camera firmware
(`facetimehd-firmware`) is extracted from an Apple driver when the AUR package
is built on the machine: it is not in this repository and may not be
redistributed.
