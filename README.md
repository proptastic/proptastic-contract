# proptastic's contract

proptastic comes in Java, Rust and Swift, each written by hand, with C# on the way. When a
property fails, every edition should say the same thing, so a team that reads one can read
another. Words alone don't keep them together: two people can read one rule two ways, and a list
of examples only covers the examples.

So a rule here is also a small program, a **model**, written in [Lean](https://lean-lang.org):

- **It runs.** Each edition's tests draw thousands of random inputs and compare the edition's
  answer with the model's. Where they differ, proptastic shrinks the input to the smallest one.
- **What it promises is proved.** The build checks each promise for every input, not only the ones
  a test tried.

## The rules modelled so far

| Decision | In short | Model |
|---|---|---|
| 188 | A number at or near its type's bound reads as the bound's name: `u64::MAX`, not `18446744073709551615` | [BoundNames.lean](model/BoundNames.lean) |

What's proved of decision 188, for every number of every type:

- every name reads back to its number
- a number named from a bound is at most 99 from it
- a number stays decimal exactly when no other rule takes it
- every number of 16 bits or fewer stays decimal
- the largest number of 32 bits or more is always named
- a number counts as near a power of two only within one of it

`just report` prints this list from the proofs themselves, with why each one matters.

**What the proofs don't say:**

- They're about which form a number takes. That `Integer.MAX_VALUE - 2` compiles to that number is
  for each language's own tests.
- They don't cover the text. How a form is spelled in each language is held by the answers in
  [model/corpus](model/corpus), written by hand from the decision's words.

## When a rule breaks

Change a model so that one of its rules is no longer true, and the build stops with an input that
breaks it. Here the hex form was made to start at 2^18, when the decision says 2^17:

```text
NOT PROVED  decision 188, a number at or near its type's bound reads as the bound's name
  rule: a number counts as near a power of two only within one of it
  The rule is FALSE for the model as written. For example, it breaks for:
    m := 131072
```

## Try it

You need [elan](https://github.com/leanprover/elan), which fetches the right Lean, and
[just](https://just.systems).

```sh
just setup
just check
```

Then ask the model something:

```sh
$ echo '[2147483645]' | model/.lake/build/bin/serve decision-188 java int
{"answer":["Integer.MAX_VALUE - 2","Integer.MAX_VALUE - 2"],"outcome":"bound"}
```

The first of the two is how a failure shows the number, the second how its pin line writes it. The
program's first line, left out above, names the model and what's proved of it.

## Check an edition against it

[Checking an edition](docs/checking-an-edition.md) has the test for each language.

## Change a rule

1. Change the decision's words, its model, its rules and its kept answers in one pull request.
2. Run `just check`, then `just compare origin/main` to see every edge that now answers
   differently. The pull request shows the same list.
3. Release it, and each edition moves to the release in a pull request of its own.

## Release it

1. Set `version` in [model/lakefile.toml](model/lakefile.toml), and merge that.
2. Push the tag `v` and that version.

[The release workflow](.github/workflows/release.yml) checks everything again, builds `serve` for
Linux (x86-64 and arm64) and macOS (arm64), and publishes them with their checksums and a signed
record of where they were built. A pull request that touches any of it rehearses every step but the
signing and the publishing.

## Where the rest of the contract is

The contract's words are still in proptastic's repository, as
[contract/v1.json](https://github.com/proptastic/proptastic/blob/main/contract/v1.json).
[contract-pin.json](contract-pin.json) names the commit these models follow, and `just check` makes
sure every decision modelled here is one of its.

Licensed under the [Apache License 2.0](LICENSE).
