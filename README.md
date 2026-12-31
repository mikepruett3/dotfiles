# Installation and Usage

## Install for Linux/MacOS

- Use the one-liner below, to install and run `chezmoi`

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply mikepruett3
```

- The reccomended way

```bash
grep -q "^GITHUB_USERNAME=" ~/.bashrc || echo 'export GITHUB_USERNAME=mikepruett3' >> ~/.bashrc
source ~/.bashrc
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply $GITHUB_USERNAME
```

## Install for Windows

> **NOTE FOR WINDOWS 11**:
>
> Enable `sudo` from the `For developers` page... (procedure on [Microsoft Docs](https://learn.microsoft.com/en-us/windows/sudo/#prerequisites))

- Copy and run the following bootstrap script first!

```powershell
PowerShell -NoProfile -ExecutionPolicy Bypass -Command "iex ((New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/mikepruett3/dotfiles/refs/heads/main/dot_bootstrap/windows/ps1/Windows-Bootstrap.ps1'))"
```

- Then install and run `chezmoi`

```powershell
chezmoi init --apply https://github.com/mikepruett3/dotfiles.git
```

## Configuration guide

See [docs/configuration.md](docs/configuration.md) for encrypted files (age), kubectl and talosctl multi-cluster setup, and the split git configuration.

