# nagi zsh config. Machine-specific bits go in ~/.config/zsh/user.zsh (loaded last, never shipped).
typeset -U path fpath
path=(~/.local/bin $path)
export EDITOR=${EDITOR:-micro}
# `go install` / `cargo install` land in ~/.local/bin too.
export GOBIN=~/.local/bin CARGO_INSTALL_ROOT=~/.local

(( $+commands[fastfetch] )) && fastfetch

# History: shared between terminals, no duplicates. Start a command with a space to keep it out.
HISTFILE=~/.zsh_history HISTSIZE=50000 SAVEHIST=50000
setopt share_history extended_history hist_ignore_all_dups hist_save_no_dups hist_find_no_dups hist_ignore_space
setopt auto_cd interactive_comments numeric_glob_sort no_beep

# Keys: normal typing (no vi mode). Up/Down search history for what is already typed.
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search; zle -N down-line-or-beginning-search; zle -N edit-command-line
zmodload zsh/terminfo
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word          # Ctrl+arrows
bindkey '^[[H' beginning-of-line '^[OH' beginning-of-line '^[[F' end-of-line '^[OF' end-of-line
bindkey '^[[3~' delete-char '^H' backward-kill-word '^[[3;5~' kill-word
bindkey '^X^E' edit-command-line                                  # edit the command in $EDITOR
WORDCHARS=${WORDCHARS//[\/.=]}                                    # word keys stop at / . =
# Esc Esc puts sudo in front of the command (or takes it away).
sudo-toggle() {
  [[ -z $BUFFER ]] && zle up-history
  if [[ $BUFFER == sudo\ * ]]; then BUFFER=${BUFFER#sudo }; else BUFFER="sudo $BUFFER"; fi
  zle end-of-line
}
zle -N sudo-toggle; bindkey '\e\e' sudo-toggle

# Completion. The dump is rebuilt in full at most once a day.
[[ -d ~/.cache/zsh ]] || mkdir -p ~/.cache/zsh
autoload -Uz compinit
fresh=(~/.cache/zsh/zcompdump(N.mh-24))
if (( $#fresh )); then compinit -C -d ~/.cache/zsh/zcompdump; else compinit -d ~/.cache/zsh/zcompdump; touch ~/.cache/zsh/zcompdump; fi
unset fresh
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' menu no                                    # fzf-tab draws the menu
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:complete:(cd|z|__zoxide_z):*' fzf-preview 'eza -1 --icons=always --color=always $realpath'

# fzf: Ctrl-R history, Ctrl-T files, Alt-C cd.
if (( $+commands[fd] )); then
  export FZF_DEFAULT_COMMAND='fd --hidden --follow --exclude .git'
  export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
  export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
fi
[[ -r ~/.config/zsh/fzf.zsh ]] && source ~/.config/zsh/fzf.zsh    # Nagi colors
(( $+commands[fzf] )) && source <(fzf --zsh)

# Plugins, from the Arch and Chaotic-AUR packages. The order matters: fzf-tab after compinit, highlighting last.
plugins=/usr/share/zsh/plugins
[[ -r ~/.config/zsh/nagi.zsh ]] && source ~/.config/zsh/nagi.zsh  # Nagi colors
for f in $plugins/fzf-tab-git/fzf-tab.plugin.zsh $plugins/zsh-autosuggestions/zsh-autosuggestions.zsh; do
  [[ -r $f ]] && source $f
done
unset f

(( $+commands[starship] )) && source <(starship init zsh)
(( $+commands[zoxide] )) && source <(zoxide init zsh --cmd cd)
(( $+commands[mise] )) && source <(mise activate zsh)             # per-project tool versions
if (( $+commands[bat] )); then
  alias cat='bat --paging=never'
  export MANPAGER="sh -c 'col -bx | bat -l man -p'" MANROFFOPT=-c
fi

if (( $+commands[eza] )); then
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias la='ls -a'
  alias lt='eza --tree --level=2 --long --icons --git'
fi

# yazi, then stay in the folder you left it in.
y() {
  local tmp dir
  tmp=$(mktemp -t yazi-cwd.XXXXXX) || return
  command yazi "$@" --cwd-file="$tmp"
  dir=$(<"$tmp"); command rm -f -- "$tmp"
  [[ -n $dir && -d $dir ]] && builtin cd -- "$dir"
  return 0
}
alias lg=lazygit
mkcd() { mkdir -p -- "$1" && builtin cd -- "$1"; }

alias ..='cd ..' ...='cd ../..' ....='cd ../../..'
alias grep='grep --color=auto' df='df -h' free='free -mt' wget='wget -c'
alias cls='clear && fastfetch'
alias tarnow='tar -acf' untar='tar -xvf'
alias psmem='ps auxf | sort -nr -k 4 | head -10'                  # top memory users
alias jctl='journalctl -p 3 -xb'                                  # this boot's errors

# System
alias update=upd                                                  # nagi's script: paru, flatpak, rust, firmware
alias mirrors='sudo cp /etc/pacman.d/mirrorlist{,.bak} && rate-mirrors --protocol https arch | sudo tee /etc/pacman.d/mirrorlist'
alias limup='sudo limine-update'                                  # rebuild boot menu
alias install='sudo pacman -S' remove='sudo pacman -Rs' search='pacman -Ss' pget='paru -S' prem='paru -R'
alias fixpacman='sudo rm /var/lib/pacman/db.lck' unlock='sudo rm /var/lib/pacman/db.lck'
alias gpgfix='sudo rm -rf /var/lib/pacman/sync && sudo pacman -Syy' rkeys='sudo pacman-key --refresh-keys'
alias big="expac -H M '%m\t%n' | sort -h | nl"                    # packages by size
alias rip="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl"  # recently installed
cleanup() {                                                       # orphaned packages
  local -a orphans=(${(f)"$(pacman -Qtdq)"})
  (( $#orphans )) && sudo pacman -Rns $orphans || echo 'No orphaned packages.'
}
alias orphans=cleanup

# Git and Docker
alias gc='git clone' gp='git pull' gst='git status' gd='git diff' ga='git add' gcm='git commit -m'
alias gps='git push' gco='git checkout' gb='git branch' glog='git log --oneline --graph --decorate'
alias dps='docker ps' dcu='docker compose up -d' dcd='docker compose down' dcl='docker compose logs -f'

[[ -r ~/.config/zsh/user.zsh ]] && source ~/.config/zsh/user.zsh
[[ -r $plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && source $plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
unset plugins
true  # so the first prompt doesn't show an error
