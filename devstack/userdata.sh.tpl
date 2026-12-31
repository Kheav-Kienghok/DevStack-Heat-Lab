#!/bin/bash
set -ex
useradd -s /bin/bash -d /opt/stack -m stack || true
chmod +x /opt/stack
echo "stack ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/stack

HOST_IP=$(hostname -I | awk '{print $1}')
echo '__LOCAL_CONF_B64__' | base64 -d | sed "s|__HOST_IP__|${HOST_IP}|g" > /opt/stack/local.conf.final
chown stack:stack /opt/stack/local.conf.final

sudo -u stack -i bash <<'INNER'
set -ex
git clone https://opendev.org/openstack/devstack
cd devstack
if [ "__BRANCH__" != "master" ]; then git checkout "__BRANCH__"; fi
cp /opt/stack/local.conf.final local.conf
./stack.sh
INNER
