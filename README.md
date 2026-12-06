# bruma-macair7-2

Tweaks that make a **13" MacBook Air from 2015 (MacBookAir7,2)** run well on
an **Arch-based** system. It is a single script, `macbook-air-arch-setup`,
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
- Suspend and hibernate: closing the lid suspends and, after one hour on
  battery, hibernates. `wl` and `facetimehd` are unloaded before hibernating.
- A pacman warning if `wl` or `facetimehd` fail to build for a kernel.

## Requirements

- A MacBookAir7,2 (13" MacBook Air, early 2015).
- An Arch-based system with `pacman` and `systemd`, `sudo` (or `doas`), and
  a network connection.
- A boot loader where you can add kernel parameters (the script handles
  limine, GRUB, systemd-boot and rEFInd).
- For hibernation: a disk swap at least as large as RAM, with `resume=` on
  the kernel command line. If you do not have one, `--enable hibernate-setup`
  creates it (see below); without it the lid only suspends.

Everything else is installed by the script itself, from the official
repositories and, for `mbpfan`, `facetimehd-dkms` and `facetimehd-firmware`,
from the AUR (it installs `base-devel` and `git` for that, plus the headers of
every installed kernel for DKMS). Nothing is hosted in this repository except
the script.

Optional: the monthly scrub timer only applies to btrfs.

## Quick install

On the MacBook, as your normal user (not root: the script asks for the
password when it needs it):

```sh
curl -fsSLo macbook-air-arch-setup https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/macbook-air-arch-setup && bash macbook-air-arch-setup
```

It downloads `macbook-air-arch-setup` to the current folder and runs it: it
detects the hardware, shows a menu with the components and only applies what
is missing. Run it again later with `--status`, or with `--verify` after
rebooting: it measures for 10 s how deep the CPU sleeps (package PC2..PC10 and cores
C1..C7) and reports the deepest state reached. It installs `turbostat` for that.
`--verify` also tells you whether suspend and hibernation have been tested
("pending" if not) and `--verify --test-sleep` really tests them: after asking,
it suspends for ~20 s (and hibernates, if set up), checks the kernel log, WiFi
and trackpad, and remembers the result with its date.
When something needs root, the script asks for your password once and keeps it
for the whole run; without it those checks are reported as unconfirmed.

### Hibernation

Closing the lid suspends and, after one hour on battery (`HIBERNATE_DELAY` in
`/etc/macbook-air.conf`, e.g. `30min`), hibernates. If the
system already has a disk swap with `resume=`, nothing else is needed. If it
has none, the lid only suspends until you run:

```sh
bash macbook-air-arch-setup --enable hibernate-setup
```

This creates a swapfile as large as RAM (on btrfs in its own `/swap`
subvolume, left out of snapshots; otherwise `/swapfile`), adds it to
`/etc/fstab`, adds `resume=` and `resume_offset=` to the kernel command line
and the resume hook to the initramfs (mkinitcpio or dracut). It backs up
every file it changes, `--dry-run` shows the steps first and
`--disable hibernate-setup` undoes it. `LID_SLEEP` and `HIBERNATE_DELAY` in
`/etc/macbook-air.conf` change what the lid does and when it hibernates.

To read it before running it:

```sh
curl -fsSLo macbook-air-arch-setup https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/macbook-air-arch-setup
less macbook-air-arch-setup
bash macbook-air-arch-setup --dry-run   # shows what it would do
bash macbook-air-arch-setup
```

## License

GPL-3.0-only (see [`LICENSE`](LICENSE)). The FaceTime HD camera firmware
(`facetimehd-firmware`) is extracted from an Apple driver when the AUR package
is built on the machine: it is not in this repository and may not be
redistributed.
