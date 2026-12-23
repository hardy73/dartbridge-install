#!/usr/bin/env bash
# Installiert DartBridge in einem frischen Container mit laufendem systemd: linux-test.sh <Image>
set -euo pipefail
IMG="$1"
cat > /tmp/Dockerfile <<D
FROM $IMG
RUN if command -v apt-get; then apt-get update && apt-get install -y systemd systemd-sysv dbus sudo curl ca-certificates; \
 elif command -v dnf; then dnf install -y systemd sudo curl; \
 elif command -v pacman; then pacman -Syu --noconfirm systemd sudo curl; \
 else zypper --non-interactive install systemd dbus-1 sudo curl shadow gawk; fi
RUN useradd -m dirk && mkdir -p /etc/sudoers.d && echo 'dirk ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/dirk
CMD ["/usr/lib/systemd/systemd"]
D
docker build -q -t dbtest - < /tmp/Dockerfile
docker run -d --name dbtest --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /tmp:exec -v "$PWD:/repo:ro" dbtest
sleep 5
u() { docker exec -u dirk -e HOME=/home/dirk -e DB_RAW_BASE=file:///repo -w /home/dirk dbtest bash -c "$1"; }
trap 'docker exec dbtest journalctl -u dartbridge --no-pager | tail -40' ERR
u 'cat /repo/install.sh | bash'
u 'for i in $(seq 1 30); do curl -fs http://127.0.0.1:3190/api/status >/dev/null && break; sleep 1; done; curl -fs http://127.0.0.1:3190/api/status | head -c 200; echo; systemctl is-enabled dartbridge; systemctl is-active dartbridge'
u '~/dartbridge/.venv/bin/python -c "import aiohttp, bleak, bless"'
u 'echo 1 > ~/dartbridge/probe; cat /repo/install.sh | bash >/dev/null; [ -f ~/dartbridge/probe ]'; echo "ok: erneute Installation"
u 'cat /repo/install.sh | bash -s -- --uninstall; [ ! -e ~/dartbridge ] && ! systemctl is-active dartbridge'; echo "ok: entfernt"
