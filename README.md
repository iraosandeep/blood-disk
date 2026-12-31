# blood-disk

Shows where disk space goes on one terminal screen: drives, the largest folders and files in a folder, and the caches you can clear, on macOS, Linux and Windows. It only reads information, and sends nothing off your computer.

![blood-disk showing drives, largest folders and files, and cleanup candidates](docs/screenshot.png)

Written in [Blood](https://github.com/anomalyco/blood).

## Install

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/iraosandeep/blood-disk/main/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/iraosandeep/blood-disk/main/install.ps1 | iex
```

The installers check each download's SHA-256 and don't need administrator rights. Set `INSTALL_DIR` to choose another folder.

| System | Needs |
|---|---|
| macOS 15 or newer | Apple Silicon or Intel |
| Linux, x86-64 or arm64 | glibc 2.34 or newer (Ubuntu 22.04, Debian 12, Fedora 35), with `df` |
| Windows 10 or 11 | x86-64; experimental, because Blood's Windows support is |

The drives pane uses `df` on macOS and Linux and PowerShell on Windows.

## Commands

| Command | What it does |
|---|---|
| `blood-disk help` | Lists every command, option and key |
| `blood-disk version` | Prints the version |
| `blood-disk update` | Installs the latest version. Add `--check` to only look, or `--force` to reinstall |
| `blood-disk uninstall` | Removes the program |

Versions before 0.2.0 don't have these commands. To update one, run the install command again.

## Use

```sh
blood-disk              # scans your home folder
blood-disk ~/code       # scans another folder
blood-disk --once       # prints one reading as text and exits
```

| Key | Action |
|---|---|
| `Tab`, `Shift-Tab`, `1`–`4` | Switch pane |
| `↑` `↓`, `PageUp` `PageDown`, `Home` `End` | Move |
| `Enter`, `z` | Zoom the active pane |
| `/` | Filter the active pane |
| `Esc` | Clear the filter or zoom |
| `q`, `Ctrl-C` | Quit |

| Pane | What it shows |
|---|---|
| Drives | Mounted drives with the free space, total size and how full each is |
| Folders | Folders directly inside the scanned folder, largest first, and each one's share of the total |
| Files | The 100 largest files inside the scanned folder |
| Cleanup | Known caches, logs, trash and package manager stores under your home folder, largest first |

`blood-disk` never follows symlinks and never changes or deletes files.

## Differences between systems

- **macOS:** the drives pane shows `/` and `/System/Volumes/Data`, and hides the system's helper mounts.
- **Linux:** temporary filesystems such as `tmpfs` and snap mounts are hidden.
- **Windows:** the drives pane lists local fixed disks. Temp files are read from `%LOCALAPPDATA%\Temp`.

The folder scan runs on all CPU cores, and stops quickly when you quit. Caches refresh every 10 minutes; folder sizes every 2 minutes.

## Build from source

Install [Blood](https://github.com/anomalyco/blood#get-started) 0.0.28, then:

```sh
blood test
blood build disk.main -o blood-disk
```

Every push is built, tested and run on all the systems above. Pushing a tag such as `v0.1.0` publishes a release.
