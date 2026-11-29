#!/usr/bin/env bash
# Assess SBJ17-23 side-by-side: one build of main 22d6f06 (JDK 17, as main's job runs it) against two HBase servers,
# old = harisekhon/hbase:2.1 (2.1.3, today's) and new = the trial HBase 2.5.10 image (trial/hbase), same inputs.
# Like the pipeline: HBase publishes 2181, 16000, 16020 on the (VM) host; the client runs on the host network with
# host.docker.internal = 127.0.0.1 (ci.yml line 49).
#   bash sbs.sh build | hbase SIDE | run SIDE ENVNAME "JAVA_TOOL_OPTIONS" TZ | scan SIDE | mvntest SIDE | stop SIDE
set -u
V=$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd)
export MSYS_NO_PATHCONV=1
IMG=maven:3.9.9-eclipse-temurin-17
HB_old=harisekhon/hbase:2.1
HB_new=sbj17-23-trial-hbase:2.5.10
C=$V/code
case "$1" in
build)
  docker run --rm -v "$C:/work" -v sbj17-23-m2:/root/.m2 -w /work $IMG bash -c \
    'mvn -B -q -ntp -DskipTests install && mvn -B -q -ntp -DskipTests package dependency:build-classpath -Dmdep.outputFile=target/local-classpath.txt && echo BUILT' > "$V/build.log" 2>&1
  tail -1 "$V/build.log" ;;
hbase)
  s=$2; img=HB_$s; n=sbj17-23-hbase-$s
  docker rm -f $n >/dev/null 2>&1
  site=$C/docker/local/hbase-server-site.xml; [ $s = new ] && site=$V/../trial/hbase-server-site.xml
  docker rm -f sbj17-23-hbase-old sbj17-23-hbase-new >/dev/null 2>&1   # one at a time: they publish the same ports
  docker run -d --name $n --entrypoint sh -p 2181:2181 -p 16000:16000 -p 16020:16020 \
    -v "$site:/tmp/site.xml:ro" \
    -v "$C/docker/local/start-hbase.sh:/tmp/start-hbase.sh:ro" \
    "${!img}" /tmp/start-hbase.sh > /dev/null
  for i in $(seq 1 60); do
    st=$(echo status | docker exec -i $n /hbase/bin/hbase shell -n 2>/dev/null | grep -E 'active master' || true)
    case "$st" in *"1 servers"*|*"1 live servers"*) echo "HBASE_UP $s after $((i*5))s: $st"; \
      docker exec $n /hbase/bin/hbase version 2>/dev/null | head -1; exit 0;; esac
    sleep 5
  done; echo HBASE_TIMEOUT $s; docker logs --tail 40 $n ;;
run)  # run SIDE ENVNAME JTO TZ YEAR
  s=$2; e=$3; jto=$4; tz=$5; y=$6; n=sbj17-23-hbase-$s
  rm -rf "$V/work-$s"; mkdir -p "$V/work-$s" "$V/out"
  cp -r "$C/." "$V/work-$s/"
  for f in "$V"/inputs/*.csv; do cp "$f" "$V/work-$s/sample-data/"; done
  docker run --rm --network host --add-host host.docker.internal:127.0.0.1 -e SPARK_LOCAL_IP=127.0.0.1 -v "$V/work-$s:/work" -v "$V/out:/out" -v "$V/drive.sh:/drive.sh:ro" \
    -v sbj17-23-m2:/root/.m2 -e REFERENCE_PORT=18081 -e TZ="$tz" -e JAVA_TOOL_OPTIONS="$jto" $IMG \
    bash /drive.sh "/out/$s-$e" "$y" > "$V/out/$s-$e.console" 2>&1
  grep -c '^capture: .* -> ' "$V/out/$s-$e.console" ;;
scan)
  s=$2
  echo "scan 'sales_agg'" | docker exec -i sbj17-23-hbase-$s /hbase/bin/hbase shell -n > "$V/out/$s-sales_agg-scan.txt" 2>&1
  grep -c 'column=' "$V/out/$s-sales_agg-scan.txt" ;;
mvntest)  # the project's own test command against SIDE's server (fresh server expected)
  s=$2; n=sbj17-23-hbase-$s
  rm -rf "$V/test-$s"; mkdir -p "$V/test-$s" "$V/out"; cp -r "$C/." "$V/test-$s/"
  # SPARK_LOCAL_IP: on the VM's host network the container's hostname does not resolve for Spark's driver. The build
  # runs in the container's own file system (a copy of the mount), because JaCoCo's report hit EOF on the Windows mount.
  docker run --rm --network host --add-host host.docker.internal:127.0.0.1 -e SPARK_LOCAL_IP=127.0.0.1 -v "$V/test-$s:/src:ro" -v sbj17-23-m2:/root/.m2 $IMG \
    bash -c 'cp -r /src /work && cd /work && mvn -B -ntp clean install -DskipTests -q && mvn -B -ntp test -fae; rc=$?; mkdir -p /src-out 2>/dev/null; exit $rc' > "$V/out/mvntest-$s.log" 2>&1
  grep -E 'Tests run:.*Fail' "$V/out/mvntest-$s.log" | grep -v ' -- in ' | tail -4; grep -E 'BUILD (SUCCESS|FAILURE)' "$V/out/mvntest-$s.log" ;;
stop) docker rm -f sbj17-23-hbase-$2 >/dev/null; echo stopped ;;
esac
