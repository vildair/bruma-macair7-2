# bruma-macair7-2

Tweaks that make a **13" MacBook Air from 2015 (MacBookAir7,2)** run well on
an **Arch-based** system, packaged for pacman. Built on the
`macbook-air-arch-setup` script, which is included.

> Status: work in progress. The package is an untested draft. Only tested on
> a MacBookAir7,2.

## What it does

- BCM4360 WiFi (`wl`), FaceTime HD camera (`facetimehd`) and fan (`mbpfan`).
- Fn keys, lid and UPower.
- i915 (FBC + IPS), `intel_pstate` and a power profile that follows the charger.
- Power saving to reach Package C6/C7: ASPM, camera L1, Thunderbolt off,
  no LTR, trackpad asleep and Noctalia paused while the screen is off.
- Suspend and hibernate: closing the lid suspends and, after one hour on
  battery, hibernates. `wl` and `facetimehd` are unloaded before hibernating.
- A pacman warning if `wl` or `facetimehd` fail to build for a kernel.

## Requirements

- A MacBookAir7,2 (13" MacBook Air, early 2015).
- An Arch-based system with `pacman` and `systemd` (logind, sleep, presets).
- Headers for every installed kernel: `broadcom-wl-dkms` and
  `facetimehd-dkms` are built with DKMS.
- The repo packages listed in `depends` of the PKGBUILD, plus `base-devel`
  and `git` to build the AUR packages in `packages/aur.tsv` (`mbpfan`,
  `facetimehd-dkms`, `facetimehd-firmware`).
- A boot loader where you can add kernel parameters (the script handles
  limine, GRUB, systemd-boot and rEFInd).
- zram already set up: the sysctl profile (`vm.swappiness=180`) assumes it.
- A swapfile at least as large as RAM, with `resume=` and `resume_offset=`,
  because closing the lid suspends and then hibernates.

Optional: shell-pause only acts on Noctalia, and the monthly scrub timer only
applies to btrfs.

## Layout

| Path | Contents |
|---|---|
| `packages/bruma-macbook/` | PKGBUILD and `files/`, the files it installs |
| `packages/aur.tsv` | AUR packages it needs (mbpfan, facetimehd), pinned to a commit |
| `tools/macbook-files.sh` | Generates `files/` from `macbook-air-arch-setup` |

## Quick install

On the MacBook, as your normal user (not root: the script asks for the
password when it needs it):

```sh
curl -fsSLo macbook-air-arch-setup https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/packages/bruma-macbook/files/usr/local/bin/macbook-air-arch-setup && bash macbook-air-arch-setup
```

It downloads `macbook-air-arch-setup` to the current folder and runs it: it
detects the hardware, shows a menu with the components and only applies what
is missing. Run it again later with `--status` or `--verify`.
Closing the lid suspends and, after one hour on battery, hibernates; without
a disk swap it only suspends (`LID_SLEEP` in `/etc/macbook-air.conf` changes it).

To read it before running it:

```sh
curl -fsSLo macbook-air-arch-setup https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/packages/bruma-macbook/files/usr/local/bin/macbook-air-arch-setup
less macbook-air-arch-setup
bash macbook-air-arch-setup --dry-run   # shows what it would do
bash macbook-air-arch-setup
```

## Package install (to do)

The package does not do everything. An install step is still missing that will:

1. build the packages in `packages/aur.tsv` and `bruma-macbook`;
2. add `intel_pstate=active pcie_aspm=force pcie_aspm.policy=powersave` to
   the kernel command line;
3. create an `@swap` subvolume with a swapfile as large as RAM and add
   `resume=` and `resume_offset=` to the kernel command line (asking first);
4. enable the services with `systemctl preset` (see
   `files/usr/lib/systemd/system-preset/`), plus `btrfs-scrub@-.timer`;
5. make sure no other rule (for example a zram udev rule) overrides
   `vm.swappiness=180`.

Before that, we need to check on the MacBook what a fresh install leaves
behind (boot loader, subvolumes and snapper).

## Building

On an Arch-based system:

```sh
cd packages/bruma-macbook && makepkg
```

## License

GPL-3.0-only (see [`LICENSE`](LICENSE)). The FaceTime HD camera firmware
(`facetimehd-firmware`) is extracted from an Apple driver when the package is
built on the machine: it is not in this repository and may not be
redistributed.
