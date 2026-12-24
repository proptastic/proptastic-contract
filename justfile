# The repository's verbs, one word each: `just` lists them.

set minimum-version := "1.59.0"
set default-list
set positional-arguments

# Turns on the commit message hook. Lean comes from elan, at the version model/lean-toolchain names
[group('setup')]
setup:
    git config core.hooksPath .githooks
    @command -v lake > /dev/null || echo "Install elan, https://github.com/leanprover/elan: it fetches Lean the first time you build."

# Checks the proofs and builds `serve`, the models as a program
[group('build')]
build:
    cd model && lake build Rules report serve

# Lists what's proved, in words. For a program: just report --json
[group('build')]
report *options:
    @cd model && lake exe report "$@"

# Checks the proofs, the kept answers, and the decisions' numbers against the contract
[group('check')]
check: build
    cd model && lake test
    sh scripts/check-proofs.sh
    sh scripts/check-decisions.sh
    sh scripts/check-corpus.sh

# Says where the models answer differently from another commit's: just compare origin/main
[group('check')]
compare commit:
    sh scripts/compare-models.sh "$1"

# Builds this system's release archive into dist/
[group('release')]
package:
    sh scripts/package.sh dist
