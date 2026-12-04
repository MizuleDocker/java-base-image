# syntax=docker/dockerfile:1

# Skullians' native-leak-profiling performance image: Azul Zulu + mimalloc, with the panel entrypoint
# (/entrypoint.sh) and the `container` user. Bump BASE_TAG to move every downstream image at once.
ARG BASE_TAG=java_perf_26_zulu
FROM ghcr.io/skullians/native-leak-profiling:${BASE_TAG}

LABEL org.opencontainers.image.title="java-base-image" \
      org.opencontainers.image.description="Zulu Java with the mimalloc allocator, for Calagopus/Pterodactyl and as a base image" \
      org.opencontainers.image.source="https://github.com/MizuleDocker/java-base-image" \
      org.opencontainers.image.licenses="MIT"

USER root

# rsync, curl and the ssh client are what the upstream image lacks: child images sync their baked-in files with
# rsync, download assets on start, and use ssh for git and rsync over ssh. The apt cache mounts keep this layer cheap to rebuild.
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    rm -f /etc/apt/apt.conf.d/docker-clean && \
    apt-get update && \
    apt-get install -y --no-install-recommends rsync curl openssh-client

COPY --link --chmod=755 scripts/replace-env.sh /usr/local/bin/replace-env
COPY --link --chmod=755 scripts/entrypoint.sh /mizule-entrypoint.sh

USER container
WORKDIR /home/container

# Runs replace-env over REPLACE_FILES, then the upstream /entrypoint.sh.
CMD ["/bin/bash", "/mizule-entrypoint.sh"]
