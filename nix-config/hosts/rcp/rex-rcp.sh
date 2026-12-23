# shellcheck shell=bash
# Invoked through Home Manager's writeShellApplication. Use only on a private
# persistent volume with locks shared between pods. Each slot is one device.
set -euo pipefail
die() {
	printf '%s\n' "$*" >&2
	exit 1
}
usage() {
	cat <<'HELP'
rex-rcp [--slot NAME] [start|status|off|on|pair|stop|cli ...]
  start   Start in this job, or reconnect an existing server (default).
  status  Show the Tailscale URL or first sign-in link.
  off/on  Pause or resume remote access while keeping terminals alive.
  pair    Show a QR code for a second device.
  stop    End the server and ALL its terminals. Keep the device identity.
  cli     Run a Rex command here, e.g. rex-rcp cli ls.
Use a separate slot for overlapping jobs, e.g. rex-rcp --slot train.
HELP
}

node=rex-rcp
if [[ ${1:-} == --slot ]]; then
	[[ ${2:-} =~ ^[a-z0-9][a-z0-9-]{0,22}[a-z0-9]$|^[a-z0-9]$ ]] ||
		die "Use 1-24 lowercase letters, digits or internal hyphens."
	node+="-$2"
	shift 2
fi
action=${1:-start}
if (($# > 0)); then shift; fi
case "$action" in
help | -h | --help)
	usage
	exit 0
	;;
start | status | off | on | stop | pair) (($# == 0)) || die "Unexpected arguments. See rex-rcp help." ;;
cli) ;;
*)
	usage >&2
	exit 2
	;;
esac

private_dir() {
	[[ -d "$1" ]] || mkdir -m 700 -- "$1"
	[[ -O "$1" && -d "$1" && ! -L "$1" && $(stat -c %a -- "$1") == 700 ]] ||
		die "Expected a private directory owned by you (mode 700): $1"
}

# Stable socket path, but backed only by this pod's local /tmp.
unset REX_SERVER REX_BLOCK REX_CLIENT
export REX_RUNTIME_DIR="/tmp/$node-$UID"
private_dir "$REX_RUNTIME_DIR"
local_rex() { rex --autostart=false "$@"; }
case "$action" in
status | stop) exec rex --autostart=false server "$action" ;;
off | pair) exec rex --autostart=false server tailscale "$action" ;;
on) exec rex --autostart=false server tailscale on --hostname "$node" ;;
cli) exec rex --autostart=false "$@" ;;
esac

if local_rex --timeout 2s ls >/dev/null 2>&1; then
	local_rex server tailscale on --hostname "$node"
	exec rex --autostart=false server status
fi

volume=${HAAS_HOME:-/mnt/haas-home}
[[ "$volume" == /* && -d "$volume" ]] || die "Missing HaaS home: $volume"
private_dir "$volume/.rex-rcp"
state="$volume/.rex-rcp/$node"
private_dir "$state"

# fd 9 stays open in the foreground server for its lifetime. A second pod
# must obtain this same lock before it can touch the device's private state.
exec 9>>"$state/active.lock"
flock -n 9 || die "$node is busy or the volume cannot lock. Check the old job or use another --slot."
# Rex normally splits shared storage by /etc/machine-id. Transfer only this
# dedicated, locked directory to the new pod. Leave host ID and keys intact.
rm -f -- "$state/machine-owner"

log="$REX_RUNTIME_DIR/server.log"
if [[ -x "$HOME/.nix-profile/bin/zsh" ]]; then export SHELL="$HOME/.nix-profile/bin/zsh"; fi
# Owner-only Tailscale. One browser sign-in, no reusable auth key in Nix.
nohup setsid rex server run --state-dir "$state" --restore=false \
	--tailscale --tailscale-hostname "$node" </dev/null >"$log" 2>&1 &
pid=$!
exec 9>&-

for ((i = 0; i < 100; i++)); do
	kill -0 "$pid" 2>/dev/null || die "Rex exited during startup. Check $log"
	if local_rex --timeout 1s ls >/dev/null 2>&1; then
		# A fresh login shell makes the job visible in the Mac session picker.
		local_rex new "$node" --cwd "$PWD" --shell=none -- "${SHELL:-/bin/bash}" -l ||
			printf 'Open a new session from Rex for Mac. The first shell failed to start.\n' >&2
		local_rex server status
		printf 'If sign-in is pending, run the status command for this slot. Log: %s\n' "$log"
		exit 0
	fi
	sleep 0.15
done
die "Rex is still starting. Check $log and run status for this slot."
