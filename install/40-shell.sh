# shellcheck shell=bash
#
# The parts of the zsh setup that aren't dotfiles: oh-my-zsh and a quiet
# login. Sourced by bootstrap.sh.

set -euo pipefail

# No "Last login" line in a new terminal
if [ ! -e "$HOME/.hushlogin" ]; then
	touch "$HOME/.hushlogin"
	changed "created ~/.hushlogin"
fi

if [ ! -d "$HOME/.oh-my-zsh" ]; then
	# ZSH: install where the check above looks, even if the variable is exported.
	# The rest: don't start a new zsh, change the login shell or replace .zshrc.
	curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh |
		ZSH=$HOME/.oh-my-zsh RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -s -- --unattended
	changed "installed oh-my-zsh"
fi
