#!/usr/bin/env bash
# Re-open SSH for your current public IP (use after your IP changes).
set -euo pipefail
. "$(dirname "$0")/common.sh"
load_state
MYIP=$(curl -s https://checkip.amazonaws.com | tr -d '[:space:]')
aws ec2 authorize-security-group-ingress --group-id "$SG" \
  --protocol tcp --port 22 --cidr "${MYIP}/32" && echo "Allowed ${MYIP}/32"
