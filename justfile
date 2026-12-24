# The repository's verbs, one word each, the same as proptastic's where both have them: `just`
# lists them.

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
    cd model && lake build

# Checks the proofs, then that every kept answer is still given
[group('check')]
check: build
    sh scripts/check-corpus.sh

# Says where the models answer differently from another commit's: just compare origin/main
[group('check')]
compare commit:
    sh scripts/compare-models.sh "$1"
