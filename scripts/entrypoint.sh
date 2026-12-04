#!/bin/bash
# Wrapper around the upstream /entrypoint.sh: runs replace-env over REPLACE_FILES first, then hands over.
# REPLACE_FILES is a whitespace-separated list of paths or globs, relative to /home/container.
# REPLACE_STRICT=true refuses to start when a ${NAME} placeholder has no variable.

cd /home/container || exit 1

if [ -n "${REPLACE_FILES:-}" ]; then
    # Unquoted on purpose: word splitting and globbing expand the list.
    # shellcheck disable=SC2086
    replace-env ${REPLACE_FILES} || {
        echo "replace-env failed; refusing to start." >&2
        exit 1
    }
fi

exec /bin/bash /entrypoint.sh
