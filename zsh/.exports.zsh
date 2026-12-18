#!/bin/zsh
########################################################################################################################
# Global Exports                                                                                                       #
########################################################################################################################

export EDITOR="vim";
export GOPATH="$HOME/go"

##########################################################################################
# History                                                                                #
##########################################################################################
export HISTFILE=~/.zsh_history
export HISTSIZE=1000000                   # big big history
export SAVEHIST=1000000                   # big big history

setopt extended_history       # save timestamps with each entry
setopt share_history          # share history between sessions (implies incremental append)
setopt hist_verify            # show expanded history before running it
setopt hist_ignore_all_dups   # drop older duplicates of a command
setopt hist_reduce_blanks     # trim extra whitespace
setopt hist_ignore_space      # commands starting with a space are not saved

export ERL_AFLAGS="-kernel shell_history enabled"

##########################################################################################
# Zsh                                                                                    #
##########################################################################################

export HOMEBREW_ROOT="${HOMEBREW_PREFIX:-$(brew --prefix 2>/dev/null)}"
