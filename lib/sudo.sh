# shellcheck shell=bash
#
# Root for the few steps that need it. bootstrap.sh runs as the user, never as
# root, and wraps each root-only command in as_root. Sourced by bootstrap.sh.

set -euo pipefail

SUDO_KEEPALIVE_PID=""

# Run one command as root: /etc/paths, /etc/pam.d/sudo_local, pmset, scutil,
# softwareupdate. Everything else runs as the user.
as_root() {
	sudo "$@"
}

# Ask for the password once, then keep the ticket alive for the whole run:
# macOS forgets it after 5 minutes, and Homebrew's installer needs a cached one
# (it checks `sudo -n -l mkdir` and won't prompt).
start_sudo_keepalive() {
	if ! sudo -n true 2>/dev/null; then
		log "Some steps need root. sudo asks for your password once."
		sudo -v || die "sudo needs your password, and there is no terminal to ask on"
	fi
	# Its output goes nowhere: holding the pipe to tee open would keep the run
	# from ever ending. It stops by itself within a minute of bootstrap.sh.
	while true; do
		sudo -n true || :
		sleep 60
		kill -0 "$$" || exit 0
	done >/dev/null 2>&1 </dev/null &
	SUDO_KEEPALIVE_PID=$!
}

# Called from the EXIT trap in bootstrap.sh, so a failed run leaves no loop
stop_sudo_keepalive() {
	if [ -n "$SUDO_KEEPALIVE_PID" ]; then
		kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || :
		SUDO_KEEPALIVE_PID=""
	fi
}
