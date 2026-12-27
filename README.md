# softbox2
English | [中文](README_zh.md)

> A two-line Oh My Zsh theme with Git status and virtual environment indicators.

![Screenshot](path/to/screenshot.png)

## Features

- Two-line layout displaying the current directory and Git branch
- Dirty working tree markers (see [Dirty Working Tree Markers](#dirty-working-tree-markers))
- Virtual environment / Conda environment indicator
- Command exit code
- Number of background jobs

## Dependencies

- curl (used to download the theme file)
- [Oh My Zsh](https://ohmyz.sh/)

## Installation

### 1. Download the theme file to the zsh themes directory

```zsh
mkdir -p ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes
curl -fLo ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/softbox2.zsh-theme \
  https://raw.githubusercontent.com/MK-anzun/zsh-theme-softbox/main/softbox2.zsh-theme
```

### 2. Set the theme

Edit `~/.zshrc` and set `ZSH_THEME` to:

```zsh
ZSH_THEME="softbox2"
```

Then reload the configuration:

```zsh
source ~/.zshrc
```

## Uninstallation

```zsh
rm ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/softbox2.zsh-theme
```

Then change `ZSH_THEME` in `~/.zshrc` back to your previous theme and reload.

## Dirty Working Tree Markers

| Marker | Meaning |
|--------|---------|
| `?n` | Untracked |
| `+n` | Staged |
| `!n` | Unstaged |
| `=n` | Conflicts |
| `⇡n / ⇣n` | Ahead / behind remote |
| `⇕⇡n⇣n` | Shown when diverged |
| `⍟n` | Stash count |

In-progress Git operations (REBASE / MERGE / CHERRY-PICK / REVERT / BISECT) will display the corresponding status.

## License

MIT
