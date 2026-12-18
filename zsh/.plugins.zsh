#!/bin/zsh
########################################################################################################################
# Plugins                                                                                                              #
########################################################################################################################
# Completion paths and compinit are handled in .zshrc / oh-my-zsh.

##########################################################################################
# zsh-autosuggestions                                                                    #
##########################################################################################
source "$HOMEBREW_ROOT/share/zsh-autosuggestions/zsh-autosuggestions.zsh"

# select suggestion with Ctrl+N
bindkey '^N' autosuggest-execute

##########################################################################################
# FZF                                                                                    #
##########################################################################################

export FZF_COMPLETION_OPTS='--border --info=inline'
export FZF_COMPLETION_TRIGGER=',,'
export FZF_DEFAULT_COMMAND="rg --files --hidden --glob '!.git'"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_DEFAULT_OPTS='--height=90% --info=inline --border --margin=1 --padding=1 --prompt="▶ " --pointer=" →" --marker="→ " --cycle --layout=reverse
 --bind shift-up:preview-up,shift-down:preview-down
 --color=fg:#cbccc6,bg:#1f2430,hl:#707a8c
 --color=fg+:#707a8c,bg+:#191e2a,hl+:#ffcc66
 --color=info:#73d0ff,prompt:#707a8c,pointer:#cbccc6
 --color=marker:#73d0ff,spinner:#73d0ff,header:#d4bfff'

# fzf -- use Ctrl+T to open auto-complete list
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# Open branch fuzzy finder with ^G^B
_fuzzy_git_branches() {
  zle -U "$(
    git branch --color=always --sort=-committerdate | \
    grep -v '^* ' | \
    grep -vE '^\s+(master|main)$' | \
    fzf-tmux --reverse --ansi --select-1 | \
    sed -E 's/^[ \t]*//'
  )"
}

zle -N fuzzy-git-branches _fuzzy_git_branches
bindkey '^G^B' fuzzy-git-branches

##########################################################################################
# zsh-syntax-highlighting                                                                #
##########################################################################################
# Must be sourced after all other widgets are defined.
source "$HOMEBREW_ROOT/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

typeset -A ZSH_HIGHLIGHT_PATTERNS
typeset -A ZSH_HIGHLIGHT_REGEXP
ZSH_HIGHLIGHT_HIGHLIGHTERS=(main pattern regexp)
ZSH_HIGHLIGHT_REGEXP+=('(gc|git commit|gamend|gam) -a?m \"[^"]{52,}' 'fg=red,bold')

##########################################################################################
# zsh-history-substring-search                                                           #
##########################################################################################
# Must be sourced after zsh-syntax-highlighting.
source "$HOMEBREW_ROOT/share/zsh-history-substring-search/zsh-history-substring-search.zsh"

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
