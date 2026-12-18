#	                ██
#	               ░██
#	 ██████  ██████░██      ██████  █████
#	░░░░██  ██░░░░ ░██████ ░░██░░█ ██░░░██
#	   ██  ░░█████ ░██░░░██ ░██ ░ ░██  ░░
#	  ██    ░░░░░██░██  ░██ ░██   ░██   ██
#	 ██████ ██████ ░██  ░██░███   ░░█████
#	░░░░░░ ░░░░░░  ░░   ░░ ░░░     ░░░░░

# Homebrew's prefix is exported by `brew shellenv` in ~/.zprofile; fall back to asking brew once.
: "${HOMEBREW_PREFIX:=$(brew --prefix 2>/dev/null)}"
export HOMEBREW_PREFIX

##########################################################################################
# Oh My Zsh                                                                              #
##########################################################################################
export ZSH="$HOME/.oh-my-zsh"

# Completion search path must be set before oh-my-zsh runs compinit.
fpath=(
    ~/.zsh/completion
    "$HOMEBREW_PREFIX/share/zsh-completions"
    "$HOMEBREW_PREFIX/share/zsh/site-functions"
    $fpath
)

# Must be set before sourcing oh-my-zsh, otherwise the list is ignored.
# zsh-autosuggestions and zsh-syntax-highlighting are loaded from Homebrew in .plugins.zsh.
# nvm is handled below (lazy-loaded) instead of through the oh-my-zsh plugin.
plugins=(
    ant
    azure
    brew
    docker
    docker-compose
    fzf
    gh
    git
    golang
    gradle
    helm
    k9s
    kubectl
    macos
    ng
    npm
    ssh
    sudo
    task
    terraform
    tmux
    zsh-interactive-cd
)

source "$ZSH/oh-my-zsh.sh"

setopt PROMPT_SUBST
PROMPT='%{$fg[green]%}%n:%{$fg_bold[blue]%}%2~ $(git_prompt_info)%{$reset_color%}%(!.#.$) '

ZSH_THEME_GIT_PROMPT_PREFIX="%{$fg[red]%}‹"
ZSH_THEME_GIT_PROMPT_SUFFIX="›%{$reset_color%}"

##########################################################################################
# Load other dotfiles                                                                    #
##########################################################################################
# Shell-agnostic files shared with bash (aliases, exports, functions), then zsh-specific ones.
# ~/.bashrc itself is not sourced: it contains bash-only settings.
dotfiles_to_load=()
dotfiles_to_load+=("$HOME/.bashrc.secret")
dotfiles_to_load+=("$HOME/.bash_exports")
dotfiles_to_load+=("$HOME/.bash_library")
dotfiles_to_load+=("$HOME/.bash_library_private")
dotfiles_to_load+=("$HOME/.bash_aliases")
dotfiles_to_load+=("$HOME/.exports.zsh")
dotfiles_to_load+=("$HOME/.options.zsh")
dotfiles_to_load+=("$HOME/.path.zsh")
dotfiles_to_load+=("$HOME/.plugins.zsh")

for file in "${dotfiles_to_load[@]}"; do
    if [[ -f ${file} ]]; then
        source "$file"
    fi
done
unset file dotfiles_to_load

if [[ "$OSTYPE" == darwin* && -f "$HOME/.macos.zsh" ]]; then
    source "$HOME/.macos.zsh"
fi


### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="/Users/bambright/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

##########################################################################################
# Node (nvm)                                                                             #
##########################################################################################
# Loading nvm.sh costs ~2s per shell, so only put the default node on PATH here and load
# nvm itself the first time `nvm` is run. Pick the version with: nvm alias default <version>
export NVM_DIR="$HOME/.nvm"

_nvm_add_default_node_to_path() {
    local alias_file="$NVM_DIR/alias/default" version
    [[ -r "$alias_file" ]] || return
    version="$(<"$alias_file")"
    version="${version#v}"
    # The alias may be partial (e.g. "24"), so take the newest installed match.
    local -a matches=("$NVM_DIR"/versions/node/v${version}*(N/nOn))
    (( ${#matches} )) && path=("${matches[1]}/bin" $path)
}


if [[ "$(osname)" == "Ubuntu" ]]; then
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
elif [[ "$(osname)" == "MacOSX" ]]; then
    _nvm_add_default_node_to_path
    unfunction _nvm_add_default_node_to_path

    nvm() {
        unfunction nvm
        [ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ] && \. "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
        [ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ] && \. "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"
        nvm "$@"
    }
fi

##########################################################################################
# Generated completions                                                                  #
##########################################################################################
# Only for tools that are installed. The output is cached because generating it is slow
# (ng ~1.4s, task ~0.2s); it is regenerated whenever the tool's binary is newer than the cache.
_load_cached_completion() {
    local name="$1"; shift
    (( $+commands[$name] )) || return 0
    local cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/completion-$name.zsh"
    if [[ ! -s "$cache" || "${commands[$name]:A}" -nt "$cache" ]]; then
        mkdir -p "${cache:h}"
        "$@" >| "$cache" 2>/dev/null || { rm -f "$cache"; return 0; }
    fi
    source "$cache"
}
_load_cached_completion ng ng completion script
_load_cached_completion task task --completion zsh
unfunction _load_cached_completion

export REPORTTIME=1
export TIMEFMT="%J   %U user %S system %P cpu %*E total"

# Only show fastfetch in top-level shells, not in nested shells or subshells.
if [[ $SHLVL -eq 1 ]] && command -v fastfetch >/dev/null; then
    fastfetch --logo "$(get_random_logo_for_fastfetch)"
fi

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  ":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end
