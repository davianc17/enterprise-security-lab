#!/usr/bin/env bash
set -u

if [[ $# != 2 || ( $1 != LINUX-01 && $1 != SIEM-01 ) || ! $2 =~ ^[[:alnum:]_.:-]+$ ]]; then
    echo "Usage: bash $0 {LINUX-01|SIEM-01} CORPLAB_INTERFACE" >&2
    exit 2
fi
role=$1
interface=$2

# An array preserves multiline command output as a single field.
records=()
failed=0
record() {
    records+=("$1" "$2" "$3" "$4")
    case $2 in FAIL|ERROR) failed=1 ;; esac
}

check_service() {
    local service=$1 observed state
    observed=$(systemctl is-active "$service" 2>&1)
    case $? in
        0) state=PASS ;;
        3|4) state=FAIL ;;
        *) state=ERROR ;;
    esac
    record "$service" "$state" 'active' "$observed"
}

observed_host=$(hostname -s 2>&1)
if [[ $? != 0 ]]; then
    record host ERROR "$role" "$observed_host"
elif [[ ${observed_host^^} != "$role" ]]; then
    record host FAIL "$role" "$observed_host"
else
    record host PASS "$role" "$observed_host"
    if [[ $role == LINUX-01 ]]; then
        expected_ip=192.168.50.30/24
    else
        expected_ip=192.168.50.40/24
    fi

    if addresses=$(ip -o -4 addr show dev "$interface" 2>&1); then
        if awk -v expected="$expected_ip" '$4 == expected { found=1 } END { exit !found }' <<< "$addresses"; then
            record corplab-address PASS "$expected_ip on $interface" "$addresses"
        else
            record corplab-address FAIL "$expected_ip on $interface" "$addresses"
        fi
    else
        record corplab-address ERROR "$expected_ip on $interface" "$addresses"
    fi

    if routes4=$(ip -4 route show table all default 2>&1) && routes6=$(ip -6 route show table all default 2>&1); then
        if [[ $role == LINUX-01 ]]; then
            expected_route='No IPv4 or IPv6 default route'
            if [[ -z $routes4 && -z $routes6 ]]; then route_state=PASS; else route_state=FAIL; fi
        else
            expected_route='IPv4 default route present; no IPv4 or IPv6 default via CorpLab'
            if [[ -n $routes4 ]] && ! awk -v iface="$interface" '
                { for (i=1; i<NF; i++) if ($i == "dev" && $(i+1) == iface) found=1 }
                END { exit !found }
            ' <<< "$routes4"$'\n'"$routes6"; then
                route_state=PASS
            else
                route_state=FAIL
            fi
        fi
        record default-route "$route_state" "$expected_route" "$routes4"$'\n'"$routes6"
    else
        record default-route ERROR 'Read IPv4 and IPv6 default routes' "${routes4:-} ${routes6:-}"
    fi

    if sync=$(timedatectl show --property=NTPSynchronized --value 2>&1); then
        if [[ $sync == yes ]]; then sync_state=PASS; else sync_state=FAIL; fi
        record clock-sync "$sync_state" 'NTPSynchronized=yes; time source and offset checked separately' "$sync"
    else
        record clock-sync ERROR 'Readable system clock sync state' "$sync"
    fi

    if [[ $role == LINUX-01 ]]; then
        if listeners=$(ss -H -ltn 'sport = :22' 2>&1); then
            if [[ -n $listeners ]]; then ssh_state=PASS; else ssh_state=FAIL; fi
            record ssh-listener "$ssh_state" 'TCP 22 listening; socket activation supported' "$listeners"
        else
            record ssh-listener ERROR 'TCP 22 listening' "$listeners"
        fi
        check_service wazuh-agent
    else
        for service in wazuh-manager wazuh-indexer wazuh-dashboard; do
            check_service "$service"
        done

        for key in net.ipv4.ip_forward net.ipv6.conf.all.forwarding "net/ipv6/conf/$interface/forwarding"; do
            if value=$(sysctl -n "$key" 2>&1); then
                if [[ $value == 0 ]]; then forward_state=PASS; else forward_state=FAIL; fi
                record "$key" "$forward_state" '0' "$value"
            else
                record "$key" ERROR '0' "$value"
            fi
        done

        if listeners=$(ss -H -ltn '( sport = :443 or sport = :9200 or sport = :55000 )' 2>&1); then
            record listeners SKIP 'Operator compares candidate listeners with intended interface and firewall scope' "$listeners"
        else
            record listeners ERROR 'Readable HTTPS and API listener inventory' "$listeners"
        fi
    fi
fi

python3 - "$role" "$observed_host" "${records[@]}" <<'PYTHON'
import json
import sys
from datetime import datetime, timezone

role, host, *fields = sys.argv[1:]
checks = [
    dict(zip(("id", "status", "expected", "observed"), fields[i:i + 4]))
    for i in range(0, len(fields), 4)
]
print(json.dumps({
    "timestampUtc": datetime.now(timezone.utc).isoformat(),
    "host": host,
    "role": role,
    "checks": checks,
}, indent=2))
PYTHON
if [[ $? != 0 ]]; then exit 2; fi
exit "$failed"
