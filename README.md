# dotfiles

My personal OpenCode and APM setup: agent instructions, skills, agents, the
skill packages I install with [APM](https://microsoft.github.io/apm/), my zsh
config, and the Homebrew packages they need.

The repo is the source of truth. `install.sh` links each path in `links.txt`,
and each folder in `agents/skills/`, into `$HOME`. An edit in either place is a
git diff here.

## Add a skill

1. Create `agents/skills/<name>/SKILL.md`.
2. Run `./install.sh --skills --apply`. It links each folder in `agents/skills/` to `~/.agents/skills/<name>` without touching other dotfiles or running Homebrew/APM.

Skills from other people go in [`apm/apm.yml`](apm/apm.yml), not here.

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
2. For each line in `links.txt` and each skill folder: move an existing file to
   `~/.dotfiles-backup/<timestamp>/`, then create the symlink.
3. Snapshot `~/.apm`, `~/.config/opencode/skills` and
   `~/.config/opencode/commands`.
4. Show `apm install -g --dry-run` and ask before `apm install -g`.

## Other commands

| Command | Effect |
|---|---|
| `./install.sh --skills [--apply \| --check]` | Preview, apply, or check only the `~/.agents/skills/*` symlinks (skips `links.txt`, Homebrew, and APM) |
| `./install.sh --check` | Reports links that are missing, wrong, dangling, or replaced by a normal file, and lists skills in `~/.agents/skills` that the repo does not manage |
| `./install.sh --restore <timestamp>` | Undoes one `--apply`, including the APM step. Restore the newest first. |

## Notes

- `apm install -g` removes skills that are no longer in `apm/apm.yml`.
- Add MCP servers to `opencode/opencode.json`, not through APM: APM does not
  write through symlinks.
- Secrets stay out of the repo. Use `{env:NAME}` in `opencode.json`.
- Put machine-specific or private shell settings (extra `PATH` entries, tokens
  read from the keychain) in `~/.zshrc.local`. `zsh/zshrc` sources it, and it
  never goes in the repo.
- Run `pre-commit install` once. The hook scans commits with gitleaks.
