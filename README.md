# DevStack Heat AWS

One AWS VM running DevStack, used to test a Heat template that creates an **nginx** server
on an **existing subnet and security group**.

## Requirements

- AWS CLI, recent enough to support `NestedVirtualization` (2.44.11 works, 2.22.33 does not)
- `curl`, `base64`, `ssh`, `scp`, `make`
- AWS access to EC2, SSM and Elastic IPs in `us-east-1`

## Quick start

```bash
make init       # create .env (set INSTANCE_TYPE=m8i.xlarge)
make up         # create the VM and install DevStack
make status     # wait for READY
make test       # deploy the Heat stack and check nginx
make destroy    # delete everything
```

Other commands: `make logs`, `make ssh`, `make allow-ip` (your IP changed).

## Open the web pages

Open a tunnel from your laptop and keep it running:

```bash
. ./.state
ssh -i devstack-key.pem -L 8080:localhost:80 -L 6080:localhost:6080 -L 8081:<FLOATING_IP>:80 ubuntu@$EIP
```

Use the floating IP printed by `make test`.

| Page | Address |
|---|---|
| Dashboard (Horizon) | http://localhost:8080/dashboard |
| nginx test page | http://localhost:8081 |

Log in as `admin` with `ADMIN_PASSWORD` from `.env`, domain `Default`.
Stacks are under **Project → Orchestration → Stacks**.

## Key settings

| Setting | Where | Why |
|---|---|---|
| `INSTANCE_TYPE=m8i.xlarge` | `.env` | Supports nested virtualization |
| `--cpu-options "NestedVirtualization=enabled"` | `scripts/launch.sh` | Turns it on |
| `LIBVIRT_TYPE=kvm` | `devstack/local.conf.tpl` | Guests boot faster |
| `horizon`, `heat-dashboard` enabled | `devstack/local.conf.tpl` | Web UI with Stacks menu |
| DNS `8.8.8.8` on `private-subnet` | `heat/test.sh` | Lets the guest run `apt` |

## Troubleshooting

| Problem | Fix |
|---|---|
| `Unknown parameter ... NestedVirtualization` | Upgrade the AWS CLI |
| Key pair or security group already exists | Delete `devstack-key` and `devstack-sg`, and remove `devstack-key.pem` |
| `_DEVSTACK_FUNCTIONS: unbound variable` | Put `set +u` before sourcing `openrc`, `set -u` after |
| `Temporary failure resolving` in guest log | Check the subnet DNS, then NAT on the VM |
| Dashboard does not open | Check the tunnel, then `systemctl status apache2` on the VM |

Guest log (on the VM, as `stack`, after sourcing `openrc`):

```bash
openstack console log show web-nginx
```

## Notes

- Floating IPs (`172.24.4.x`) only work inside the VM, so you need the tunnel.
- Only port 22 is open, and only to your IP.
- After a VM reboot, DevStack does not restart by itself.
- Cost is about $0.21/hour plus disk and Elastic IP. Run `make destroy` when done.
