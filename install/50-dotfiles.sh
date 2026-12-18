# shellcheck shell=bash
#
# Links the dotfiles listed in the `links` manifest into $HOME. Sourced by
# bootstrap.sh.
#
# A link that already points at the right source is left alone. A real file or
# directory in the way is moved to ~/.dotfiles-backup/<ts>/ first, keeping its
# path relative to $HOME. A link pointing elsewhere is replaced without a backup.

set -euo pipefail

link_dotfiles() {
	local backup line source target
	backup=$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)

	while IFS= read -r line || [ -n "$line" ]; do
		case $line in '' | '#'*) continue ;; esac
		source=$DOTFILES/${line%% -> *}
		target=$HOME/${line#* -> }

		if [ ! -e "$source" ]; then
			die "links names a source that doesn't exist: ${source#"$DOTFILES"/}"
		fi
		if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
			continue
		fi

		mkdir -p "$(dirname "$target")"
		if [ -L "$target" ]; then
			rm "$target"
		elif [ -e "$target" ]; then
			mkdir -p "$backup/$(dirname "${target#"$HOME"/}")"
			mv "$target" "$backup/${target#"$HOME"/}"
			log "backed up ~/${target#"$HOME"/} to ${backup/#$HOME/~}/${target#"$HOME"/}"
		fi
		# -n: never follow an existing link to a directory and link inside it
		ln -sn "$source" "$target"
		changed "linked ~/${target#"$HOME"/} -> ${source#"$DOTFILES"/}"
	done <"$DOTFILES/links"
}

# ssh refuses a config that others can write to
tighten() { # <mode> <path>
	if [ "$(/usr/bin/stat -f %Lp "$2")" != "$1" ]; then
		chmod "$1" "$2"
		changed "set mode $1 on ${2/#$HOME/~}"
	fi
}

link_dotfiles
tighten 700 "$HOME/.ssh"
tighten 600 "$DOTFILES/.ssh/config"
if [ -f "$HOME/.ssh/config.local" ]; then
	tighten 600 "$HOME/.ssh/config.local"
fi
