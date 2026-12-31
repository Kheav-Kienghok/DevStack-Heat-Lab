#!/usr/bin/env bash
# Shared helpers. Source this file, do not run it.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$ROOT/.env" ]; then set -a; . "$ROOT/.env"; set +a; fi

: "${AWS_REGION:=us-east-1}"
: "${INSTANCE_TYPE:=m5.xlarge}"
: "${VOLUME_SIZE:=60}"
: "${NAME:=devstack-heat}"
: "${KEY_NAME:=devstack-key}"
: "${SG_NAME:=devstack-sg}"
: "${ADMIN_PASSWORD:=secret}"
: "${DEVSTACK_BRANCH:=master}"
export AWS_REGION AWS_DEFAULT_REGION="$AWS_REGION"

STATE="$ROOT/.state"
KEY_FILE="$ROOT/${KEY_NAME}.pem"

die()     { echo "ERROR: $*" >&2; exit 1; }
require() { command -v "$1" >/dev/null 2>&1 || die "$1 is required"; }
load_state() { [ -f "$STATE" ] || die "no .state file - run 'make up' first"; . "$STATE"; }
ssh_opts() { echo "-i $KEY_FILE -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"; }
