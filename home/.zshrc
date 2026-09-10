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

# ---- prompt: [user@host dir] with a phosphor-green git branch ----
autoload -Uz vcs_info
precmd_vcs() { vcs_info }
precmd_functions+=(precmd_vcs)
zstyle ':vcs_info:git:*' formats ' %F{114}%b%f'
zstyle ':vcs_info:*' enable git
setopt PROMPT_SUBST
PROMPT='%F{114}[%f%n@%m %F{250}%1~%f%F{114}]%f${vcs_info_msg_0_} %(?..%F{203}%?%f )%# '

# ---- plugins (order matters: highlighting must load last) ----
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] \
  && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#3a4741'

[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] \
  && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
