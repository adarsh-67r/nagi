# nagi fish config. Machine-specific bits go in ~/.config/fish/user.fish (loaded last, never shipped).
fish_add_path -g ~/.local/bin
set -q EDITOR; or set -gx EDITOR micro
# `go install` / `cargo install` land in ~/.local/bin too.
set -gx GOBIN ~/.local/bin
set -gx CARGO_INSTALL_ROOT ~/.local

if status is-interactive
    set -g fish_greeting

    # Nagi palette: snow text, ice-blue commands, scarf red for errors.
    set -g fish_color_normal e1e2e8
    set -g fish_color_command a2c9fd
    set -g fish_color_keyword d6bee4
    set -g fish_color_param e1e2e8
    set -g fish_color_option bbc7db
    set -g fish_color_quote 9fd3b0
    set -g fish_color_redirection 7fc4c0
    set -g fish_color_end d6bee4
    set -g fish_color_operator 7fc4c0
    set -g fish_color_escape 7fc4c0
    set -g fish_color_error ffb4ab
    set -g fish_color_comment 8d9199
    set -g fish_color_autosuggestion 5c6470
    set -g fish_color_valid_path --underline
    set -g fish_color_selection --background=1c2633
    set -g fish_color_search_match --background=1c2633
    set -g fish_color_cancel ffb4ab
    set -g fish_color_cwd a2c9fd
    set -g fish_color_user 7fc4c0
    set -g fish_color_host a2c9fd
    set -g fish_color_history_current a2c9fd
    set -g fish_pager_color_prefix a2c9fd
    set -g fish_pager_color_completion e1e2e8
    set -g fish_pager_color_description 8d9199
    set -g fish_pager_color_progress 8d9199
    set -g fish_pager_color_selected_background --background=1c2633

    command -q fastfetch; and fastfetch
    command -q starship; and starship init fish | source
    command -q zoxide; and zoxide init fish --cmd cd | source
    command -q mise; and mise activate fish | source  # per-project tool versions

    if command -q fd
        set -gx FZF_DEFAULT_COMMAND 'fd --hidden --follow --exclude .git'
        set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
        set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --follow --exclude .git'
    end
    command -q fzf; and fzf --fish | source  # Ctrl-R history, Ctrl-T files, Alt-C cd

    if command -q eza
        alias ls 'eza -lh --group-directories-first --icons=auto'
        alias la 'ls -a'
        alias lt 'eza --tree --level=2 --long --icons --git'
    end
    command -q bat; and alias cat 'bat --paging=never'

    # From CachyOS's fish config, adapted for plain Arch.
    function __last_cmd; echo $history[1]; end
    abbr -a !! --position anywhere --function __last_cmd   # bash-style !!
    abbr -a .. 'cd ..'
    abbr -a ... 'cd ../..'
    abbr -a .... 'cd ../../..'
    alias grep 'grep --color=auto'
    alias update 'upd'                                     # nagi's script: paru, flatpak, rust, firmware
    alias mirrors 'sudo cp /etc/pacman.d/mirrorlist{,.bak} && rate-mirrors --protocol https arch | sudo tee /etc/pacman.d/mirrorlist'
    alias limup 'sudo limine-update'                       # rebuild boot menu
    alias fixpacman 'sudo rm /var/lib/pacman/db.lck'
    alias cleanup 'sudo pacman -Rns (pacman -Qtdq)'        # orphaned packages
    alias big "expac -H M '%m\t%n' | sort -h | nl"         # packages by size
    alias rip "expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl"  # recently installed
    alias jctl 'journalctl -p 3 -xb'                       # this boot's errors
    alias psmem 'ps auxf | sort -nr -k 4 | head -10'       # top memory users
    alias tarnow 'tar -acf'
    alias untar 'tar -xvf'
    alias wget 'wget -c'

    # From nagi's old .zshrc.
    abbr -a install 'sudo pacman -S'
    abbr -a remove 'sudo pacman -Rs'
    abbr -a search 'pacman -Ss'
    abbr -a pget 'paru -S'
    abbr -a prem 'paru -R'
    abbr -a gc 'git clone'
    abbr -a gp 'git pull'
    alias unlock fixpacman
    alias orphans cleanup
    alias gpgfix 'sudo rm -rf /var/lib/pacman/sync && sudo pacman -Syy'
    alias rkeys 'sudo pacman-key --refresh-keys'
    alias cls 'clear && fastfetch'
    alias df 'df -h'
    alias free 'free -mt'
end

test -f ~/.config/fish/user.fish; and source ~/.config/fish/user.fish

set -gx FZF_DEFAULT_OPTS "$FZF_DEFAULT_OPTS --color=bg:#0a131d,bg+:#1c2633,fg:#c3cad6,fg+:#e1e2e8,hl:#a2c9fd,hl+:#a2c9fd,info:#bbc7db,prompt:#a2c9fd,pointer:#a2c9fd,marker:#9fd3b0,spinner:#7fc4c0,header:#d6bee4,border:#3a4656,gutter:#0a131d,query:#e1e2e8,label:#8d9199,separator:#141c26,scrollbar:#3a4656"
