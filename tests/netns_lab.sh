#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

NS=db-isolated

cleanup() {
  sudo ip netns delete "$NS" 2>/dev/null || true
  sudo ip link delete veth-host 2>/dev/null || true
}
trap cleanup EXIT
cleanup

sudo ip netns add "$NS"
sudo ip link add veth-host type veth peer name veth-db
sudo ip link set veth-db netns "$NS"

sudo ip addr add 10.200.1.1/24 dev veth-host
sudo ip link set veth-host up
sudo ip netns exec "$NS" ip addr add 10.200.1.2/24 dev veth-db
sudo ip netns exec "$NS" ip link set veth-db up
sudo ip netns exec "$NS" ip link set lo up

echo "[TEST] Ping dari namespace ke host (10.200.1.1)"
sudo ip netns exec "$NS" ping -c 2 10.200.1.1

echo "[TEST] Namespace tidak melihat port milik host"
if sudo ip netns exec "$NS" ss -ltn | grep -qE ':(80|3306|8000) '; then
  echo "[FAIL] Namespace masih melihat port host!" >&2
  exit 1
fi
echo "[PASS] Stack jaringan namespace terisolasi dari host."

echo "[TEST] Nginx (0.0.0.0:80) terjangkau dari namespace lewat veth"
sudo ip netns exec "$NS" curl -s -m 3 -o /dev/null -w "HTTP %{http_code}\n" http://10.200.1.1/

echo "[TEST] MariaDB (127.0.0.1:3306) tidak terjangkau dari namespace"
if sudo ip netns exec "$NS" timeout 3 bash -c 'echo > /dev/tcp/10.200.1.1/3306' 2>/dev/null; then
  echo "[FAIL] Database terjangkau dari luar loopback!" >&2
  exit 1
fi
echo "[PASS] Database terisolasi dari segmen veth."
