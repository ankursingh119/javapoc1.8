# Assess trial for SBJ17-23 (scratch, never for merge): an HBase 2.5 server from the Apache release, laid out as the
# old image was (/hbase, /entrypoint.sh) so docker/local/start-hbase.sh and the scripts that docker exec
# /hbase/bin/hbase stay unchanged.
FROM eclipse-temurin:11-jre-jammy
ARG HBASE_VERSION=2.5.10
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates procps \
 && curl -fsSL "https://archive.apache.org/dist/hbase/${HBASE_VERSION}/hbase-${HBASE_VERSION}-bin.tar.gz" -o /tmp/h.tgz \
 && tar -xzf /tmp/h.tgz -C / && ln -s /hbase-${HBASE_VERSION} /hbase && rm /tmp/h.tgz \
 && apt-get purge -y curl && rm -rf /var/lib/apt/lists/*
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh
EXPOSE 2181 16000 16010 16020
ENTRYPOINT ["bash", "/entrypoint.sh"]
