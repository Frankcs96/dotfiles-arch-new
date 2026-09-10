#
# ~/.zshrc
#

# ---- history ----
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS
setopt SHARE_HISTORY INC_APPEND_HISTORY EXTENDED_HISTORY

# ---- navigation / behaviour ----
setopt AUTO_CD               # `..` instead of `cd ..`
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS
setopt INTERACTIVE_COMMENTS
setopt NO_BEEP

# ---- completion ----
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'   # case-insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*:descriptions' format '%F{green}-- %d --%f'

# ---- keybinds ----
bindkey -e                                   # emacs-style
bindkey '^[[A' history-search-backward        # Up: search by prefix
bindkey '^[[B' history-search-forward
bindkey '^[[1;5C' forward-word                # Ctrl+Right
bindkey '^[[1;5D' backward-word               # Ctrl+Left
bindkey '^[[3~' delete-char

# ---- aliases (ported from .bashrc) ----
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -lh'
alias la='ls -lah'
alias ..='cd ..'
alias ...='cd ../..'

# ---- environment ----
export PATH="$HOME/.local/bin:$PATH"
export EDITOR="${EDITOR:-vim}"

# ---- prompt ----------------------------------------------------------
# Colours are NAMED (blue/red/cyan...), not hex, so they resolve through the
# terminal's ANSI palette - which apply.sh generates from phosphor.conf.
# Change the palette and this prompt follows automatically.

autoload -Uz vcs_info
setopt PROMPT_SUBST

zstyle ':vcs_info:*'      enable git
zstyle ':vcs_info:git:*'  check-for-changes true
zstyle ':vcs_info:git:*'  stagedstr   '+'      # %c - staged changes
zstyle ':vcs_info:git:*'  unstagedstr '*'      # %u - unstaged changes

# Untracked-files marker. vcs_info only runs this hook when it already knows
# we're in a work tree, so no `git rev-parse` guard is needed; and `ls-files`
# stopping at the first hit beats piping a full `git status` to grep.
zstyle ':vcs_info:git*+set-message:*' hooks git-untracked
+vi-git-untracked() {
    [[ -n $(git ls-files --others --exclude-standard --directory \
            --no-empty-directory 2>/dev/null | head -n1) ]] \
        && hook_com[misc]='?'
}

#            (  ?*+   branch  )
zstyle ':vcs_info:git:*' formats \
    ' %F{blue}(%F{red}%m%u%c%F{magenta}%b%F{blue})%f'
zstyle ':vcs_info:git:*' actionformats \
    ' %F{blue}(%F{red}%m%u%c%F{magenta}%b%F{blue}|%F{yellow}%a%F{blue})%f'

precmd_vcs_info() { vcs_info }
precmd_functions+=( precmd_vcs_info )

# Show user@host only over SSH, so a remote shell is never mistaken for local.
if [[ -n $SSH_CONNECTION || -n $SSH_TTY ]]; then
    _ctx='%F{white}%n%F{red}@%F{white}%m'
else
    _ctx='%F{white}F%F{red}C%F{white}S'
fi

# [FCS] ➜ dir (?*+branch)
#   ➜ turns red and shows the exit status when a command fails
PROMPT='%B%F{blue}[%f'"$_ctx"'%F{blue}]%f%b '
PROMPT+='%(?.%B%F{green}➜%f%b.%B%F{red}➜%f%b %F{red}%?%f) '
PROMPT+='%F{cyan}%c%f'
PROMPT+='${vcs_info_msg_0_} '

# ---- plugins (order matters: highlighting must load last) ----
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] \
  && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#3a4741'

[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] \
  && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
