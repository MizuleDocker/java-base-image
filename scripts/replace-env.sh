#!/bin/bash
# Replaces ${NAME} placeholders in text files with the value of the exported environment variable NAME.
#
# Usage: replace-env [--strict] FILE...
#
# - Missing files are skipped; binary files (anything with a NUL byte) are left alone.
# - Only the exact form ${NAME} is touched, so ${sys:x} and $NAME stay as they are. Values are inserted
#   literally (no escaping needed for &, / or \).
# - A placeholder whose variable isn't set is left in place and reported on stderr (names only, never values).
#   With --strict (or REPLACE_STRICT=true) that is an error and the exit status is 1, after all files are done.
# - A file that can't be written is always an error (exit 1).
# - Files are rewritten in place, so permissions and ownership stay.

strict=${REPLACE_STRICT:-false}
if [ "${1:-}" = "--strict" ]; then
    strict=true
    shift
fi

declare -A exported
for name in $(compgen -e); do
    exported[$name]=1
done

unresolved=0
failed=0
for file in "$@"; do
    [ -f "$file" ] || continue
    # read succeeds only on a NUL byte, which means the file isn't text.
    if IFS= read -r -d '' before < "$file"; then continue; fi
    after=$before
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        if [ -n "${exported[$name]:-}" ]; then
            # Quoting the replacement keeps & literal under bash 5.2's patsub_replacement.
            after=${after//"\${$name}"/"${!name}"}
        else
            echo "replace-env: $file: \${$name} is not set" >&2
            unresolved=1
        fi
    done < <(grep -oE '\$\{[A-Za-z_][A-Za-z0-9_]*\}' "$file" | sort -u | sed -e 's/^\${//' -e 's/}$//')
    if [[ $after != "$before" ]]; then
        printf '%s' "$after" > "$file" || {
            echo "replace-env: couldn't write $file" >&2
            failed=1
        }
    fi
done

[ "$failed" -eq 0 ] || exit 1
if [ "$strict" = true ] && [ "$unresolved" -eq 1 ]; then
    exit 1
fi
exit 0
