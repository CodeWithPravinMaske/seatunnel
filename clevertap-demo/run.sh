#!/bin/bash
# Try the CleverTap source without a CleverTap account.
#   SEATUNNEL_HOME=/path/to/apache-seatunnel-<version> ./run.sh                # batch, good credentials: 3 rows
#   SEATUNNEL_HOME=... ./run.sh --bad                                           # wrong passcode: the 401 error
#   SEATUNNEL_HOME=... ./run.sh --stream [seconds]                              # streaming/polling for ~35 s
# Needs: python3, and Java 8/11/17 on PATH (newer Java versions break the engine).
set -e
: "${SEATUNNEL_HOME:?set SEATUNNEL_HOME to an unpacked SeaTunnel distribution that contains connector-http-clevertap}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONF="$HERE/clevertap_demo.conf"
FILTER="SeaTunnelRow#|Total (Read|Write|Failed)|CleverTap .*failed"
if [ "$1" = "--bad" ]; then CONF="$(mktemp).conf"; sed 's/TEST-PASSCODE/WRONG-PASSCODE/' "$HERE/clevertap_demo.conf" > "$CONF"; fi
python3 "$HERE/mock_clevertap.py" 2> "$HERE/mock.log" &
MOCK=$!
trap 'kill $MOCK 2>/dev/null' EXIT
sleep 1
if [ "$1" = "--stream" ]; then
  CONF="$HERE/clevertap_stream.conf"
  (cd "$SEATUNNEL_HOME" && ./bin/seatunnel.sh --config "$CONF" -m local > "$HERE/stream.log" 2>&1) &
  sleep "${2:-35}"
  pkill -f "$CONF" || true
  sleep 2
  echo "--- rows emitted (each record once; u4 appears later, when the mock adds a new event):"
  grep -E "SeaTunnelRow#" "$HERE/stream.log" || true
else
  cd "$SEATUNNEL_HOME" && ./bin/seatunnel.sh --config "$CONF" -m local 2>&1 | grep -E "$FILTER" || true
fi
echo "--- what the mock CleverTap server received:"
cat "$HERE/mock.log"
