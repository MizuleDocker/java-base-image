# java-base-image

Azul Zulu Java (default: 26) with Microsoft's [mimalloc](https://github.com/microsoft/mimalloc) preloaded.
The base of all MizuleDocker images, and also usable as a standalone image for Calagopus/Pterodactyl.

A thin layer on Skullians' [native-leak-profiling](https://github.com/Skullians/native-leak-profiling)
`java_perf_26_zulu` image (Azul Zulu, mimalloc, the panel entrypoint, the `container` user), adding `rsync`, `curl` and `openssh-client`.

```
ghcr.io/mizuledocker/java-base-image:latest   # main (production); also :main and :26
ghcr.io/mizuledocker/java-base-image:beta     # beta branch
ghcr.io/mizuledocker/java-base-image:staging  # staging branch
ghcr.io/mizuledocker/java-base-image:dev      # dev branch
ghcr.io/mizuledocker/java-base-image:sha-<short>
```

Rebuilt weekly to pick up upstream updates. The upstream tag is mutable, so a rebuild can change the base. The package is private: grant each consuming repo access under
the package's **Manage Actions access**, and give the panel's Docker registry credentials a `read:packages` token.

## As a base image

```dockerfile
FROM ghcr.io/mizuledocker/java-base-image:26

# Rarely-changing files first, so their layers stay cached.
COPY --link *.jar /temp/container/
COPY --link entrypoint.sh /entrypoint.sh
```

Included: everything in the upstream image (Zulu JDK, `/entrypoint.sh`, `/usr/local/lib/libmimalloc.so`, the
`container` user, `git`, `iproute2`, `numactl`, `lsof`, `sqlite3`) plus `rsync`, `curl` and `openssh-client`. A child entrypoint keeps
mimalloc by exporting `LD_PRELOAD=/usr/local/lib/libmimalloc.so`.

## Standalone

The entrypoint runs `STARTUP` (panel-style, `{{VAR}}` is expanded) in `/home/container`:

```sh
docker run --rm -e STARTUP='java -jar server.jar' -v "$PWD:/home/container" ghcr.io/mizuledocker/java-base-image:latest
```

`-Dmimalloc=false` anywhere in the command falls back to glibc malloc.

Calagopus egg: [`egg/egg-java-base-image.yml`](egg/egg-java-base-image.yml), with Production, Beta, Staging and Dev
images (the branch tags above) and Local (the upstream `java_perf_26_zulu` image directly, no registry login needed). Import it into a nest, or add this
repo as an egg repository (private, so it needs a read-only token).

## Variable replacement

Before the upstream entrypoint runs, `/mizule-entrypoint.sh` calls `replace-env` on the files in `REPLACE_FILES`
(space-separated paths or globs, relative to `/home/container`). Every `${NAME}` in them becomes the value of the
environment variable `NAME`.

- Only the exact `${NAME}` form is replaced; `$NAME` and `${sys:x}` are left alone. Values are inserted literally.
- Binary files and missing files are skipped. Files are edited in place.
- A placeholder without a variable stays and is logged (name only). `REPLACE_STRICT=true` refuses to start instead.
- Child images with their own entrypoint can call it directly: `replace-env [--strict] FILE...`.

Not covered yet: required-variable checks and writing secrets to key files.

## Layer caching

- The only layer of ours is one apt step with BuildKit cache mounts, on top of the upstream layers.
- CI uses the GitHub Actions cache (`mode=max`).

## Changing versions

`BASE_TAG` (default `java_perf_26_zulu`) is a build arg in the [Dockerfile](Dockerfile); CI sets it, and the `26`
image tag, in [`build.yml`](.github/workflows/build.yml). Java 26 is non-LTS; `java_perf_25_zulu` is LTS.

## License

MIT, see [LICENSE](LICENSE).
