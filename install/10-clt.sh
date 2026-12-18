# shellcheck shell=bash
#
# Apple's Command Line Tools, which git and Homebrew need. Sourced by
# bootstrap.sh.

set -euo pipefail

if ! xcode-select -p >/dev/null 2>&1; then
	# While this file exists, softwareupdate lists the tools as an update
	clt_placeholder=/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
	touch "$clt_placeholder"
	clt_label=$(softwareupdate -l | grep '\*.*Command Line' | tail -n 1 | sed 's/^[^C]* //' || true)
	if [ -z "$clt_label" ]; then
		rm -f "$clt_placeholder"
		die "softwareupdate lists no Command Line Tools to install"
	fi
	as_root softwareupdate -i "$clt_label" --verbose
	rm -f "$clt_placeholder"
	changed "installed $clt_label"
fi
