# shellcheck shell=bash
#
# Checks that this machine is one the bootstrap can set up, then asks for the
# sudo password once for the whole run. Running as root, or as a user who is not
# an administrator, is refused earlier, in bootstrap.sh. Sourced by bootstrap.sh.

set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
	die "bootstrap.sh only sets up macOS"
fi

start_sudo_keepalive
