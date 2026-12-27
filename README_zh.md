# softbox2
[English](README.md) | 中文

> 一个双行 Oh My Zsh 主题，带 Git 状态与虚拟环境指示。

![截图](path/to/screenshot.png)

## 特性

- 双行布局，显示当前目录与 Git 分支
- 脏工作区标记（详见[脏工作区标记](#脏工作区标记)）
- 虚拟环境 / Conda 环境指示
- 命令退出码
- 后台任务（jobs）数量

## 依赖

- curl（用于下载主题文件）
- [Oh My Zsh](https://ohmyz.sh/)

## 安装

### 1. 下载主题文件到 zsh 主题目录

```zsh
mkdir -p ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes
curl -fLo ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/softbox2.zsh-theme \
  https://raw.githubusercontent.com/MK-anzun/zsh-theme-softbox/main/softbox2.zsh-theme
```

### 2. 设置主题

编辑 `~/.zshrc`，将 `ZSH_THEME` 设为：

```zsh
ZSH_THEME="softbox2"
```

然后重载配置：

```zsh
source ~/.zshrc
```

## 卸载

```zsh
rm ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/softbox2.zsh-theme
```

然后将 `~/.zshrc` 中的 `ZSH_THEME` 改回之前的主题并重载。

## 脏工作区标记

| 标记 | 含义 |
|------|------|
| `?n` | 未跟踪 |
| `+n` | 已暂存 |
| `!n` | 未暂存 |
| `=n` | 冲突 |
| `⇡n / ⇣n` | 领先 / 落后远程 |
| `⇕⇡n⇣n` | 分叉时显示 |
| `⍟n` | stash 数量 |

进行中的 Git 操作（REBASE / MERGE / CHERRY-PICK / REVERT / BISECT）会显示对应状态。

## 许可证

MIT
