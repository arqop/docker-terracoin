FROM debian:trixie-slim AS fetch
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl tar  && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp/dist
RUN curl -fSL https://terracoin.io/bin/terracoin-core-0.12.2.5/terracoin-0.12.2-x86_64-linux-gnu.tar.gz -o archive.tar.gz && echo "a983cb9ca990b77566017fbccfaf70b42cf8947a6f82f247bace19a332ce18e3  archive.tar.gz" | sha256sum -c - && mkdir -p /out /tmp/bin && tar -xf archive.tar.gz -C /out && install -m 0755 $(find /out -type f -name terracoind | head -n1) /tmp/bin/terracoind && install -m 0755 $(find /out -type f -name terracoin-cli | head -n1) /tmp/bin/terracoin-cli

FROM debian:bullseye-slim
RUN printf "deb http://archive.debian.org/debian bullseye main\n" > /etc/apt/sources.list && printf "Acquire::Check-Valid-Until false;\n" > /etc/apt/apt.conf.d/99no-check-valid && apt-get update && apt-get install -y --no-install-recommends ca-certificates curl libboost-chrono1.74.0 libboost-filesystem1.74.0 libboost-program-options1.74.0 libboost-system1.74.0 libboost-thread1.74.0 libdb5.3++ libevent-2.1-7 libssl1.1 && rm -rf /var/lib/apt/lists/*
RUN groupadd --gid 10001 terracoin && useradd --uid 10001 --gid 10001 --create-home --home-dir /home/terracoin --shell /usr/sbin/nologin terracoin && mkdir -p /home/terracoin/.terracoincore && chown -R 10001:10001 /home/terracoin
COPY --from=fetch /tmp/bin/terracoind /usr/local/bin/terracoind
COPY --from=fetch /tmp/bin/terracoin-cli /usr/local/bin/terracoin-cli
COPY licenses/upstream-COPYING /usr/share/doc/terracoin/upstream-COPYING
ENV HOME=/home/terracoin
WORKDIR /home/terracoin
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
USER 10001:10001
VOLUME ["/home/terracoin/.terracoincore"]
EXPOSE 13333
HEALTHCHECK --interval=5m --timeout=10s --start-period=2m --retries=3 CMD terracoin-cli -datadir=/home/terracoin/.terracoincore getblockcount >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["-datadir=/home/terracoin/.terracoincore", "-conf=/home/terracoin/.terracoincore/terracoin.conf", "-printtoconsole"]
