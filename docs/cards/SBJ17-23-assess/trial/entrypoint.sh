#!/usr/bin/env bash
# ZooKeeper, master and one region server in one container, as the old image started them; logs to stdout.
set -euo pipefail
export HBASE_HOME=/hbase
mkdir -p "$HBASE_HOME/logs"
"$HBASE_HOME/bin/hbase" zookeeper > "$HBASE_HOME/logs/zookeeper.log" 2>&1 &
"$HBASE_HOME/bin/hbase-daemon.sh" start master
"$HBASE_HOME/bin/hbase-daemon.sh" start regionserver
exec tail -F "$HBASE_HOME"/logs/*.log
