<div align="center">

# bruma

**Make a 2015/2017 13-inch MacBook Air work properly on Arch-based Linux.**

One script for WiFi, camera, fan, keys, brightness, sleep and battery life.

![Model: MacBookAir7,2](https://img.shields.io/badge/model-MacBookAir7%2C2-555555)
![System: Arch-based](https://img.shields.io/badge/system-Arch--based-1793D1)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-2ea44f)](LICENSE)

[Install](#install) · [Commands](#commands) · [Sleep and hibernation](#sleep-and-hibernation) · [Customize](#customize) · [If something fails](#if-something-fails)

</div>

## What it does

| Part | What bruma does |
|---|---|
| **WiFi** | Installs the `wl` driver for the BCM4360, if WiFi does not work yet. |
| **Camera** | Installs the `facetimehd` driver for the FaceTime HD camera. |
| **Fan** | Lets `mbpfan` control it with a curve for this model, unless another app already does. |
| **Keys** | Sets up brightness, keyboard light, volume and playback keys in Hyprland, niri and Sway. KDE, GNOME and others already handle them. |
| **Brightness** | Adjusts the screen and the keyboard light with the light sensor. What you change by hand wins and is remembered. |
| **Battery life** | Lets the CPU sleep deeper when idle (package C6/C7), saves WiFi power on battery and changes the power profile with the charger. |
| **Lid and sleep** | Close the lid to suspend, open it to wake up. Wakes faster from a plain suspend. On battery it can also [hibernate](#sleep-and-hibernation) by itself. |
| **Low battery** | With UPower, shuts down cleanly at 5% instead of losing power at 0%. |
| **Kernel updates** | Makes pacman warn you if the WiFi or camera driver fails to build. |

On the test MacBook, with the screen off, two of the tweaks (`ltr-off` and
`trackpad-idle`) took the CPU package from 1.67 W to 1.03 W.

## Before you start

> [!WARNING]
> **Early version, only for the MacBookAir7,2 and only tested on it.** It changes
> system files, kernel parameters, power management and drivers. Make a backup or
> a snapshot first. Use it at your own risk: there is **no warranty**, and the
> authors are not liable for any damage, data loss or unbootable system
> (sections 15 and 16 of the [license](LICENSE)).

**You need:**

- **A MacBookAir7,2.** `cat /sys/class/dmi/id/product_name` prints your model.
  The 13-inch MacBook Air from 2017 has the same identifier. 
- **An Arch-based system** with `systemd` and `sudo` (or `doas`) that boots with
  limine, GRUB, systemd-boot or rEFInd.
- **An internet connection.** If WiFi does not work yet, share your phone's
  connection over USB for the first run.

**What you will notice with the defaults:**

- **The Thunderbolt port is turned off**, and with it the mini DisplayPort output.
  If you connect a monitor there, untick `thunderbolt-off` in the menu.
- **With the screen off, the trackpad sleeps too.** Press a key to turn the
  screen back on.
- **The screen and keyboard brightness change by themselves** with the light around
  you (needs `python3`). Untick `auto-brightness` if you do not want that.
- **If you suspend with the lid open**, wake it with a key or the power button.
- **On battery the CPU turbo is limited to 80 %** (only if you have
  `power-profiles-daemon`), and some WiFi packets arrive slightly later.

## Install

1. As your normal user, not root, run:

   ```sh
   curl -fsSLO https://raw.githubusercontent.com/vildair/bruma-macair7-2/main/bruma && bash bruma
   ```

   It asks for your password, sets up the hardware and then shows a menu with the
   rest of the tweaks. Press ENTER to apply the ones that are ticked.

2. Reboot.

3. Check that everything is active:

   ```sh
   bash bruma --verify
   ```

> [!TIP]
> To look before you change anything, end the first command with
> `bash bruma --dry-run --diff` instead of `bash bruma`. It shows every change and
> makes none.

To update, run the first command again: it remembers your choices and only applies
what is missing. Packages come from the official repositories and, for `mbpfan` and
the camera, from the AUR. This repository only holds the script.

## Commands

Run them from the folder where you downloaded `bruma`, for example
`bash bruma --status`. With no option it shows the menu.

| Option | What it does |
|---|---|
| `--status` | Shows your hardware and the state of every component. |
| `--dry-run --diff` | Shows every change without making any. |
| `--verify` | After a reboot, checks what is really active and measures how deep the CPU sleeps. |
| `--enable NAME` | Turns a component on. |
| `--disable NAME` | Turns a component off and undoes its changes. |
| `--revert` | Undoes everything. Keeps the installed packages and the WiFi configuration. |

Before the first change it takes a snapper or Timeshift snapshot, if you have one of
them set up. It also keeps a copy of the system files it changes in
`/var/backups/bruma`.

<details>
<summary><b>More options</b></summary>

<br>

| Option | What it does |
|---|---|
| `--auto` | No menu and no questions: applies your saved choices, or the defaults. |
| `--test-sleep` | Tests suspend and hibernation for real. See [Sleep and hibernation](#sleep-and-hibernation). |
| `--no-snapshot` | Skips the snapshot. |
| `--revert-wifi` | With `--revert`, also removes the WiFi configuration. You will have no WiFi after rebooting. |
| `--json` | With `--status`, prints JSON for scripts. |
| `--debug` | Adds a full trace of every command to the log. |
| `--version` | Prints the version. |
| `--help` | Shows every option. |

`NAME` can be several components separated by commas, such as `--enable lts,undervolt`.
With `MBA_ASK_SUDO=0` in front of the command, `--status` and `--verify` do not ask for
your password and mark as unconfirmed what only root can read.

</details>

<details>
<summary><b>What it changes on your system</b></summary>

<br>

- **System files:** configuration and services in `/etc`, and small scripts in
  `/usr/local/bin` and `/usr/lib/systemd/system-sleep`.
- **Kernel parameters:** it adds its own and keeps yours. It does not replace your
  boot loader. With `limine-entry-tool` they go in `/etc/limine-entry-tool.d/`. If
  `/etc/default/limine` sets `KERNEL_CMDLINE[default]` with a plain `=`, which cancels
  those files, it adds a marked block with `+=` at the end of that file and keeps a
  copy in `/etc/default/limine.bruma-bak`.
- **Your own files:** it only adds the MacBook keys to your Hyprland, niri or Sway
  configuration and, if you enable `hissing`, an equalizer to PipeWire.
- **Packages:** `--revert` does not uninstall them, because they may be yours. It
  prints the command to remove them.

</details>

## Sleep and hibernation

| With the lid closed | What happens | To wake it up |
|---|---|---|
| On the charger | It suspends. | Open the lid. |
| On battery | It suspends. | Open the lid. |
| On battery for more than an hour | It hibernates: saves the session to disk and powers off. | Press the power button. |

Hibernation needs a disk swap as large as your RAM. If your system does not have it
ready, the lid only suspends until you run this once and reboot:

```sh
bash bruma --enable hibernate-setup
```

To try it for real, save your work and run `bash bruma --test-sleep`. It asks first,
suspends and hibernates the MacBook, and tells you whether each one worked. Use
`--test-sleep=suspend` or `--test-sleep=hibernate` to test only one.

If you suspend with the lid open, its sensor does not wake the MacBook, so that it
does not wake up by itself. Use the keyboard or the power button. This stays so even
if you close the lid afterwards.

On KDE Plasma, check System Settings > Power Management too, because the desktop
decides what the lid does.

<details>
<summary><b>What <code>hibernate-setup</code> does</b></summary>

<br>

- **You already have a swap as large as your RAM** (partition or swapfile): it uses it
  as it is. It only adds `resume=` to the kernel parameters and the resume hook to the
  initramfs (`mkinitcpio` or `dracut`).
- **You have no disk swap:** it also creates a swapfile as large as your RAM and adds it
  to `/etc/fstab`. On btrfs it goes in its own `/swap` subvolume, left out of snapshots.
  On ext4 and xfs it is `/swapfile`.
- **Something is not safe:** it changes nothing and tells you why. For example, a swap
  smaller than your RAM, an encrypted swap with a random key, a swap in `/etc/fstab` that
  is not active, btrfs on several disks or an unknown boot loader.

`bash bruma --disable hibernate-setup` undoes it, and leaves alone a swap that was
already there.

</details>

## Customize

Tick or untick components in the menu, or use `--enable` and `--disable`. bruma
remembers your choices.

<details>
<summary><b>Components that are on by default</b></summary>

<br>

| Component | What it does |
|---|---|
| `pcie-aspm` | Forces PCIe power saving (ASPM) at boot. Without it the CPU never reaches package C6/C7. |
| `pcie-camera-l1` | Power saving on the camera link, restored after every suspend. |
| `ltr-off` | Stops the WiFi and the camera from keeping the CPU out of package C7. |
| `trackpad-idle` | Trackpad asleep while the screen is off. Experimental. |
| `thunderbolt-off` | Turns Thunderbolt 2 off. **You lose the port and the mini DisplayPort output.** |
| `usb-autosuspend` | Power saving on the internal SD card reader. |
| `i915` | Power saving on the GPU (FBC and IPS). |
| `pstate`, `pstate-hook` | `intel_pstate` in active mode, with turbo and frequency limits for each power profile. |
| `ac-switch` | Changes the power profile when you plug or unplug the charger. |
| `wifi-powersave` | WiFi power saving on battery, off on the charger. Needs `iw`. |
| `wake-fast` | Turns off the second CPU core and the SD card reader before a plain suspend so it wakes faster. With hibernation set up, closing the lid is not a plain suspend, so it does nothing then. |
| `lid-open-sleep` | Suspending with the lid open, only the keyboard or the power button wake it. |
| `auto-brightness` | Screen and keyboard brightness from the light sensor. Needs `python3`. |
| `zram`, `sysctl` | Compressed swap in RAM, if there is none, and the memory settings for it. |
| `fstab` | `lazytime` on the filesystems in `/etc/fstab`. |
| `dkms-check` | Pacman warning if the WiFi or camera driver fails to build. |
| `btrfs-scrub` | Monthly check of the btrfs filesystem. |
| `smart` | SSD health in `--status`. |
| `turbostat` | CPU sleep states in `--verify`. |

`pstate-hook` and `ac-switch` need `power-profiles-daemon`, and are not used if `tlp`,
`auto-cpufreq` or `tuned` already manage power.

</details>

<details>
<summary><b>Components that are off by default</b></summary>

<br>

| Component | What it does |
|---|---|
| `hibernate-setup` | Sets up [hibernation](#sleep-and-hibernation). |
| `lts` | Installs an LTS kernel as a fallback. |
| `sleep-log` | Notes every suspend and wake in `/var/log/bruma-suspension.log`. |
| `undervolt` | CPU and cache at -40 mV, GPU at -20 mV. Experimental. |
| `camera-off` | Turns the camera off. **It stops working.** Replaces `pcie-camera-l1`. |
| `wifi-stable` | Reloads the WiFi driver after suspend, if it does not reconnect. |
| `hissing` | PipeWire equalizer for the treble hiss. |
| `freezes` | Limits CPU sleep to C1. Only if you have real freezes. |
| `hardening` | Security settings: restricts BPF, kernel pointers and `dmesg`. |
| `mitigations` | Turns off the CPU security mitigations. Faster, but **less secure**. |

</details>

<details>
<summary><b>Settings in <code>/etc/bruma.conf</code></b></summary>

<br>

Optional. This creates the file, with every setting commented out at its default value.
Edit it and run `bash bruma` again:

```sh
bash bruma --print-config | sudo tee /etc/bruma.conf
```

| Setting | Default | What it does |
|---|---|---|
| `LID_SLEEP` | `hibernate` | Closing the lid: `hibernate` (suspend, then hibernate), `suspend` (never hibernate) or `keep` (leave your configuration alone). |
| `HIBERNATE_DELAY` | `1h` | Time on battery before hibernating, such as `30min` or `2h30min`. |
| `CHARGE_LIMIT` | empty | Battery charge limit, from 50 to 100. |
| `FN_MODE` | `1` | `1`: media keys first. `2`: F1 to F12 first. |
| `PROFILE_ON_AC`, `PROFILE_ON_BATTERY` | `balanced`, `power-saver` | Power profile with and without the charger. |
| `WAKE_ENABLE`, `WAKE_DISABLE` | `LID0`, `XHC1` | What can wake the MacBook: opening the lid can, USB cannot. `lid-open-sleep` swaps this while you suspend with the lid open. |
| `UNDERVOLT_CPU`, `UNDERVOLT_CACHE`, `UNDERVOLT_GPU` | `-40`, `-40`, `-20` | Offsets in mV, if you enable `undervolt`. |

</details>

## If something fails

1. Run `bash bruma --verify`. It tells you what is not active and why. If it only asks
   for a reboot, that is not an error.
2. Find the log in `~/.local/state/bruma/`. It has every command, its output and the exact
   line that failed. Your home folder, user name and host name are masked in it.
3. [Open an issue](https://github.com/vildair/bruma-macair7-2/issues/new) and attach the
   log. Run bruma again with `--debug` if you want to send a full trace.

To go back to how your system was, run `bash bruma --revert` or restore the snapshot.

## Tested on

| Where | What was tested |
|---|---|
| **Real MacBook Air** | CachyOS with limine: every version up to 11.14, with suspend and hibernation. Omarchy: only version 11.7. **11.15 and 11.16 have not been tested on it yet.** |
| **Virtual machine** | Boot parameters and hibernation on Arch, with limine, GRUB, systemd-boot and rEFInd. |
| **Simulation** | Boot parameters on other distributions. Nothing is booted. |

The real MacBook used for testing is the 2017 13-inch model. WiFi, camera, fan, sleep states and undervolt were only tested on the real MacBook. A
virtual machine or a simulation does not prove that a system works on it.

<details>
<summary><b>Full test table and its limits</b></summary>

<br>

✅ passed · – not tested

| Boot loader and initramfs | Real MacBook | Virtual machine | Simulation |
|---|:---:|:---:|:---:|
| CachyOS: limine with `limine-entry-tool`, mkinitcpio | ✅ up to 11.14 | – | ✅ |
| Omarchy: limine, LUKS and btrfs, mkinitcpio | ✅ only 11.7 | – | ✅ |
| Arch: limine with `limine-entry-tool`, mkinitcpio or dracut | – | – | ✅ |
| Arch: limine with a hand-written `limine.conf`, mkinitcpio | – | ✅ | ✅ |
| Arch: GRUB, double quotes, mkinitcpio | – | ✅ | ✅ |
| Arch: GRUB, single quotes, mkinitcpio | – | ✅ | – |
| Arch: GRUB without `GRUB_CMDLINE_LINUX_DEFAULT`, mkinitcpio | – | ✅ | ✅ |
| Arch: GRUB, dracut | – | ✅ | – |
| EndeavourOS, Garuda: GRUB, single quotes, dracut | – | – | ✅ |
| Arch: systemd-boot with `sdboot-manage`, mkinitcpio | – | – | ✅ |
| Arch: systemd-boot with hand-written entries, mkinitcpio | – | ✅ | ✅ |
| CachyOS, EndeavourOS, Garuda: systemd-boot with `kernel-install`, mkinitcpio or dracut | – | ✅ on Arch | ✅ |
| Arch: rEFInd, mkinitcpio | – | ✅ | ✅ |

**Virtual machine.** Arch cloud image in QEMU/KVM that presents itself as a MacBookAir7,2.
Each setup went through install, reboot, `--verify`, a second run, hibernation, `--revert`
and a last reboot. It was done with the code that went into 11.8; later versions have not
been booted in a virtual machine. There is no Apple hardware in it, so it says nothing about
WiFi, camera, fan, trackpad or CPU sleep states.

**Simulation.** Done with 11.11 on a fake root folder. It checks detection, dry run, that the
parameters reach the kernel command line, `--verify`, a second run and `--revert`. Only
`limine-entry-tool` runs for real; for GRUB and `sdboot-manage` the command line is computed
the way they build it. Some files come from each distribution's own packages. The rest are
reconstructed, such as the kernel command line of EndeavourOS and Garuda or the `os-release`
of Omarchy.

</details>

## License

GPL-3.0-only, see [LICENSE](LICENSE). The camera firmware (`facetimehd-firmware`) is extracted
from an Apple driver when its AUR package is built on your MacBook. It is not in this
repository and may not be redistributed.
