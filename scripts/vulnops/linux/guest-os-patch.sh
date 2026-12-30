#!/bin/bash

set -euo pipefail

MODE="${1:-manual}"
MAINTENANCE_WINDOW="${MAINTENANCE_DAY:-}${MAINTENANCE_HOUR:-}"

case "$MODE" in
    manual|scheduled) ;;
    *) exit 1 ;;
esac

if [[ "$MODE" == "scheduled" && "$(date +%u%H)" != "$MAINTENANCE_WINDOW" ]]; then
    echo "Outside maintenance window. Exiting."
    exit 1
fi

exec 9>/run/lock/guest-os-patch.lock
flock -n 9 || exit 1

export DEBIAN_FRONTEND=noninteractive

echo "=== Starting maintenance: $(date -Is) ==="

apt-get update --error-on=any

apt-get \
    -o DPkg::Lock::Timeout=300 \
    -o Dpkg::Options::="--force-confold" \
    upgrade -y --with-new-pkgs

apt-get check

echo "=== Package maintenance completed ==="

if [[ -f /run/reboot-required ]]; then
    echo "Reboot required."

    if [[ "$MODE" == "scheduled" && "$(date +%u%H)" == "$MAINTENANCE_WINDOW" ]]; then
        echo "Rebooting system."
        systemctl --no-block reboot
    else
        echo "Automatic reboot deferred."
    fi
else
    echo "No reboot required."
fi
