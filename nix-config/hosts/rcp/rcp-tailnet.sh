#!/usr/bin/env bash
# In the RCP job, run bash rcp-tailnet.sh to join, then bash rcp-tailnet.sh down to leave.
# Use a reusable, ephemeral, untagged TS_AUTHKEY from the environment or Doppler (dotfiles).
# The job needs tailscale, tailscaled and jq. No root access or systemd required.
set -euo pipefail
umask 077

key=${TS_AUTHKEY:-}
unset TS_AUTHKEY
export PATH="$PATH:$HOME/.local/bin"
run="$HOME/.cache/rcp-tailnet"
state="${HAAS_HOME:-$HOME}/.local/state/rcp-tailnet"
ts=(tailscale --socket="$run/ts.sock")
status() { "${ts[@]}" status --json --peers=false; }

die() {
	printf '%s\n' "$*" >&2
	exit 1
}

case ${1:-up} in
down)
	if [[ -e $run/ts.sock ]]; then
		"${ts[@]}" logout
		echo "Removed this job from Tailscale."
	fi
	exit 0
	;;
up) ;;
*)
	echo "Usage: ${0##*/} [up|down]" >&2
	exit 2
	;;
esac

for cmd in tailscale tailscaled jq; do
	command -v "$cmd" >/dev/null || die "Missing $cmd in the job's PATH."
done
if ! status >/dev/null 2>&1; then
	# Keep the SSH host key across jobs, but register a fresh device each time.
	mkdir -p "$run" "$state"
	TAILSCALE_SSH_DEFAULT_PATH="$HOME/.nix-profile/bin:$PATH" \
		nohup tailscaled --tun=userspace-networking --state=mem: \
		--statedir="$state" --socket="$run/ts.sock" \
		</dev/null >"$run/daemon.log" 2>&1 &
	pid=$!
	for _ in {1..50}; do
		status >/dev/null 2>&1 && break
		kill -0 "$pid" 2>/dev/null || break
		sleep 0.1
	done
	status >/dev/null || die "Check $run/daemon.log"
fi

if ! status | jq -e '.BackendState == "Running"' >/dev/null; then
	if [[ -z $key ]]; then
		command -v doppler >/dev/null || die "Set TS_AUTHKEY or install the Doppler CLI."
		key=$(doppler secrets get TS_AUTHKEY --plain --project dotfiles)
	fi
	: "${key:?TS_AUTHKEY is empty}"
	"${ts[@]}" up --ssh --hostname=rcp-job --timeout=30s \
		--accept-dns=false --accept-routes=false --auth-key=file:/dev/stdin <<<"$key"
fi
unset key

# MagicDNS can add a suffix if an earlier job still holds the name.
host=$(status | jq -er '.Self.DNSName // "" | split(".")[0] | select(length > 0)') ||
	die "No MagicDNS name yet. Run this command again to check."
if [[ $host != rcp-job ]]; then
	echo "Tailscale assigned $host. Check for an older job named rcp-job." >&2
fi
echo "ssh $(id -un)@$host"
