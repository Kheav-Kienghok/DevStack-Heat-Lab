.PHONY: init up status logs ssh test allow-ip destroy

init:            ## create .env from the example
	@test -f .env || cp .env.example .env
	@echo ".env ready - edit it if you want different settings"

up:              ## create key, SG, m5.xlarge, Elastic IP; DevStack installs via user-data
	./scripts/launch.sh

status:          ## is DevStack finished installing?
	@./scripts/ssh.sh 'if sudo grep -q "Keystone is serving at" /var/log/cloud-init-output.log; then echo "READY: DevStack finished"; elif cloud-init status | grep -q running; then echo "Still installing..."; sudo tail -n 3 /var/log/cloud-init-output.log; else echo "FAILED: see make logs"; fi'

logs:            ## follow the install log
	./scripts/ssh.sh 'sudo tail -f /var/log/cloud-init-output.log'

ssh:             ## shell on the VM (then: sudo -u stack -i)
	./scripts/ssh.sh

test:            ## run the Heat nginx stack end to end
	./scripts/test.sh

allow-ip:        ## re-allow SSH from your current public IP
	./scripts/allow-ip.sh

destroy:         ## terminate VM, release Elastic IP, delete SG and key
	./scripts/destroy.sh
