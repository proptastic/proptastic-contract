# Working on the contract

- **One pull request holds a rule's words, model and kept answers.** They mustn't drift apart.
- **Write kept answers by hand, from the rule's words.** An answer copied from the model checks
  nothing.
- **A theorem's name is a sentence after its decision**, `DEC188_every_name_reads_back_to_its_number`,
  with a doc comment. `serve` lists what it proves by that prefix, and the build stops on one that
  isn't proved.
- **Core Lean only.** No Mathlib, no `sorry`, no `native_decide`, no axiom of our own.
- **Follow the contract's words, not an edition's code,** or the model agrees with the edition's
  mistakes.

## Commit messages

Conventional Commits: a subject of at most 42 characters, lower case after the colon, then a body
wrapped at 72 that says why. `just setup` turns on the hook that checks it.
