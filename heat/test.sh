#!/usr/bin/env bash
# Runs ON the DevStack VM as the 'stack' user (make test does this for you).
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
set +u; source /opt/stack/devstack/openrc admin admin; set -u
openstack subnet set --no-dns-nameservers --dns-nameserver 8.8.8.8 private-subnet
openstack subnet set --no-dns-nameservers --dns-nameserver 8.8.8.8 private-subnet

STACK=nginx-stack
SG_NAME=existing-web-sg
KEY=heat-test
IMAGE=noble-server-cloudimg-amd64

echo ">> Preparing an 'existing' security group: $SG_NAME (22, 80)"
openstack security group show "$SG_NAME" >/dev/null 2>&1 || openstack security group create "$SG_NAME" --description "existing SG for Heat test" >/dev/null
SG_ID=$(openstack security group show "$SG_NAME" -f value -c id)
openstack security group rule create --proto tcp --dst-port 22 "$SG_ID" >/dev/null 2>&1 || true
openstack security group rule create --proto tcp --dst-port 80 "$SG_ID" >/dev/null 2>&1 || true

echo ">> Keypair: $KEY"
[ -f ~/.ssh/$KEY ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/$KEY
openstack keypair show "$KEY" >/dev/null 2>&1 || openstack keypair create --public-key ~/.ssh/$KEY.pub "$KEY" >/dev/null

echo ">> Existing network and subnet"
NET_ID=$(openstack network show private -f value -c id)
SUBNET_ID=$(openstack subnet show private-subnet -f value -c id)

echo ">> Image check"
openstack image show "$IMAGE" >/dev/null || { echo "Image $IMAGE not found:"; openstack image list; exit 1; }

if openstack stack show "$STACK" >/dev/null 2>&1; then
  echo ">> Deleting previous stack"
  openstack stack delete -y --wait "$STACK"
fi

echo ">> Creating stack $STACK"
openstack stack create --wait -t nginx-stack.yaml \
  --parameter image="$IMAGE" \
  --parameter flavor=m1.small \
  --parameter key_name="$KEY" \
  --parameter network_id="$NET_ID" \
  --parameter subnet_id="$SUBNET_ID" \
  --parameter security_group="$SG_NAME" \
  --parameter floating_network=public \
  "$STACK"

openstack stack output show "$STACK" --all
FIP=$(openstack stack output show "$STACK" floating_ip -f value -c output_value)

echo ">> Waiting for nginx on http://$FIP (QEMU boot + apt install can take several minutes)"
for i in $(seq 1 60); do
  if curl -fsS --max-time 5 "http://$FIP" 2>/dev/null; then
    echo; echo "SUCCESS: nginx is serving on $FIP"
    exit 0
  fi
  sleep 10
done

echo "FAILED: no response from $FIP after 10 minutes"
echo "Console log:  openstack console log show web-nginx | tail -50"
exit 1
