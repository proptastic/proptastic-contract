module
import BoundNames
import Proptastic
import Rules
import Contract

/-!
# The models, as a program

* `serve decision-188 <edition> <type>` answers proptastic's model protocol, so a property in any
  edition follows it: a try's value `[n]` in, `{"outcome", "answer": [shown, pin]}` out. An edition
  is `java`, `rust`, `swift` or `csharp`, and a type is as that language names it.
* `serve corpus decision-188 < corpus/decision-188.jsonl` checks the model still gives each answer
  kept there, and exits 1 if one changed.
* `serve edges decision-188` writes the model's answer at every edge of the rule, in the corpus's
  form. Two versions of a model that differ there have changed the contract
  (`scripts/compare-models.sh`).
-/

open BoundNames
open Lean (Json)

def edition? : String → Option Edition
  | "java" => some .java
  | "rust" => some .rust
  | "swift" => some .swift
  | "csharp" => some .csharp
  | _ => none

def Edition.name : Edition → String
  | .java => "java"
  | .rust => "rust"
  | .swift => "swift"
  | .csharp => "csharp"

def type? (e : Edition) (name : String) : Option IntType :=
  (types e).find? (·.name == name)

def answer (e : Edition) (t : IntType) (values : Array Json) : Except String Proptastic.Answer := do
  let #[value] := values | throw s!"one number, not {values.size} values"
  let n ← value.getInt?
  unless t.holds n do throw s!"{n} is no {t.name}"
  let f := form t n
  return ⟨f.outcome, Json.arr #[Json.str (f.shown e t), Json.str (f.pin e t)]⟩

/-- One line of the corpus. The number is a string: a 128-bit one doesn't fit most JSON readers. -/
def corpusLine (e : Edition) (t : IntType) (n : Int) : String :=
  let said (s : String) := (Json.str s).compress
  s!"\{\"edition\":{said (Edition.name e)},\"type\":{said t.name},\"value\":\"{n}\"," ++
    s!"\"shown\":{said (shown e t n)},\"pin\":{said (pin e t n)}}"

/-- What the model says now of a corpus line's edition, type and value. -/
def again (line : String) : Except String String := do
  let json ← Json.parse line
  let text (key : String) := json.getObjVal? key >>= Json.getStr?
  let some e := edition? (← text "edition") | throw "no such edition"
  let some t := type? e (← text "type") | throw "no such type"
  let some n := (← text "value").toInt? | throw "no number"
  unless t.holds n do throw s!"{n} is no {t.name}"
  return corpusLine e t n

partial def corpus (stdin : IO.FS.Stream) (checked changed : Nat) : IO (Nat × Nat) := do
  let line ← stdin.getLine
  if line.isEmpty then return (checked, changed)
  let kept := line.trimAscii.toString
  if kept.isEmpty then corpus stdin checked changed else
  match again kept with
  | .ok now =>
    if now == kept then corpus stdin (checked + 1) changed else
    IO.println s!"kept: {kept}\nnow:  {now}"
    corpus stdin (checked + 1) (changed + 1)
  | .error why =>
    IO.println s!"can't read {kept}: {why}"
    corpus stdin (checked + 1) (changed + 1)

/-- Every number where a rule starts or stops, with those beside it, that `t` holds. -/
def edges (t : IntType) : List Int :=
  let near := (List.range 131).flatMap fun d : Nat =>
    [t.max - (d : Int), t.min + (d : Int)]
  let powers := (List.range 129).flatMap fun k : Nat =>
    ([-3, -2, -1, 0, 1, 2, 3] : List Int).flatMap fun d => [2 ^ k + d, -(2 ^ k + d)]
  let five := (List.range 41).flatMap fun d : Nat => [99980 + (d : Int), -(99980 + (d : Int))]
  ((near ++ powers ++ five).filter t.holds).mergeSort.eraseDups

public def main (args : List String) : IO UInt32 := do
  match args with
  | ["decision-188", e, t] =>
    match edition? e, (edition? e).bind (type? · t) with
    | some e, some t =>
      Proptastic.serve "decision 188, bound names"
        [⟨"decimal", "five digits or fewer, or near no bound or power of two"⟩,
         ⟨"bound", "within 99 of the type's max, or a signed type's min"⟩,
         ⟨"hex", "within one of 2^k, k ≥ 17"⟩]
        (rules_of% 188) (answer e t)
      return 0
    | _, _ =>
      IO.eprintln s!"serve: no type {t} in {e}"
      return 2
  | ["corpus", "decision-188"] =>
    let (checked, changed) ← corpus (← IO.getStdin) 0 0
    IO.println s!"decision-188: {checked} kept answers, {changed} changed"
    return if checked == 0 || changed > 0 then 1 else 0
  | ["edges", "decision-188"] =>
    let stdout ← IO.getStdout
    for e in [Edition.java, .rust, .swift, .csharp] do
      for t in types e do
        for n in edges t do stdout.putStrLn (corpusLine e t n)
    return 0
  | _ =>
    IO.eprintln "usage: serve decision-188 <edition> <type> | serve corpus decision-188 | serve edges decision-188"
    return 2
