# Checking an edition

An edition is right about a rule when it answers as the model does. This page is how each one asks.

## How it fits together

```text
your edition's test ── a random number ──▶ serve decision-188 java int
        │                                          │
        └── the edition's own answer ── same? ◀── the model's answer
```

- The test is one of proptastic's own properties, `.follows(command(…))`, so it draws, compares and
  shrinks with nothing new to learn.
- `serve` stays running for the whole test, so a try costs microseconds, not a new process.
- No edition needs Lean. It fetches a built `serve`, checks its SHA-256, and runs it.

## The test

Draw half the numbers from the rule's edges. Drawn evenly, a number almost never lands within 100 of
a bound, and that's where the mistakes are.

**Java**

```java
forAll(oneOf(integers(), elements(edges)).named("n"))
    .follows(command(SERVE, "decision-188", "java", "int"),
        n -> List.of(Show.of(n), Show.source(n).orElseThrow()));
```

**Rust**

```rust
for_all(one_of((any::<i32>(), elements(edges))))
    .follows(command([SERVE, "decision-188", "rust", "i32"]), |n: i32| {
        [n.shown(), n.source_form().unwrap()]
    });
```

**Swift**

```swift
await forAll(oneOf(integers(Int32.self), elements(edges)))
  .follows(command(serve, "decision-188", "swift", "Int32")) { n in
    [WholeNumbers.shown(n), WholeNumbers.pin(n)]
  }
```

The Java test has run in this form, against proptastic 1.3.0. Rust's and Swift's are sketches, taken from the spike this
came from, and haven't been compiled in this form.

## In an edition's CI

| When | What |
|---|---|
| Every pull request | The kept answers in `model/corpus/decision-188.jsonl`, then 10,000 tries for each type |
| Nightly, and on moving to a new contract commit | 100,000 tries for each type |

- **The pin** holds the contract's commit and `serve`'s SHA-256 for each system, beside the
  contract pin the edition already has.
- **A disagreement fails the build.** Either the edition is wrong, or the rule is: fix one, and say
  which in the pull request.
- **Prove the test can fail.** Keep one planted mistake, a number named from 100 away, that the test
  must catch.
- **Why 10,000.** That mistake touches a single number. In Java, 10,000 tries caught it from 5 seeds
  of 5, and 1,000 tries from 1 of 5. A run of 100,000 takes under 3 seconds.
