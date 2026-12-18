# shellcheck shell=bash
#
# Checks that this machine is one the bootstrap can set up. Sourced by
# bootstrap.sh.

set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
	die "bootstrap.sh only sets up macOS"
fi
