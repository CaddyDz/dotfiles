# shellcheck shell=bash
#
# Messages, the change count and the log file for bootstrap.sh and the
# install/ modules. Sourced by bootstrap.sh.

set -euo pipefail

LOG_FILE=$HOME/Library/Logs/dotfiles-bootstrap.log
CHANGES=0

log() {
	printf '%s\n' "$*"
}

# Report one thing the run changed on this Mac. bootstrap.sh prints the count
# at the end, and a run right after a finished one must count 0.
changed() {
	CHANGES=$((CHANGES + 1))
	printf 'changed: %s\n' "$*"
}

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

# Run a command, copying everything it prints to the log file. The command
# runs in a subshell, so it has to print the change count itself.
logged() {
	mkdir -p "$(dirname "$LOG_FILE")"
	printf '\n=== %s\n' "$(date '+%F %T')" >>"$LOG_FILE"
	"$@" 2>&1 | tee -a "$LOG_FILE"
}
