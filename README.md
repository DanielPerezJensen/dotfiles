# dotfiles

This repo sets up my machine. It installs Homebrew packages and links my zsh
and OpenCode settings from [`links.txt`](links.txt). Edit the CLI preferences,
providers and MCP settings here.

[`agent-skills`](https://github.com/DanielPerezJensen/agent-skills) owns the
portable skills and the OpenCode workflow. Edit Plan, Orchestrator, the workers,
instructions and `/orchestrate` there. The installer uses one release for both
layers. Change `SKILL_BUNDLE` in `install.sh` to adopt another release.

For skills alone, follow the [APM instructions](https://github.com/DanielPerezJensen/agent-skills#install-with-apm).
Keep private and machine-specific packages in `~/.apm/apm.yml`.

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

## Upgrading from the old dotfiles links

The old links to `agents/` and `opencode/agent/` can break when Git removes
those files. Save any local edits before you update this checkout. Run
`./install.sh --apply`, accept the APM install, then run `./install.sh --check`.
If you decline the install, the script skips the workflow links too.

The new [workflow links](workflow-links.txt) point into
`~/.apm/apm_modules/DanielPerezJensen/agent-skills/`. APM can replace these
files during an update. Removing the bundle breaks the links.

## What `--apply` does

1. `brew bundle` for the `Brewfile`, without `--cleanup` and without upgrades.
2. For each line in `links.txt`: move an existing file to
   `~/.dotfiles-backup/<timestamp>/`, then create the symlink.
3. Snapshot `~/.apm`, `~/.agents/skills`, `~/.config/opencode/skills` and
   `~/.config/opencode/commands`.
4. Convert a readable linked APM manifest to a local copy. If the previous
   dotfiles link points to the removed manifest, retire the dangling link.
5. Preview the pinned bundle installation and ask before installing it with
    `apm install -g --target opencode`. APM preserves other direct packages in the local manifest.
6. After installation, check that every workflow source exists. Back up existing
   files and link the OpenCode workflow from the installed release.

## Other commands

| Command | Effect |
|---|---|
| `./install.sh --check` | Reports links that are missing, wrong, dangling, or replaced by a normal file |
| `./install.sh --restore <timestamp>` | Undoes one `--apply`, including the APM step. Restore the newest first. |

## Notes

- Add MCP servers to `opencode/opencode.json`, not through APM: APM does not
  write through symlinks.
- Put private and machine-specific OpenCode settings, such as MCP servers and
  extra `instructions`, in `~/.config/opencode/opencode.jsonc`. OpenCode merges
  it with `opencode.json`, and it is not in this repo.
- Secrets stay out of the repo. Use `{env:NAME}` in `opencode.json`.
- Put machine-specific or private shell settings (extra `PATH` entries, tokens
  read from the keychain) in `~/.zshrc.local`. `zsh/zshrc` sources it, and it
  never goes in the repo.
- Run `pre-commit install` once. The hook scans commits with gitleaks.
