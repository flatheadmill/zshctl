#!/usr/bin/env zsh
emulate -L zsh

typeset root=${${(%):-%x}:A:h:h}
typeset tmp=$(mktemp -d "${TMPDIR:-/tmp}/zshctl-source-assertions.XXXXXX")
trap 'rm -rf -- $tmp' EXIT

typeset program=$tmp/bin/fixture command_dir=$tmp/share/fixture/commands
mkdir -p $program:h $command_dir/{execute-missing,complete-missing,encache-execute-missing,encache-missing}

cat > $program <<EOF
#!$root/bin/zshctl

function :args {
    eval "\$(args -UD -- "\$@")"
}

function :execute {
    delegate "\$@"
}
EOF
chmod +x $program

: > $command_dir/execute-missing/command.zsh
: > $command_dir/complete-missing/command.zsh
: > $command_dir/encache-execute-missing/command.zsh
cat > $command_dir/encache-missing/command.zsh <<'EOF'
function :execute:encache-missing {
    :
}
EOF

function expect_failure {
    typeset expected=$1 out
    shift
    out=$("$@" 2>&1)
    integer code=$?
    (( code )) || {
        print -u2 -- "expected failure: ${(j: :)${(@qq)@}}"
        exit 1
    }
    [[ $out = *$expected* ]] || {
        print -u2 -- "expected: $expected"
        print -u2 -- "actual: $out"
        exit 1
    }
}

expect_failure 'unable to source `:execute:execute-missing`.' \
    $program execute-missing
expect_failure "fatal: no such command" \
    $program unknown
expect_failure 'unable to source `:execute:complete-missing`.' \
    $program __complete /dev/null 3 $program complete-missing '' 3
expect_failure 'unable to source `:execute:encache-execute-missing`.' \
    $program __encache /dev/null :encache:encache-execute-missing
expect_failure 'unable to source `:encache:encache-missing`.' \
    $program __encache /dev/null :encache:encache-missing

print 'ok: lazy sources assert functions in the functions table'
