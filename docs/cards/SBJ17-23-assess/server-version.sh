#!/usr/bin/env bash
# The version line SBJ17-14's hbase_server_version() parses (scripts/hbase2/acceptance/lib.sh), from container $1.
export MSYS_NO_PATHCONV=1
echo "status 'detailed'" | docker exec -i "$1" /hbase/bin/hbase shell -n 2>/dev/null \
  | tr -d '\r' | sed -nE 's/^version ([0-9][0-9.]*).*/\1/p' | head -1
