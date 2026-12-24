module
public import BoundNames
public import Contract
public meta import Draws

/-!
# What's proved of each decision

A model says what the answer is. A rule here says something that's true of every answer, whatever the
input, and the build checks it. `lake exe report` lists them.

Decision 188's rules are about the form a number takes. That a form's text compiles to its number in
a language is for that language's own tests.
-/

open BoundNames

public section

contract_from "decisions.json"

/-- The form picked for a number stands for that number and no other, so a failure never names the
wrong one. This is about the form, not its text: it doesn't prove that the printed pin compiles. -/
decision 188 "every name reads back to its number"
    (t : IntType) (n : Int) : (form t n).value t = n := by
  unfold form
  split
  · rfl
  split
  · simp [Form.value]; omega
  split
  · simp [Form.value]; omega
  split <;> rfl

/-- A bound form is never more than 99 from its bound. -/
decision 188 "a number named from a bound is at most 99 from it"
    (t : IntType) (n : Int) : (form t n).distance ≤ 99 := by
  unfold form
  repeat' split
  all_goals simp only [Form.distance]
  all_goals omega

/-- Decimal exactly when rule 1 holds or no other does. -/
decision 188 "a number stays decimal exactly when no other rule takes it"
    (t : IntType) (n : Int) :
    form t n = .decimal n ↔
      (n.natAbs ≤ 99999 ∨
        (¬ (0 ≤ t.max - n ∧ t.max - n ≤ 99) ∧
         ¬ (t.signed ∧ 0 ≤ n - t.min ∧ n - t.min ≤ 99) ∧
         nearPower n.natAbs = false)) := by
  unfold form
  by_cases h1 : n.natAbs ≤ 99999 <;> simp only [h1, ite_true, ite_false, true_or, false_or]
  by_cases h2 : 0 ≤ t.max - n ∧ t.max - n ≤ 99 <;> simp only [h2, ite_false]
  · simp
  by_cases h3 : t.signed ∧ 0 ≤ n - t.min ∧ n - t.min ≤ 99 <;> simp only [h3, ite_false]
  · simp
  cases h4 : nearPower n.natAbs <;> simp

/-- The 8- and 16-bit types never change: every value of one stays decimal (rule 1 covers their
whole range). -/
decision 188 "every number of 16 bits or fewer stays decimal"
    (t : IntType) (n : Int) (hb : t.bits ≤ 16) (hn : t.holds n = true) :
    form t n = .decimal n := by
  have h1 : 2 ^ t.bits ≤ 65536 := Nat.le_trans (Nat.pow_le_pow_right (n := 2) (by decide) hb) (by decide)
  have h2 : 2 ^ (t.bits - 1) ≤ 65536 :=
    Nat.le_trans (Nat.pow_le_pow_right (n := 2) (by decide) (by omega : t.bits - 1 ≤ 16)) (by decide)
  have c1 : ((2 ^ t.bits : Nat) : Int) = (2 : Int) ^ t.bits := Int.natCast_pow 2 t.bits
  have c2 : ((2 ^ (t.bits - 1) : Nat) : Int) = (2 : Int) ^ (t.bits - 1) :=
    Int.natCast_pow 2 (t.bits - 1)
  simp only [IntType.holds, IntType.max, IntType.min] at hn
  have : n.natAbs ≤ 99999 := by cases hs : t.signed <;> simp [hs] at hn <;> omega
  unfold form
  simp [this]

/-- Rule 1 never hides a bound of 32 bits or more: the max is named. -/
decision 188 "the largest number of 32 bits or more is always named"
    (t : IntType) (hb : 32 ≤ t.bits) : form t t.max = .atMax 0 := by
  have h1 : 2147483648 ≤ 2 ^ (t.bits - 1) :=
    (show 2147483648 = 2 ^ 31 by decide) ▸ Nat.pow_le_pow_right (by decide) (by omega)
  have h2 : 2 ^ (t.bits - 1) ≤ 2 ^ t.bits := Nat.pow_le_pow_right (by decide) (by omega)
  have c1 : ((2 ^ t.bits : Nat) : Int) = (2 : Int) ^ t.bits := Int.natCast_pow 2 t.bits
  have c2 : ((2 ^ (t.bits - 1) : Nat) : Int) = (2 : Int) ^ (t.bits - 1) :=
    Int.natCast_pow 2 (t.bits - 1)
  have : ¬ t.max.natAbs ≤ 99999 := by
    unfold IntType.max; split <;> omega
  unfold form
  simp [this]

/-- Rule 3's hex form is for numbers one either side of a power of two, from 2^17 up. -/
decision 188 "a number counts as near a power of two only within one of it"
    (m : Nat) : nearPower m = true ↔ ∃ k, k < 130 ∧ 17 ≤ k ∧ (m + 1 = 2 ^ k ∨ m = 2 ^ k ∨ m = 2 ^ k + 1) := by
  simp only [nearPower, List.any_eq_true, List.mem_range, Bool.and_eq_true, Bool.or_eq_true,
    decide_eq_true_eq, beq_iff_eq]
  constructor
  · rintro ⟨k, h, h17, h'⟩; exact ⟨k, h, h17, by omega⟩
  · rintro ⟨k, h, h17, h'⟩; exact ⟨k, h, h17, by omega⟩

every_decision_has_a_proof
