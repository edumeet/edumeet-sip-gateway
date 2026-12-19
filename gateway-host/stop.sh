#!/bin/bash
# Stops the gateways (ExecStop of edumeet-sip-gateway.service). While start.sh still starts gateways
# (MAINPID is set), its processes are killed first: SIPMediaGW.sh ignores SIGTERM and would start one
# more gateway after stop_all_gateways.bash, whose watcher then keeps the stop waiting for
# TimeoutStopSec.

: "${SIPMEDIAGW_DIR:?}"

if [ -n "${MAINPID:-}" ]; then
    kill -KILL -- "-$MAINPID" 2>/dev/null
fi
/bin/bash "$SIPMEDIAGW_DIR/deploy/services/stop_all_gateways.bash"
exit 0
