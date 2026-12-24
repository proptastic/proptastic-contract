module
public import Contract

/-!
# What `decision` refuses, and what it says

Each message is pinned as it's shown, so a change to one is seen in its pull request. `lake test`
runs them, on two made-up decisions.
-/

contract_from "Tests.decisions.json"

/-- A rule that holds is a theorem, named after its decision and its sentence. -/
decision 1 "adding nothing changes nothing" (n : Nat) : n + 0 = n := rfl

/-- info: DEC1_adding_nothing_changes_nothing (n : Nat) : n + 0 = n -/
#guard_msgs in
#check DEC1_adding_nothing_changes_nothing

/-- error: the contract has no decision 3 -/
#guard_msgs in
/-- Decision 3 isn't in the list. -/
decision 3 "every number is itself here" (n : Nat) : n = n := rfl

/--
error: decision 1 needs a sentence saying what holds, in quotes after its number:
  decision 1 "every name reads back to its number" …
-/
#guard_msgs in
/-- No sentence. -/
decision 1 (n : Nat) : n = n := rfl

/-- error: "form_value" isn't a sentence a reader can follow: use three words or more, with no full stop -/
#guard_msgs in
/-- A name, not a sentence. -/
decision 1 "form_value" (n : Nat) : n = n := rfl

/-- error: "every number is itself here." isn't a sentence a reader can follow: use three words or more, with no full stop -/
#guard_msgs in
/-- A full stop would end up in the theorem's name. -/
decision 1 "every number is itself here." (n : Nat) : n = n := rfl

/-- error: decision 1, "every number is itself here", needs a doc comment above it: say why it matters to someone reading a failure -/
#guard_msgs in
decision 1 "every number is itself here" (n : Nat) : n = n := rfl

/-- error: decision 1 already has a rule saying "adding nothing changes nothing" -/
#guard_msgs in
/-- The same rule twice. -/
decision 1 "adding nothing changes nothing" (n : Nat) : n + 0 = n := rfl

/--
error: NOT PROVED  decision 1, numbers add up
  rule: every number is more than itself
  The proof is unfinished: it says `sorry` where a step is missing.
-/
#guard_msgs in
/-- An unfinished proof. -/
decision 1 "every number is more than itself" (n : Nat) : n > n := by sorry

/--
error: NOT PROVED  decision 1, numbers add up
  rule: ten squared is a hundred
  The proof runs compiled code (`native_decide` or `bv_decide`) that Lean's kernel doesn't check.
-/
#guard_msgs in
/-- A proof the kernel doesn't check. -/
decision 1 "ten squared is a hundred" : 10 ^ 2 = 100 := by native_decide

/--
error: NOT PROVED  decision 1, numbers add up
  rule: every number is below fifty
  The rule is FALSE for the model as written. For example, it breaks for:
    n := 50
---
error: unsolved goals
n : Nat
⊢ n < 50
-/
#guard_msgs in
/-- A false rule: the message shows an input that breaks it. -/
decision 1 "every number is below fifty" (n : Nat) : n < 50 := by skip

/--
error: NOT PROVED  decision 1, numbers add up
  rule: adding one makes a number bigger
  20,000 inputs tried and none breaks it. Either the proof needs more steps, or the rule is false for an input that's rarer than that.
---
error: unsolved goals
n : Nat
⊢ n < n + 1
-/
#guard_msgs in
/-- A true rule whose proof stops short. -/
decision 1 "adding one makes a number bigger" (n : Nat) : n < n + 1 := by skip

theorem DEC1_sneaked_past : 1 = 1 := rfl
public theorem DEC1_sneaked_past_in_public : 1 = 1 := rfl

/--
error: decision 2, nobody has proved this one, has no proved rule
---
error: DEC1_sneaked_past_in_public isn't listed: write it with `decision`, not `theorem`
---
error: DEC1_sneaked_past isn't listed: write it with `decision`, not `theorem`
-/
#guard_msgs in
every_decision_has_a_proof
