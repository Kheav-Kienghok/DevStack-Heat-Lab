#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/common.sh"
load_state

echo ">> Terminating $INSTANCE"
aws ec2 terminate-instances --instance-ids "$INSTANCE" >/dev/null || true
aws ec2 wait instance-terminated --instance-ids "$INSTANCE" || true

echo ">> Releasing Elastic IP $EIP"
aws ec2 release-address --allocation-id "$ALLOC" || true

echo ">> Deleting security group $SG"
for i in 1 2 3 4 5 6; do
  aws ec2 delete-security-group --group-id "$SG" 2>/dev/null && break
  sleep 10
done

echo ">> Deleting key pair $KEY_NAME"
aws ec2 delete-key-pair --key-name "$KEY_NAME" || true
rm -f "$KEY_FILE" "$STATE" "$ROOT/.userdata.sh"
echo "Done."
