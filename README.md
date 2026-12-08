# dotfiles

My personal OpenCode setup: agent instructions, agents, a zsh config, and the
Homebrew packages they need.

The repo is the source of truth for machine setup. `install.sh --apply` links the
paths in [`links.txt`](links.txt) into `$HOME`. If a tool replaces a link with a
regular file, `./install.sh --check` reports it. Compare the live file with its
source before relinking so you keep any local changes.

## Skills

[`DanielPerezJensen/agent-skills`](https://github.com/DanielPerezJensen/agent-skills)
owns the portable skill list and its upstream version pins. `install.sh` installs
one tagged version of that bundle for OpenCode. Update `SKILL_BUNDLE` in the
script to adopt a new release. Keep private or machine-specific packages in
`~/.apm/apm.yml`; dotfiles no longer links this file.

For a skills-only installation, use `apm install -g --target opencode` with the
`SKILL_BUNDLE` value from `install.sh`. This leaves your shell and OpenCode
settings in place. Use `./install.sh --apply` only to install the full dotfiles setup.

## Install

```sh
git clone <this repo> ~/projects/dotfiles
cd ~/projects/dotfiles
./install.sh            # preview: shows what would change, changes nothing
./install.sh --apply    # back up, link, install packages
```

Works on macOS, Linux and WSL, with [Homebrew](https://brew.sh) on `PATH`. The
zsh config expects [Oh My Zsh](https://ohmyz.sh) in `~/.oh-my-zsh`, and works
without it.

On Linux and WSL:

- Add `eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"` to
  `~/.zprofile`, as the Homebrew installer says, and make zsh your shell with
  `chsh -s "$(command -v zsh)"`.
- On WSL, clone the repo inside the Linux file system (for example `~/projects`),
  not under `/mnt/c`: symlinks into the Windows drive are unreliable.
- Casks (macOS apps such as draw.io) are skipped.

## What `--apply` does

1. `brew bundle` for the `Brewfile`, without `--cleanup` and without upgrades.
2. For each line in `links.txt`: move an existing file to
   `~/.dotfiles-backup/<timestamp>/`, then create the symlink.
3. Snapshot `~/.apm`, `~/.config/opencode/skills` and
   `~/.config/opencode/commands`.
4. Convert a readable linked APM manifest to a local copy. If the previous
   dotfiles link points to the removed manifest, retire the dangling link.
5. Preview the pinned bundle installation and ask before installing it with
   `apm install -g --target opencode`. APM preserves other direct packages in the local manifest.

## Other commands

| Command | Effect |
|---|---|
| `./install.sh --check` | Reports links that are missing, wrong, dangling, or replaced by a normal file |
| `./install.sh --restore <timestamp>` | Undoes one `--apply`, including the APM step. Restore the newest first. |

## Notes

- Add MCP servers to `opencode/opencode.json`, not through APM: APM does not
  write through symlinks.
- Secrets stay out of the repo. Use `{env:NAME}` in `opencode.json`.
- Put machine-specific or private shell settings (extra `PATH` entries, tokens
  read from the keychain) in `~/.zshrc.local`. `zsh/zshrc` sources it, and it
  never goes in the repo.
- Run `pre-commit install` once. The hook scans commits with gitleaks.
