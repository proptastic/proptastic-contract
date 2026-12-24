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
- No edition needs Lean. Each release carries `serve` already built for Linux and macOS, and the
  edition fetches that.

## Get `serve`

1. Copy [fetch-serve.sh](../scripts/fetch-serve.sh) into the edition, and beside it the `SHA256SUMS`
   file of the release it follows. That file is the pin: it names the version and the checksums.
2. Run it before the tests. It prints the program's path:

   ```sh
   export CONTRACT_SERVE="$(sh contract/fetch-serve.sh contract/SHA256SUMS)"
   ```

- The download is about 28 MB, once. After that it comes from `~/.cache/proptastic-contract`, which
  CI can keep between runs.
- An archive whose SHA-256 isn't the pinned one is refused, and nothing of it is kept.
- **To follow a newer release,** replace `SHA256SUMS` with that release's, in a pull request of its
  own.
- There's no build for Windows or for Intel Macs, so the test skips there, and says so. In CI on
  Linux it must fail instead: a test that quietly skips everywhere has checked nothing.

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
for_all(one_of((integers::<i32>(), elements(edges))))
    .follows(command([serve, "decision-188", "rust", "i32"]), |n: i32| {
        [n.shown().flat(), n.source_form().unwrap().flat()]
    });
```

**Swift**

```swift
await forAll(oneOf(integers(Int32.self), elements(edges)))
  .follows(command(serve, "decision-188", "swift", "Int32")) { n in
    [WholeNumbers.shown(n), WholeNumbers.source(n)]
  }
```

**C#** (proposed: the C# edition, proptastic-dotnet, is new, and its words and spellings are
provisional until Brian settles them)

```csharp
ForAll(OneOf(Integers(), Elements(edges)))
    .Follows(Command(serve, "decision-188", "csharp", "int"),
        n => [WholeNumbers.Shown(n), WholeNumbers.Source(n)]);
```

The Java, Rust and Swift tests have run in this form, against each edition's 1.3.0: `int` and
`long` in Java, and every type the model has in Rust and Swift. None disagreed with the model in
100,000 tries of each.

An 8- or 16-bit number can only be decimal, so the tests for those types also say
`.unreachable("bound", "8 and 16 bits stay decimal")`, and the same for `"hex"`.

## In an edition's CI

| When | What |
|---|---|
| Every pull request | 10,000 tries for each type |
| Nightly, and on moving to a new release | 100,000 tries for each type |

- **A disagreement fails the build.** Either the edition is wrong, or the rule is: fix one, and say
  which in the pull request.
- **Prove the test can fail.** Keep one planted mistake, a number named from 100 away, that the test
  must catch.
- **Why 10,000.** That mistake touches a single number. In each language, 10,000 tries caught it
  from 5 seeds of 5; in Java, 1,000 tries caught it from 1 of 5. A run of 100,000 for one type takes
  about 3 seconds in Java.
