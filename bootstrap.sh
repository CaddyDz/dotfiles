#!/usr/bin/env bash
#
# Set up this Mac from the dotfiles repo. Safe to run again: every module
# checks before it changes anything, and the run ends with "<N> change(s)".
#
#   curl -fsSL https://raw.githubusercontent.com/CaddyDz/dotfiles/master/bootstrap.sh | bash
#   ./bootstrap.sh [--yes] [--ci] [--only <module>]... [--skip <module>]...
#
# Piped from curl, it clones the repo to ~/Code/dotfiles, or pulls it if it is
# already there, and runs that copy. Run from a checkout, it uses the files on
# disk as they are and never pulls.
#
# The modules in install/ are sourced in order, so they share this shell: its
# variables, the functions in lib/log.sh and what an earlier module exported.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

REPO=https://github.com/CaddyDz/dotfiles
CHECKOUT=$HOME/Code/dotfiles

YES=false
ONLY=""
SKIP=""
# Modules read this to leave out what needs a person
export BOOTSTRAP_CI=false

usage() {
	cat <<'EOF'
Usage: bootstrap.sh [--yes] [--ci] [--only <module>]... [--skip <module>]...

  --yes            start without asking
  --ci             for CI: implies --yes, and modules skip what needs a person
  --only <module>  run only this module; repeat it for more
  --skip <module>  leave this module out; repeat it for more

A module is a file in install/, named with or without its number:
50-dotfiles or dotfiles.
EOF
}

parse_args() {
	while [ $# -gt 0 ]; do
		case $1 in
		--yes) YES=true ;;
		--ci)
			BOOTSTRAP_CI=true
			YES=true
			;;
		--only | --skip)
			if [ $# -lt 2 ]; then
				echo "$1 needs a module name" >&2
				exit 2
			fi
			if [ "$1" = --only ]; then
				ONLY="$ONLY $2"
			else
				SKIP="$SKIP $2"
			fi
			shift
			;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $1" >&2
			usage >&2
			exit 2
			;;
		esac
		shift
	done
}

confirm() {
	local answer
	printf 'This sets up this Mac from the dotfiles repo. Files it replaces in %s\n' "$HOME"
	printf 'are moved to ~/.dotfiles-backup first. Continue? (y/N) '
	# From the terminal: piped from curl, stdin is the script itself
	if ! read -r answer 2>/dev/null </dev/tty; then
		printf '\nNo terminal to ask on. Pass --yes to start without asking\n' >&2
		exit 1
	fi
	case $answer in
	y | Y | yes) ;;
	*)
		echo "Nothing was changed"
		exit 1
		;;
	esac
}

# Clone the repo to $CHECKOUT, or pull it if it is already there
fetch_checkout() {
	local tmp
	if ! xcode-select -p >/dev/null 2>&1; then
		# git comes with the Command Line Tools, and install/10-clt.sh is what
		# installs them. A tarball of the repo needs no git, so run it from one.
		tmp=$(mktemp -d)
		curl -fsSL "$REPO/archive/refs/heads/master.tar.gz" |
			tar -xz -C "$tmp" --strip-components 1
		bash "$tmp/bootstrap.sh" --yes --only clt
		rm -rf "$tmp"
	fi
	if [ -d "$CHECKOUT/.git" ]; then
		git -C "$CHECKOUT" pull --ff-only
	else
		git clone "$REPO" "$CHECKOUT"
	fi
}

# Is the module in the list, under its full name or the name without its number?
listed() { # <list> <module>
	case " $1 " in
	*" $2 "* | *" ${2#[0-9][0-9]-} "*) return 0 ;;
	esac
	return 1
}

# Set MODULES to the install/ modules to run, in order
select_modules() {
	local file module want known=""
	MODULES=""
	for file in "$DOTFILES"/install/[0-9][0-9]-*.sh; do
		module=$(basename "$file" .sh)
		known="$known $module"
		if [ -n "$ONLY" ] && ! listed "$ONLY" "$module"; then
			continue
		fi
		if listed "$SKIP" "$module"; then
			continue
		fi
		MODULES="$MODULES $module"
	done
	# A mistyped name must not quietly run, or skip, something else
	for want in $ONLY $SKIP; do
		for module in $known; do
			if listed "$want" "$module"; then
				continue 2
			fi
		done
		echo "No module named \"$want\". The modules are:$known" >&2
		exit 2
	done
}

# At the end of a run, stop the sudo keep-alive and, if the run failed, say
# which module it stopped in
explain_stop() { # <exit status> <module>
	stop_sudo_keepalive
	if [ "$1" -ne 0 ]; then
		echo "error: stopped in ${2:-bootstrap.sh} with exit status $1. Log: $LOG_FILE" >&2
	fi
}

run_modules() {
	local module=""
	trap 'explain_stop "$?" "$module"' EXIT
	for module in $MODULES; do
		log "==> $module"
		# shellcheck source=/dev/null
		source "$DOTFILES/install/$module.sh"
	done
	module=""
	# The EXIT trap stops it after a failure, but bash 3.2 skips that trap
	# when this subshell ends normally
	stop_sudo_keepalive
	echo "$CHANGES change(s)"
}

main() {
	local here=""
	parse_args "$@"

	# Here, not in a module, so --only can't skip it
	if [ "$(id -u)" -eq 0 ] || [ -n "${SUDO_USER:-}" ]; then
		echo "Run bootstrap.sh as your user, not with sudo: it asks for the password when it needs root" >&2
		exit 1
	fi
	case " $(id -Gn) " in
	*" admin "*) ;;
	*)
		echo "$(id -un) is not an administrator of this Mac. Run bootstrap.sh as one" >&2
		exit 1
		;;
	esac
	if ! $YES; then
		confirm
	fi

	# Piped from curl there is no file, so BASH_SOURCE is empty
	if [ -n "${BASH_SOURCE[0]:-}" ]; then
		here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
	fi
	if [ -z "$here" ] || [ ! -d "$here/install" ]; then
		fetch_checkout
		exec "$CHECKOUT/bootstrap.sh" --yes "$@"
	fi

	DOTFILES=$here
	# shellcheck source=lib/log.sh
	source "$DOTFILES/lib/log.sh"
	# shellcheck source=lib/sudo.sh
	source "$DOTFILES/lib/sudo.sh"
	select_modules
	logged run_modules
}

# Called on the last line, so a download that was cut short runs nothing
main "$@"
