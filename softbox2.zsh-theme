# softbox2.zsh-theme
# 兼容 Oh My Zsh 的双行提示符主题
# 右侧 IP / RAM 整体左对齐，最长项右侧贴近终端右边缘

# 如主题被重新 source，避免重复 hook
precmd_functions=(${precmd_functions:#_softbox_precmd})

# 尽量放在 precmd 队列最前，保证 $? 是上一条用户命令的真实退出码
precmd_functions=(_softbox_precmd $precmd_functions)

# 低调配色
C_RESET="%f"
C_CYAN="%F{109}"
C_BLUE="%F{110}"
C_GREEN="%F{108}"
C_GRAY="%F{244}"
C_DIM="%F{245}"
C_WHITE="%F{white}"
C_RED="%F{167}"
C_YELLOW="%F{179}"

_softbox_esc() {
    local s="$1"
    s="${s//\%/%%}"
    s="${s//\$/\$}"
    s="${s//\`/\\\`}"
    REPLY="$s"
}

_softbox_exit_color() {
    local code="$1"
    case "$code" in
        0)
            REPLY="$C_WHITE"
            ;;
        129|130|141|143)
            REPLY="$C_YELLOW"
            ;;
        *)
            REPLY="$C_RED"
            ;;
    esac
}

_softbox_get_nic_ip() {
    local nic ipv4

    # 从默认路由中取 dev 后面的接口名
    nic=$(ip route show default 2>/dev/null | awk '
        {
            for (i = 1; i <= NF; i++) {
                if ($i == "dev") {
                    print $(i + 1)
                    exit
                }
            }
        }
    ')

    if [[ -z "$nic" ]]; then
        nic=$(ip -o -4 route show default 2>/dev/null | awk '
            {
                for (i = 1; i <= NF; i++) {
                    if ($i == "dev") {
                        print $(i + 1)
                        exit
                    }
                }
            }
        ')
    fi

    if [[ -n "$nic" ]]; then
        ipv4=$(ip -4 addr show dev "$nic" 2>/dev/null | awk '
            /inet / {
                sub(/\/.*/, "", $2)
                print $2
                exit
            }
        ')
    fi

    if [[ -z "$nic" ]]; then
        nic="lo"
        ipv4="127.0.0.1"
    fi

    if [[ -z "$ipv4" ]]; then
        ipv4="0.0.0.0"
    fi

    SOFTBOX_NIC="$nic"
    SOFTBOX_IP="$ipv4"
}

_softbox_get_ram() {
    SOFTBOX_RAM=$(awk '
        /^MemTotal:/     { t = $2 }
        /^MemAvailable:/ { a = $2 }
        END {
            if (t <= 0) {
                print "0MB/0GB 0%"
                exit
            }
            if (a == "") a = 0

            u = t - a
            umb = u / 1024.0
            tgb = t / 1024.0 / 1024.0
            pct = u / t * 100.0

            if (tgb == int(tgb)) {
                tgb_s = sprintf("%dGB", int(tgb))
            } else {
                tgb_s = sprintf("%.1fGB", tgb)
            }

            printf "%.1fMB/%s %d%%", umb, tgb_s, int(pct + 0.5)
        }
    ' /proc/meminfo 2>/dev/null)

    if [[ -z "$SOFTBOX_RAM" ]]; then
        SOFTBOX_RAM="0MB/0GB 0%"
    fi
}

_softbox_git_info() {
    setopt localoptions no_bang_hist

    SOFTBOX_GIT_BRANCH=""
    SOFTBOX_GIT_STATUS=""

    command git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return

    local branch
    branch=$(command git symbolic-ref --quiet --short HEAD 2>/dev/null) \
        || branch=$(command git rev-parse --short HEAD 2>/dev/null)

    [[ -z "$branch" ]] && return
    SOFTBOX_GIT_BRANCH="$branch"

    local parts=()

    local porcelain
    porcelain=$(command git status --porcelain=v1 -uall 2>/dev/null)

    local untracked=0 staged=0 unstaged=0 conflict=0

    if [[ -n "$porcelain" ]]; then
        read -r untracked staged unstaged conflict <<< "$(
            printf '%s\n' "$porcelain" | awk '
                {
                    xy = substr($0, 1, 2)
                    x = substr(xy, 1, 1)
                    y = substr(xy, 2, 1)

                    if (xy == "??") {
                        untracked++
                        next
                    }

                    if (xy == "DD" || xy == "AU" || xy == "UD" ||
                        xy == "UA" || xy == "DU" || xy == "AA" ||
                        xy == "UU") {
                        conflict++
                        next
                    }

                    if (x != " " && x != "?") staged++
                    if (y != " " && y != "?") unstaged++
                }
                END {
                    printf "%d %d %d %d\n", untracked, staged, unstaged, conflict
                }
            '
        )"
    fi

    (( untracked > 0 )) && parts+=("?${untracked}")
    (( staged > 0 ))    && parts+=("+${staged}")
    (( unstaged > 0 ))  && parts+=("!${unstaged}")
    (( conflict > 0 ))  && parts+=("=${conflict}")

    # 远程同步状态
    local upstream
    upstream=$(command git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null)

    if [[ -n "$upstream" ]]; then
        local ahead behind
        read -r ahead behind <<< "$(
            command git rev-list --left-right --count HEAD...'@{upstream}' 2>/dev/null
        )"

        if [[ -n "$ahead" && -n "$behind" ]]; then
            if (( ahead > 0 && behind > 0 )); then
                parts+=("⇕⇡${ahead}⇣${behind}")
            else
                (( ahead > 0 ))  && parts+=("⇡${ahead}")
                (( behind > 0 )) && parts+=("⇣${behind}")
            fi
        fi
    fi

    # stash 数量
    local stash_count
    stash_count=$(command git stash list 2>/dev/null | wc -l | tr -d ' ')
    stash_count=${stash_count:-0}
    (( stash_count > 0 )) && parts+=("⍟${stash_count}")

    # rebase / merge / cherry-pick / revert / bisect 等特殊状态
    local gitdir
    gitdir=$(command git rev-parse --absolute-git-dir 2>/dev/null) \
        || gitdir=$(command git rev-parse --git-dir 2>/dev/null)

    if [[ -n "$gitdir" ]]; then
        if [[ -d "$gitdir/rebase-merge" || -d "$gitdir/rebase-apply" ]]; then
            parts+=("REBASE")
        elif [[ -f "$gitdir/MERGE_HEAD" ]]; then
            parts+=("MERGE")
        elif [[ -f "$gitdir/CHERRY_PICK_HEAD" ]]; then
            parts+=("CHERRY-PICK")
        elif [[ -f "$gitdir/REVERT_HEAD" ]]; then
            parts+=("REVERT")
        elif [[ -f "$gitdir/BISECT_LOG" ]]; then
            parts+=("BISECT")
        fi
    fi

    SOFTBOX_GIT_STATUS="${(j: :)parts}"
}

_softbox_venv() {
    SOFTBOX_VENV=""

    if [[ -n "$VIRTUAL_ENV" ]]; then
        SOFTBOX_VENV="${VIRTUAL_ENV:t}"
    elif [[ -n "$CONDA_DEFAULT_ENV" && "$CONDA_DEFAULT_ENV" != "base" ]]; then
        SOFTBOX_VENV="$CONDA_DEFAULT_ENV"
    fi
}

_softbox_jobs() {
    local n
    n=$(jobs -p 2>/dev/null | wc -l | tr -d ' ')
    n=${n:-0}
    SOFTBOX_JOBS="$n"
}

_softbox_precmd() {
    local exit_code=$?

    # 每次命令执行完后，在新提示符前加空行
    if [[ -n "$SOFTBOX_STARTED" ]]; then
        print ""
    fi
    SOFTBOX_STARTED=1

    _softbox_exit_color "$exit_code"
    local exit_color="$REPLY"

    _softbox_get_nic_ip
    _softbox_get_ram
    _softbox_git_info
    _softbox_venv
    _softbox_jobs

    local user="${USER}"
    local host="${HOST%%.*}"

    local cwd
    cwd=$(print -P '%~' 2>/dev/null)
    [[ -z "$cwd" ]] && cwd="."

    local now
    strftime -s now '%Y-%m-%d > %H:%M:%S'

    # 转义特殊字符，避免 prompt_subst / prompt 扩展导致路径等异常
    _softbox_esc "$user";   local esc_user="$REPLY"
    _softbox_esc "$host";   local esc_host="$REPLY"
    _softbox_esc "$cwd";    local esc_cwd="$REPLY"
    _softbox_esc "$now";    local esc_now="$REPLY"

    local branch_esc=""
    local status_esc=""
    if [[ -n "$SOFTBOX_GIT_BRANCH" ]]; then
        _softbox_esc "$SOFTBOX_GIT_BRANCH"
        branch_esc="$REPLY"
        if [[ -n "$SOFTBOX_GIT_STATUS" ]]; then
            _softbox_esc "$SOFTBOX_GIT_STATUS"
            status_esc="$REPLY"
        fi
    fi

    local venv_esc=""
    if [[ -n "$SOFTBOX_VENV" ]]; then
        _softbox_esc "$SOFTBOX_VENV"
        venv_esc="$REPLY"
    fi

    # Git 分支与仓库状态
    local git_part_plain=""
    local git_part_colored=""

    if [[ -n "$SOFTBOX_GIT_BRANCH" ]]; then
        if [[ -n "$SOFTBOX_GIT_STATUS" ]]; then
            git_part_plain=" > [${SOFTBOX_GIT_BRANCH}|${SOFTBOX_GIT_STATUS}]"
            git_part_colored=" ${C_GRAY}> [${C_RESET}${C_GREEN}${branch_esc}${C_RESET}${C_GRAY}|${C_RESET}${C_YELLOW}${status_esc}${C_RESET}${C_GRAY}]${C_RESET}"
        else
            git_part_plain=" > [${SOFTBOX_GIT_BRANCH}]"
            git_part_colored=" ${C_GRAY}> [${C_RESET}${C_GREEN}${branch_esc}${C_RESET}${C_GRAY}]${C_RESET}"
        fi
    fi

    # 后台 jobs
    local jobs_part_plain=""
    local jobs_part_colored=""

    if [[ -n "$SOFTBOX_JOBS" && "$SOFTBOX_JOBS" -gt 0 ]]; then
        jobs_part_plain=" | ${SOFTBOX_JOBS}jobs"
        jobs_part_colored=" ${C_GRAY}|${C_RESET} ${C_CYAN}${SOFTBOX_JOBS}jobs${C_RESET}"
    fi

    # 第一行纯文本，用于计算显示宽度
    local left_prefix_plain="┌[${user}@${host}] - [${cwd}]"
    local plain_left1="${left_prefix_plain}${git_part_plain} -- [${now}]${jobs_part_plain}"

    local plain_ip="[${SOFTBOX_NIC}:${SOFTBOX_IP}]"

    # RAM 里的 % 必须转义，否则会被提示符解释
    local ram_plain="[RAM: ${SOFTBOX_RAM}]"
    ram_plain="${ram_plain//\%/%%}"
    local ram_shown="${SOFTBOX_RAM//\%/%%}"

    # Zsh 的 (m) 用于计算多字节显示宽度
    local w_left1=${(m)#plain_left1}
    local w_ip=${(m)#plain_ip}
    local w_ram=${(m)#ram_plain}

    local max_right=$(( w_ip > w_ram ? w_ip : w_ram ))

    local cols=${COLUMNS:-0}
    if (( cols <= 0 )); then
        cols=$(tput cols 2>/dev/null || print 80)
    fi

    # 第一行左侧到右侧块起始位置之间的空格数
    local pad1=$(( cols - w_left1 - max_right ))
    (( pad1 < 1 )) && pad1=1

    # 如果 RAM 比 IP 短，则给 RPROMPT 尾部补空格，
    # 使 RAM 与 IP 左对齐，而不是各自贴右。
    local pad_ram=$(( max_right - w_ram ))

    local spaces_pad1=""
    local spaces_ram=""
    printf -v spaces_pad1 '%*s' "$pad1" ''
    if (( pad_ram > 0 )); then
        printf -v spaces_ram '%*s' "$pad_ram" ''
    fi

    # 第一行彩色部分
    local colored_prefix="${C_CYAN}┌${C_RESET}${C_GRAY}[${C_RESET}${C_WHITE}${esc_user}@${esc_host}${C_RESET}${C_GRAY}] - [${C_RESET}${C_BLUE}${esc_cwd}${C_RESET}${C_GRAY}]${C_RESET}"

    local colored_left1="${colored_prefix}${git_part_colored} ${C_GRAY}-- [${C_RESET}${C_DIM}${esc_now}${C_RESET}${C_GRAY}]${C_RESET}${jobs_part_colored}"

    local colored_ip="${C_GRAY}[${C_RESET}${C_CYAN}${SOFTBOX_NIC}:${SOFTBOX_IP}${C_RESET}${C_GRAY}]${C_RESET}"
    local colored_ram="${C_GRAY}[${C_RESET}${C_GREEN}RAM: ${ram_shown}${C_RESET}${C_GRAY}]${C_RESET}"

    # 第二行虚拟环境部分
    local venv_part_colored=""
    if [[ -n "$SOFTBOX_VENV" ]]; then
        venv_part_colored="${C_GRAY}(${C_RESET}${C_GREEN}${venv_esc}${C_RESET}${C_GRAY})${C_RESET}"
    fi

    # 第一行 + 第二行左侧提示符
    # 注意：exit_code 必须在 precmd 最开始捕获
    PROMPT="${colored_left1}${spaces_pad1}${colored_ip}
${C_CYAN}└'${C_RESET}${exit_color}${exit_code}${C_RESET}${C_GRAY}|${C_RESET}${venv_part_colored}${C_CYAN}>>>${C_RESET} "

    # 第二行右侧 RAM；RPROMPT 自动右对齐
    RPROMPT="${colored_ram}${spaces_ram}"
}
