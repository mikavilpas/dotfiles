# Label the current Rex session after the project in $PWD, but only while the
# session still has Rex's generated adjective-noun label (e.g. `icy-orchard`).
# Rex does not report whether a label was generated, so a label with exactly
# two lowercase words is taken to mean "not named yet".
function __rex_name_session
    set --query REX_BLOCK; or return 0
    command --query rex; or return 0

    set --local label (rex session inspect --json 2>/dev/null | jq --raw-output .label)
    string match --quiet --regex -- '^[a-z]+-[a-z]+$' "$label"; or return 0

    set --local root (git rev-parse --show-toplevel 2>/dev/null; or pwd)
    set --local name (path basename -- $root)
    test "$name" = "$label"; and return 0

    rex session rename -- "$name" >/dev/null 2>&1
end
