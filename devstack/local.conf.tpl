[[local|localrc]]
LIBVIRT_TYPE=kvm
ADMIN_PASSWORD=__ADMIN_PASSWORD__
DATABASE_PASSWORD=$ADMIN_PASSWORD
RABBIT_PASSWORD=$ADMIN_PASSWORD
SERVICE_PASSWORD=$ADMIN_PASSWORD

HOST_IP=__HOST_IP__

# No nested virtualization on m5.xlarge -> software emulation

# Heat (orchestration)
enable_plugin heat https://opendev.org/openstack/heat
enable_service horizon
enable_plugin heat-dashboard https://opendev.org/openstack/heat-dashboard
enable_service h-eng h-api h-api-cfn h-api-cw

# Skip what we do not need
disable_service tempest c-api c-sch c-vol

# Ubuntu cloud image (cloud-init installs nginx)
IMAGE_URLS+=",https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"

LOGFILE=$DEST/logs/stack.sh.log
