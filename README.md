# BeamMP AutoBuild

Builds the official [BeamMP Launcher](https://github.com/BeamMP/BeamMP-Launcher) on Linux, keeps it up to date and starts it.

This is an unofficial script, not affiliated with BeamMP.

## What it does

- Builds the launcher from source
- Checks for a newer version on every start and rebuilds if needed
- Adds a **BeamMP** shortcut to the application menu and the desktop

## Requirements

- Linux x86_64 (NixOS and musl-based distros are not supported)
- BeamNG.drive installed through Steam, **native Linux version**, launched at least once
- Internet connection and a few GB of free disk space

Proton is not supported by this script.

## Dependencies

Ubuntu / Debian / Mint:

```bash
sudo apt install git cmake build-essential curl zip unzip tar pkg-config perl
```

Arch:

```bash
sudo pacman -S --needed git cmake base-devel curl zip unzip tar pkgconf perl
```

Fedora:

```bash
sudo dnf install git cmake gcc-c++ make curl zip unzip tar pkgconf-pkg-config perl
```

Void (glibc):

```bash
sudo xbps-install -S git cmake base-devel curl zip unzip tar pkg-config perl
```

## Usage

```bash
chmod +x beammp-autobuild.sh
./beammp-autobuild.sh
```

Do not use `sudo`. Keep the terminal window open while playing.

## Why is the first run slow?

The first run downloads vcpkg and the sources, then compiles all required libraries and the launcher from source.

Later runs are much faster:

- no new version: nothing is built, the launcher starts right after the check
- new version: compiled libraries are cached and only what changed is rebuilt

An update can still take longer if the libraries change too.

## Installation and shortcut

On the first run the script copies itself to `~/.local/bin/beammp-autobuild`, so you can delete the downloaded file. The shortcut opens a terminal and runs that copy. To update, run the newer version once.

Some desktops ask you to allow launching on the first click, and some do not show desktop icons at all.

Launcher: `~/.local/share/beammp-launcher`  
Build files: `~/.cache/beammp-build`

To use other locations, set `BEAMMP_DIR` and `BEAMMP_SRC`.
