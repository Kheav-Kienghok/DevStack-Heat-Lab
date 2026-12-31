#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/common.sh"
require aws; require curl; require base64
[ -f "$STATE" ] && die ".state exists - run 'make destroy' first"

MYIP=$(curl -s https://checkip.amazonaws.com | tr -d '[:space:]')
echo ">> Region: $AWS_REGION | Type: $INSTANCE_TYPE | Your IP: $MYIP"

AMI=$(aws ssm get-parameter \
  --name /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id \
  --query Parameter.Value --output text)
echo ">> AMI: $AMI"

echo ">> Key pair: $KEY_NAME"
aws ec2 create-key-pair --key-name "$KEY_NAME" \
  --query KeyMaterial --output text > "$KEY_FILE"
chmod 400 "$KEY_FILE"

echo ">> Security group: $SG_NAME (SSH from $MYIP only)"
VPC=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' --output text)
[ "$VPC" != "None" ] || die "no default VPC in $AWS_REGION"
SG=$(aws ec2 create-security-group --group-name "$SG_NAME" \
  --description "DevStack single VM" --vpc-id "$VPC" \
  --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id "$SG" \
  --protocol tcp --port 22 --cidr "${MYIP}/32" >/dev/null

echo ">> Building user-data"
CONF_B64=$(sed "s|__ADMIN_PASSWORD__|${ADMIN_PASSWORD}|g" "$ROOT/devstack/local.conf.tpl" | base64 -w0)
sed -e "s|__LOCAL_CONF_B64__|${CONF_B64}|" \
    -e "s|__BRANCH__|${DEVSTACK_BRANCH}|g" \
    "$ROOT/devstack/userdata.sh.tpl" > "$ROOT/.userdata.sh"

echo ">> Launching instance"
INSTANCE=$(aws ec2 run-instances \
  --image-id "$AMI" --instance-type "$INSTANCE_TYPE" --cpu-options "NestedVirtualization=enabled" \
  --key-name "$KEY_NAME" --security-group-ids "$SG" \
  --block-device-mappings "DeviceName=/dev/sda1,Ebs={VolumeSize=${VOLUME_SIZE},VolumeType=gp3,DeleteOnTermination=true}" \
  --user-data "file://$ROOT/.userdata.sh" \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=${NAME}}]" \
  --query 'Instances[0].InstanceId' --output text)
aws ec2 wait instance-running --instance-ids "$INSTANCE"

echo ">> Elastic IP"
ALLOC=$(aws ec2 allocate-address --domain vpc --query AllocationId --output text)
aws ec2 associate-address --instance-id "$INSTANCE" --allocation-id "$ALLOC" >/dev/null
EIP=$(aws ec2 describe-addresses --allocation-ids "$ALLOC" \
  --query 'Addresses[0].PublicIp' --output text)

cat > "$STATE" <<STATE_EOF
INSTANCE=$INSTANCE
SG=$SG
ALLOC=$ALLOC
EIP=$EIP
STATE_EOF

echo
echo "Instance : $INSTANCE"
echo "Public IP: $EIP"
echo "DevStack is installing (30-60 min). Watch with: make logs   Check with: make status"
