#!/usr/bin/env bash
# Copy ./heat to the DevStack VM and run the end-to-end test there.
set -euo pipefail
. "$(dirname "$0")/common.sh"
load_state
OPTS=$(ssh_opts)
# shellcheck disable=SC2086
ssh $OPTS "ubuntu@${EIP}" "rm -rf /tmp/heat"
# shellcheck disable=SC2086
scp $OPTS -r "$ROOT/heat" "ubuntu@${EIP}:/tmp/heat"
# shellcheck disable=SC2086
ssh $OPTS "ubuntu@${EIP}" "chmod -R a+rX /tmp/heat && sudo -u stack -i bash /tmp/heat/test.sh"
