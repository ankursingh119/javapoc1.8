#!/usr/bin/env bash
# Verify SBJ17-17 side-by-side: main 50a119c (built and run on JDK 8, as main's required job does) against the
# PR head 1ef4c16 (built and run on JDK 17), same inputs, same HBase, over an environment axis.
#   bash sbs.sh build|hbase|run|scan
set -u
V=$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd)
export MSYS_NO_PATHCONV=1
IMG_old=maven:3.9.9-eclipse-temurin-8
IMG_new=maven:3.9.9-eclipse-temurin-17
HB=sbj17-17-hbase
case "$1" in
build)
  for v in old new; do
    img=IMG_$v
    docker run --rm -v "$V/$v:/work" -v sbj17-17-m2-$v:/root/.m2 -w /work "${!img}" bash -c \
      'mvn -B -q -ntp -DskipTests install && mvn -B -q -ntp -DskipTests package dependency:build-classpath -Dmdep.outputFile=target/local-classpath.txt && echo BUILT' > "$V/build-$v.log" 2>&1
    tail -1 "$V/build-$v.log"
  done ;;
hbase)
  docker rm -f $HB >/dev/null 2>&1
  docker run -d --name $HB --entrypoint sh \
    -v "$V/new/docker/local/hbase-server-site.xml:/tmp/site.xml:ro" \
    -v "$V/new/docker/local/start-hbase.sh:/tmp/start-hbase.sh:ro" \
    harisekhon/hbase:2.1 /tmp/start-hbase.sh
  for i in $(seq 1 60); do
    docker exec $HB sh -c 'echo "list" | hbase shell -n 2>/dev/null | grep -q TABLE' && { echo HBASE_UP; exit 0; }
    sleep 5
  done; echo HBASE_TIMEOUT ;;
run)  # run VERSION ENVNAME YEAR "JAVA_TOOL_OPTIONS" TZ
  v=$2; e=$3; y=$4; jto=$5; tz=$6; img=IMG_$v
  for f in "$V"/inputs/*.csv; do cp "$f" "$V/$v/sample-data/"; done
  mkdir -p "$V/out"
  docker run --rm --network container:$HB -v "$V/$v:/work" -v "$V/out:/out" -v "$V/drive.sh:/drive.sh:ro" \
    -v sbj17-17-m2-$v:/root/.m2 -e REFERENCE_PORT=$([ $v = old ] && echo 18081 || echo 18082) -e TZ="$tz" -e JAVA_TOOL_OPTIONS="$jto" "${!img}" \
    bash /drive.sh "/out/$v-$e" "$y" > "$V/out/$v-$e.console" 2>&1
  grep -c '^capture: .* -> ' "$V/out/$v-$e.console" ;;
scan)
  echo "scan 'sales_agg'" | docker exec -i $HB hbase shell -n > "$V/out/sales_agg-scan.txt" 2>&1
  grep -c 'column=' "$V/out/sales_agg-scan.txt" ;;
esac
