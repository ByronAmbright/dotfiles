#	                ██
#	               ░██
#	 ██████  ██████░██      ██████  █████
#	░░░░██  ██░░░░ ░██████ ░░██░░█ ██░░░██
#	   ██  ░░█████ ░██░░░██ ░██ ░ ░██  ░░
#	  ██    ░░░░░██░██  ░██ ░██   ░██   ██
#	 ██████ ██████ ░██  ░██░███   ░░█████
#	░░░░░░ ░░░░░░  ░░   ░░ ░░░     ░░░░░



# Not finished. Needs to be expanded on.

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH
# sh -c "$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
# Path to your oh-my-zsh installation.

export ZSH="/Users/bambright/.oh-my-zsh"

source $ZSH/oh-my-zsh.sh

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
    nvm
    ssh
    sudo
    task
    terraform
    tmux
    zsh-autosuggestions
    zsh-interactive-cd
    zsh-syntax-highlighting
)

setopt PROMPT_SUBST
PROMPT='%{$fg[green]%}%n:%{$fg_bold[blue]%}%2~ $(git_prompt_info)%{$reset_color%}%(!.#.$) '

ZSH_THEME_GIT_PROMPT_PREFIX="%{$fg[red]%}‹"
ZSH_THEME_GIT_PROMPT_SUFFIX="›%{$reset_color%}"

##########################################################################################
# Load other dotfiles                                                                    #
##########################################################################################
dotfiles_to_load=()
dotfiles_to_load+=("$HOME/.bashrc")
dotfiles_to_load+=("$HOME/.exports.zsh")
dotfiles_to_load+=("$HOME/.options.zsh")
dotfiles_to_load+=("$HOME/.plugins.zsh")
dotfiles_to_load+=("$HOME/.path.zsh")

# Load the dotfiles.
for file in "${dotfiles_to_load[@]}"; do
    if [[ -f ${file} ]]; then
        source "$file"
    fi
done
unset file

if [[ "$(osname)" == "MacOSX" ]]; then
    macos_dotfiles_to_load=()
    macos_dotfiles_to_load+=("$HOME/.macos.zsh")

    # Load our dotfiles.
    for file in "${macos_dotfiles_to_load[@]}"; do
        if [[ -f ${file} ]]; then
            source "$file"
        fi
    done
    unset file
fi


### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="/Users/bambright/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

export NVM_DIR="$HOME/.nvm"
[ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ] && \. "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" # This loads nvm
[ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ] && \. "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" # This loads nvm bash_completion
# nvm i 22.22.1
nvm i 24.22.3

# # Load autocompletions.
# source <(ng completion script)
# eval "$(task --completion zsh)"

export REPORTTIME=1
export TIMEFMT="%J   %U user %S system %P cpu %*E total"

LOGO=$(get_random_logo_for_fastfetch)
fastfetch --logo "$LOGO"

# pnpm
export PNPM_HOME='/Users/bambright/Library/pnpm'
case ":$PATH:" in
  ":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end
