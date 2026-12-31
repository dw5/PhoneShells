# Phone Shells

Phosh, Plasma Mobile and the shell of [Wild OS Mobile](https://github.com/wildorigins/wildos-mobile) as ordinary Android apps, without root. A fork of [AndroLomiri](https://github.com/RaySollium99/AndroLomiri), itself a fork of [Local Desktop](https://github.com/localdesktop/localdesktop), which do all the hard work. GPL-3.0, like both of them. Not affiliated with GNOME, KDE, Purism, postmarketOS or Wild OS.

Each app downloads Debian 13 on first start and installs its shell from Debian's packages. It isn't postmarketOS, and calls, SMS and other phone hardware don't work. You need an arm64 phone, several GB of free space and patience for the first start. Snapdragon phones get GPU acceleration; others draw in software.

## What this fork adds

- Three flavors: `flavors/phosh.toml`, `flavors/plasma.toml` and `flavors/wild.toml`. They install side by side.
- `scripts/build-wild-debs.sh`, which builds Wild OS's packages from a fixed commit, with the fixes in `patches/wildos`. They are in no Debian archive, so the app carries them.
- A fix for rotation: the desktop now gets the whole resize message.
- The app starts the desktop by itself when the installation is finished, and doesn't ask about Alt+Tab.
- `guest-tools/phone-shell-session`, which starts any of them in the app's compositor.
- `rootfs_sha256` in a flavor: the Debian download has to match it. Upstream publishes no checksum, so there the download isn't verified.
- `shell-lab/`, which runs the same session script on a PC: `shell-lab/run.sh phosh`. `LAB_ROOT=<dir>` runs it in a separate Debian tree, as bare as the app's. It uses headless Sway as the parent and Termux's proot, and saves screenshots in `/tmp/lab`.

## Build

`scripts/build-flavor.sh phosh --release` writes `dist/Phosh-<version>.apk`; `plasma` writes `dist/PlasmaMobile-<version>.apk`, and `wild` writes `dist/WildShell-<version>.apk`. For `wild`, run `scripts/build-wild-debs.sh` first, on arm64 Debian 13. See `.github/workflows/apks.yml` for the tools it needs.

## CI

`.github/workflows/apks.yml` tests and builds the APKs on every push to `main`, and keeps them for 14 days as artifacts of the run. Pushing a tag that matches the version in `Cargo.toml`, such as `v1.0.0`, also publishes them as a release.

Each build is signed with a new key, so Android won't install one build over another: uninstall the old one first, which also deletes its Debian system.

## Wild Shell

This is Wild OS's look and apps, not the whole system: no disk encryption, signed updates, hardening or calls. It opens unlocked, because Android already locks the phone. If you lock it yourself, the PIN is `123456`, and it protects nothing.

Browser and Terminal come from Wild OS's Store ("Get apps"), which has more. On Wild OS those apps run in a sandbox and ask before using the camera and such. Android doesn't allow that sandbox, so here **Store apps can read everything inside Wild Shell**, whatever permissions the Store lists. They can't reach outside this Android app any more than Wild Shell itself can. Apps don't receive anything in the background while closed.

## Known problems

- Plasma Mobile's first start is slow: about 30 seconds on a PC under proot.
- KWin 6.3 crashes if it starts the on-screen keyboard itself, so the session script turns the keyboard on after Plasma is up.
- The setup and settings screens still say AndroLomiri.
- The Debian image is downloaded from AndroLomiri's server.
