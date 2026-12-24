# Working on the contract

- **One pull request holds a rule's words, model and kept answers.** They mustn't drift apart.
- **Write kept answers by hand, from the rule's words.** An answer copied from the model checks
  nothing.
- **Prove a rule with `decision`, never `theorem`.** In [model/Rules.lean](model/Rules.lean), write
  `decision 188 "every name reads back to its number" …` under a doc comment that says why it
  matters. The sentence is what people read, and it names the theorem.
- **The model goes in a file of its own, with no rules in it.** State a rule so that it can be run on
  an input (`∃ k, k < 130 ∧ …`, not `∃ k, …`), and a false one shows an input that breaks it.
- **A new decision starts in [model/decisions.json](model/decisions.json)**: its number in the
  contract and a short title.
- **Change what `decision` refuses or says, and `Tests.lean` pins the new words.**
- **Core Lean, and Plausible to look for breaking inputs.** No Mathlib, no `sorry`, no
  `native_decide`, no axiom of our own.
- **The job that publishes a release has no checkout.** What it needs, `scripts/release-files.sh`
  makes, so that a pull request's rehearsal finds it missing.
- **Follow the contract's words, not an edition's code,** or the model agrees with the edition's
  mistakes.

## Commit messages

Conventional Commits: a subject of at most 42 characters, lower case after the colon, then a body
wrapped at 72 that says why. `just setup` turns on the hook that checks it.
