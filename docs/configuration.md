# Configuration Guide

How the secrets, Kubernetes, Talos and git configuration in this repo fit
together, and what to do when setting up a machine or adding something new.

- [Encrypted files (age)](#encrypted-files-age)
- [Editor for chezmoi edit](#editor-for-chezmoi-edit)
- [kubectl: multiple clusters](#kubectl-multiple-clusters)
- [talosctl: multiple clusters](#talosctl-multiple-clusters)
- [git: split configuration](#git-split-configuration)
- [Troubleshooting](#troubleshooting)

---

## Encrypted files (age)

Secrets in this repo are encrypted with [age](https://age-encryption.org)
using a post-quantum hybrid key. The repo is public, so only ciphertext is
ever committed.

| What | Where |
|---|---|
| Private key (identity) | `~/.config/chezmoi/key.txt` (never committed) |
| Key backup | Bitwarden secure note "chezmoi age key" |
| Public key (recipient) | `.chezmoi.toml.tmpl` |
| Encrypted source files | `encrypted_*.age` anywhere in the source tree |

`.chezmoi.toml.tmpl` sets `useBuiltin = true`, so chezmoi decrypts with the
age library built into chezmoi. The system `age` package is not needed, and
its version does not matter.

### Setting up a new machine

1. Install chezmoi and clone the repo (see the README), but do not apply yet:
   `chezmoi init <repo>`
2. Copy the full contents of the Bitwarden note into
   `~/.config/chezmoi/key.txt`. Copy the whole file, including the comment
   lines; the public key line is about 2,000 characters long.
3. Restrict the key file:
   - Linux/macOS: `chmod 600 ~/.config/chezmoi/key.txt`
   - Windows: `icacls $HOME\.config\chezmoi\key.txt /inheritance:r /grant:r "${env:USERNAME}:F"`
4. `chezmoi init` (regenerates the config), then `chezmoi apply`.

If step 2 is skipped, `chezmoi apply` fails with a decryption error.

### Editing an encrypted file

```sh
chezmoi edit ~/.kube/homelab.yaml          # decrypts, opens editor, re-encrypts on close
chezmoi apply ~/.kube/homelab.yaml
chezmoi git -- add -A && chezmoi git -- commit -m "..." && chezmoi git push
```

If a tool already changed the real file (for example `kubectl config
rename-context`), re-encrypt from the real file instead:

```sh
chezmoi add --encrypt ~/.kube/homelab.yaml
```

### Adding a new secret file

```sh
chezmoi add --encrypt <path>
```

Windows caveat: `chezmoi add` on Windows cannot see Unix permissions, so it
drops the `private_` prefix (mode 0600 on Linux). For files that should be
private, rename the source file afterwards, for example
`encrypted_rclone.conf.age` to `encrypted_private_rclone.conf.age`.

Check before committing:

```sh
chezmoi diff <path>                      # should print nothing
head -1 "$(chezmoi source-path <path>)"  # should be -----BEGIN AGE ENCRYPTED FILE-----
```

### Changing the age key

Use this to rotate the key or change its type. Nothing is written to disk in
plain text.

1. Back up the current key: copy `key.txt` to `key-old.txt`.
2. Generate the new key: `age-keygen -o ~/.config/chezmoi/key-new.txt`
   (add `-pq=false` only if a classic X25519 key is wanted; chezmoi's built-in
   age reads both).
3. Re-encrypt every source file from the old key to the new one, keeping the
   filenames (run from the source directory, in bash):

   ```sh
   PUB=$(age-keygen -y ~/.config/chezmoi/key-new.txt)
   git ls-files '*.age' | while IFS= read -r f; do
     age -d -i ~/.config/chezmoi/key-old.txt "$f" | age -a -r "$PUB" -o "$f.new" && mv "$f.new" "$f"
   done
   ```

4. Move `key-new.txt` to `key.txt`, put the new public key in
   `.chezmoi.toml.tmpl`, run `chezmoi init`, and check `chezmoi diff`.
5. Commit, push, update the Bitwarden note, then delete `key-old.txt`.
6. On every other machine: `chezmoi update`, replace `key.txt` from
   Bitwarden, `chezmoi init`, `chezmoi apply`.

Note: old ciphertext stays in git history. Changing the key protects future
commits only. If a key or secret may have been exposed, rotate the secrets
themselves, not just the key.

---

## Editor for chezmoi edit

`.chezmoi.toml.tmpl` picks the editor per machine: VS Code if `code` is on
the PATH, otherwise `nvim`, otherwise `nano`.

VS Code needs `--wait` (already set). Without it chezmoi re-encrypts the file
the moment VS Code opens, before any change is made. With it, chezmoi waits
until the editor **tab is closed**, not just saved.

Note: chezmoi uses `$VISUAL` before `$EDITOR` when no `[edit]` section is
set.

---

## kubectl: multiple clusters

Each cluster gets its own kubeconfig file in `~/.kube/`. The PowerShell
profile joins them into `KUBECONFIG`, and kubectl merges them when it reads.

| File | Managed by chezmoi | Purpose |
|---|---|---|
| `~/.kube/config` | **no** | Stub listed first; stores only `current-context` |
| `~/.kube/homelab.yaml` | yes, encrypted | Homelab cluster |
| `~/.kube/<other>.yaml` | **no** | Any other cluster (work, staging, ...) |

The stub `~/.kube/config`:

```yaml
apiVersion: v1
kind: Config
current-context: admin@homelab
preferences: {}
```

Why the stub: `kubectl config use-context` writes to the first file in
`KUBECONFIG`. Keeping an unmanaged stub first means switching never modifies
a chezmoi-managed file.

### Adding a cluster

1. Save its kubeconfig as `~/.kube/<name>.yaml`.
2. Give the context a unique name. If two files use the same context or
   cluster name, the first one wins and the other is silently hidden:
   `kubectl --kubeconfig ~/.kube/<name>.yaml config rename-context <old> <new>`
3. Delete any `current-context:` line in the new file (the stub holds it).
4. Open a new terminal, then `kubectl config get-contexts`.

### Switching

```sh
kubectl config get-contexts
kubectl config use-context <name>        # or: kubectx <name>
kubectl --context <name> get pods        # one command, no switch
```

On Linux the separator in `KUBECONFIG` is `:` instead of `;`.

Work kubeconfigs never go in this repo, not even encrypted: they are company
credentials, and this repo is public.

---

## talosctl: multiple clusters

`talosctl` reads exactly one file. A list in `TALOSCONFIG` is silently
ignored (it falls back to `~/.talos/config`). So instead of a list, the
per-cluster files are merged into one working file.

| File | Managed by chezmoi | Purpose |
|---|---|---|
| `~/.talos/homelab.yaml` | yes, encrypted | Homelab talosconfig |
| `~/.talos/<other>.yaml` | **no** | Any other Talos cluster |
| `~/.talos/config` | **no** | Merged working file, rebuilt automatically |

`Update-TalosConfig` (in `~/.config/PowerShell/Functions/`) merges every
`~/.talos/*.yaml` into `~/.talos/config`. The profile runs it at startup. It
only rebuilds when a source file is newer than `config`, and it keeps the
current context.

### Adding a cluster

1. Save its talosconfig as `~/.talos/<name>.yaml`, with a unique context name
   (duplicates get renamed, for example `homelab-1`).
2. `Update-TalosConfig` (or open a new terminal).
3. `talosctl config contexts`

### Switching

```sh
talosctl config contexts
talosctl config context <name>
```

On a brand-new machine the first build leaves the last merged file
(alphabetical) as current. Check with `talosctl config contexts`.

`Update-TalosConfig -Force` rebuilds even when nothing changed. The function
is PowerShell only; Linux shells need their own version.

---

## git: split configuration

`~/.gitconfig` holds only global settings and includes. Everything else lives
in separate files.

| File | Managed by chezmoi | Contains |
|---|---|---|
| `~/.gitconfig` | yes (template) | name, email, global settings, includes |
| `~/.config/git/credential.gitconfig` | yes (template) | Credential helper for this OS |
| `~/.config/git/personal.gitconfig` | yes | Personal servers: credentials, `sslVerify`, URL rewrites |
| `~/.config/git/work.gitconfig` | **no** | Work hosts and credentials |
| `~/.config/git/work-identity.gitconfig` | **no** | Work `user.email`, signing key |

Git silently skips an include whose file does not exist, so the same
`~/.gitconfig` works on every machine.

### Credential helper by platform

Chosen by `dot_config/git/credential.gitconfig.tmpl` when `chezmoi apply`
runs:

| Machine | Helper |
|---|---|
| Windows | Git Credential Manager (Windows Credential Manager), from `ucrt64` (falls back to `mingw64` on older Git for Windows) |
| WSL | The Windows Git Credential Manager (shares Windows credentials) |
| Linux desktop with GCM | GCM, `credentialStore = secretservice` (keyring) |
| Linux headless with GCM | GCM, `credentialStore = cache` |
| Linux without GCM | `cache --timeout=3600` |
| macOS | `osxkeychain` |

The desktop or headless choice depends on whether `DISPLAY` or
`WAYLAND_DISPLAY` is set when `chezmoi apply` runs. Applying over SSH on a
desktop machine picks `cache`; apply again from the desktop to switch.

To install GCM on Linux, use the `.deb` or tarball from its GitHub releases,
then run `git-credential-manager configure`. Re-run `chezmoi apply` afterwards
so the template detects it.

Remotes that use SSH (including anything rewritten by `insteadOf`) do not use
the credential helper at all.

### Adding a personal server

Servers under `*.nixdevil.com` or `*.torafuma.com` (HTTPS) are already
covered by wildcards. For a new domain, add a block to
`dot_config/git/personal.gitconfig`:

```ini
[credential "https://git.example.com"]
	username = "you@example.com"
	provider = generic
```

Wildcards match subdomains only, not the bare domain. Never use a wildcard
with `sslVerify = false`; keep those to exact hosts. For a self-signed server,
`http.<url>.sslCAInfo` pointing at its CA certificate is better than turning
verification off.

### Setting up work on a new machine

Create these by hand on the work machine (not in chezmoi):

`~/.config/git/work.gitconfig` (applies everywhere, including `git clone`):

```ini
[credential "https://git.company.example"]
	username = "you@company.example"
```

`~/.config/git/work-identity.gitconfig` (only inside repos under `~/Work/`):

```ini
[user]
	email = you@company.example
```

Keep work repos under `~/Work/`, or change the `includeIf "gitdir:~/Work/"`
path in `dot_gitconfig.tmpl`. To match on the remote instead of the folder,
use `includeIf "hasconfig:remote.*.url:https://git.company.example/**"`.

### Checking what git is using

```sh
git config --show-origin --get-all credential.helper
git config --get-urlmatch credential.username https://git.example.com
git config --show-origin user.email        # run inside a repo
git config --show-origin --list            # everything, with source file
```

---

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `chezmoi apply` decryption error | `~/.config/chezmoi/key.txt` missing or wrong. Restore it from Bitwarden. |
| `chezmoi edit` changes are lost | Editor returned immediately. VS Code needs `--wait`, and the tab must be closed. |
| `chezmoi: timeout obtaining persistent state lock` | Another chezmoi is running, often an open `chezmoi edit`. Close it. |
| `chezmoi forget` says "not managed" after changing `encryption` | chezmoi no longer recognizes the old file suffix. Remove the old source file with `git rm`. |
| `kubectl config get-contexts` is empty | `KUBECONFIG` not set in this shell. Open a new terminal or check the profile. |
| A kubectl context is missing | Duplicate context or cluster name in two files; the first file wins. Rename one. |
| `talosctl` ignores a cluster | Run `Update-TalosConfig -Force`, and check for duplicate context names. |
| git asks for credentials on Linux | Check `git config --show-origin --get-all credential.helper`. If GCM was installed after the last apply, run `chezmoi apply` again. |
