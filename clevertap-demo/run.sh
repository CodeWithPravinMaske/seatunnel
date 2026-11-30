#!/bin/bash
# Try the CleverTap source without a CleverTap account.
#   SEATUNNEL_HOME=/path/to/apache-seatunnel-<version> ./run.sh          # good credentials, prints 3 rows
#   SEATUNNEL_HOME=/path/to/apache-seatunnel-<version> ./run.sh --bad    # wrong passcode, shows the 401 error
# Needs: python3, and Java 8/11/17 on PATH (newer Java versions break the engine).
set -e
: "${SEATUNNEL_HOME:?set SEATUNNEL_HOME to an unpacked SeaTunnel distribution that contains connector-http-clevertap}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONF="$HERE/clevertap_demo.conf"
if [ "$1" = "--bad" ]; then CONF="$(mktemp).conf"; sed 's/TEST-PASSCODE/WRONG-PASSCODE/' "$HERE/clevertap_demo.conf" > "$CONF"; fi
python3 "$HERE/mock_clevertap.py" 2> "$HERE/mock.log" &
MOCK=$!
trap 'kill $MOCK 2>/dev/null' EXIT
sleep 1
cd "$SEATUNNEL_HOME" && ./bin/seatunnel.sh --config "$CONF" -m local 2>&1 | grep -E "SeaTunnelRow#|Total (Read|Write|Failed)|CleverTap .*failed" || true
echo "--- what the mock CleverTap server received:"
cat "$HERE/mock.log"
