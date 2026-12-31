#!/usr/bin/env bash
# Usage: scripts/ssh.sh            -> interactive shell as ubuntu
#        scripts/ssh.sh "command"  -> run a command
set -euo pipefail
. "$(dirname "$0")/common.sh"
load_state
# shellcheck disable=SC2046
exec ssh $(ssh_opts) "ubuntu@${EIP}" "$@"
