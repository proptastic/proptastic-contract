# proptastic's contract

proptastic comes in Java, Rust and Swift, each written by hand. When a property fails, all three
should say the same thing, so a team that reads one can read another. Words alone don't keep them
together: two people can read one rule two ways, and a list of examples only covers the examples.

So a rule here is also a small program, a **model**, written in [Lean](https://lean-lang.org):

- **It runs.** Each edition's tests draw thousands of random inputs and compare the edition's
  answer with the model's. Where they differ, proptastic shrinks the input to the smallest one.
- **What it promises is proved.** The build checks each promise for every input, not only the ones
  a test tried.

## The rules modelled so far

| Decision | In short | Model |
|---|---|---|
| 188 | A number at or near its type's bound reads as the bound's name: `u64::MAX`, not `18446744073709551615` | [BoundNames.lean](model/BoundNames.lean) |

What's proved of decision 188, in the names the build shows:

- `DEC188_every_name_reads_back_to_its_number`
- `DEC188_a_number_named_from_a_bound_is_at_most_99_from_it`
- `DEC188_a_number_stays_decimal_exactly_when_no_other_rule_takes_it`
- `DEC188_every_number_of_16_bits_or_fewer_stays_decimal`
- `DEC188_the_largest_number_of_32_bits_or_more_is_always_named`

A name starts with its decision's number, then says what holds. The number never changes.

**What the proofs don't say:**

- They're about which form a number takes. That `Integer.MAX_VALUE - 2` compiles to that number is
  for each language's own tests.
- They don't pin every threshold. A model that is off by one can still satisfy them, which is why
  the answers in [model/corpus](model/corpus) are kept, and why a changed model is compared with
  the one before it.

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

1. Change the rule's words, its model and its kept answers in one pull request.
2. Run `just check`, then `just compare origin/main` to see every edge that now answers
   differently. The pull request shows the same list.
3. Each edition moves to the new commit in a pull request of its own.

## Where the rest of the contract is

The contract's words are still in proptastic's repository, as
[contract/v1.json](https://github.com/proptastic/proptastic/blob/main/contract/v1.json).

Licensed under the [Apache License 2.0](LICENSE).
