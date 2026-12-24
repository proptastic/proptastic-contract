/-!
# Decision 188: a number at or near its type's bound reads as the bound's name

A drawn value n of a fixed-width integer type T is written by the first rule that holds:

1. |n| ≤ 99,999: decimal.
2. n is T's max, or a signed T's min, or 99 or fewer from it: the bound's name, then ` - d` or
   ` + d`.
3. |n| is 2^k − 1, 2^k or 2^k + 1 for some k ≥ 17: hex, `0x`, capital digits grouped in fours
   from the right by `_`, after a `-` when negative.
4. Any other: decimal.

The counterexample line (`shown`) writes that form bare; the pin line (`pin`) writes a bound's
name as it is and adds the type's suffix or cast to the rest. This file follows the contract's
words, not any edition's code: rule 3 is read literally, as a search over k, not as a bit trick.
Core Lean only.
-/

namespace BoundNames

/-- The three editions, each with its own spelling. -/
inductive Edition where
  | java
  | rust
  | swift
  deriving Repr, DecidableEq

/-- A fixed-width integer type as an edition names it. -/
structure IntType where
  name : String
  bits : Nat
  signed : Bool
  deriving Repr

def IntType.max (t : IntType) : Int :=
  if t.signed then 2 ^ (t.bits - 1) - 1 else 2 ^ t.bits - 1

def IntType.min (t : IntType) : Int :=
  if t.signed then -(2 ^ (t.bits - 1)) else 0

/-- Whether `n` is a value of `t`. -/
def IntType.holds (t : IntType) (n : Int) : Bool := t.min ≤ n && n ≤ t.max

/-- The types each edition writes. `isize`, `usize`, Swift's `Int` and `UInt` are 64 bits here,
as on every platform CI runs. -/
def types : Edition → List IntType
  | .java =>
    [⟨"byte", 8, true⟩, ⟨"short", 16, true⟩, ⟨"int", 32, true⟩, ⟨"long", 64, true⟩]
  | .rust =>
    [⟨"i8", 8, true⟩, ⟨"i16", 16, true⟩, ⟨"i32", 32, true⟩, ⟨"i64", 64, true⟩,
     ⟨"i128", 128, true⟩, ⟨"isize", 64, true⟩,
     ⟨"u8", 8, false⟩, ⟨"u16", 16, false⟩, ⟨"u32", 32, false⟩, ⟨"u64", 64, false⟩,
     ⟨"u128", 128, false⟩, ⟨"usize", 64, false⟩]
  | .swift =>
    [⟨"Int8", 8, true⟩, ⟨"Int16", 16, true⟩, ⟨"Int32", 32, true⟩, ⟨"Int64", 64, true⟩,
     ⟨"Int128", 128, true⟩, ⟨"Int", 64, true⟩,
     ⟨"UInt8", 8, false⟩, ⟨"UInt16", 16, false⟩, ⟨"UInt32", 32, false⟩, ⟨"UInt64", 64, false⟩,
     ⟨"UInt128", 128, false⟩, ⟨"UInt", 64, false⟩]

/-- Which form a value takes. A bound form carries which bound and the distance from it. -/
inductive Form where
  | decimal (n : Int)
  | atMax (d : Nat)
  | atMin (d : Nat)
  | hex (n : Int)
  deriving Repr, DecidableEq

/-- Rule 3, read literally: m is 2^k − 1, 2^k or 2^k + 1 for some k from 17. No type is wider than
128 bits, so k runs to 129. -/
def nearPower (m : Nat) : Bool :=
  (List.range 130).any fun k => 17 ≤ k && (m + 1 == 2 ^ k || m == 2 ^ k || m == 2 ^ k + 1)

/-- Rules 1 to 4, in order. -/
def form (t : IntType) (n : Int) : Form :=
  if n.natAbs ≤ 99999 then .decimal n
  else if 0 ≤ t.max - n ∧ t.max - n ≤ 99 then .atMax (t.max - n).toNat
  else if t.signed ∧ 0 ≤ n - t.min ∧ n - t.min ≤ 99 then .atMin (n - t.min).toNat
  else if nearPower n.natAbs then .hex n
  else .decimal n

/-- The number a form stands for, as the source it prints compiles to it. -/
def Form.value (t : IntType) : Form → Int
  | .decimal n => n
  | .atMax d => t.max - d
  | .atMin d => t.min + d
  | .hex n => n

/-- Java's class for a bound: `Integer`, `Long`. Only `int` and `long` reach rule 2. -/
def javaClass (t : IntType) : String :=
  match t.name with
  | "int" => "Integer"
  | "long" => "Long"
  | other => other

def maxName : Edition → IntType → String
  | .java, t => javaClass t ++ ".MAX_VALUE"
  | .rust, t => t.name ++ "::MAX"
  | .swift, t => t.name ++ ".max"

def minName : Edition → IntType → String
  | .java, t => javaClass t ++ ".MIN_VALUE"
  | .rust, t => t.name ++ "::MIN"
  | .swift, t => t.name ++ ".min"

/-- Capital hex digits of `m`. -/
def hexDigits (m : Nat) : String :=
  (String.ofList (Nat.toDigits 16 m)).toUpper

/-- Digits with `_` between each four from the right. -/
def grouped (digits : String) : String :=
  let rec go (rest : List Char) (acc : List String) : List String :=
    if h : rest.length ≤ 4 then
      if rest.isEmpty then acc else String.ofList rest :: acc
    else
      go (rest.take (rest.length - 4)) (String.ofList (rest.drop (rest.length - 4)) :: acc)
  termination_by rest.length
  decreasing_by simp; omega
  "_".intercalate (go digits.toList [])

/-- The form as the counterexample line writes it. -/
def Form.shown (e : Edition) (t : IntType) : Form → String
  | .decimal n => toString n
  | .atMax 0 => maxName e t
  | .atMax d => maxName e t ++ " - " ++ toString d
  | .atMin 0 => minName e t
  | .atMin d => minName e t ++ " + " ++ toString d
  | .hex n => (if n < 0 then "-" else "") ++ "0x" ++ grouped (hexDigits n.natAbs)

/-- A literal with the type's own suffix or cast. -/
def typed (e : Edition) (t : IntType) (literal : String) : String :=
  match e with
  | .java =>
    match t.name with
    | "long" => literal ++ "L"
    | "byte" => "(byte) " ++ literal
    | "short" => "(short) " ++ literal
    | _ => literal
  | .rust => literal ++ "_" ++ t.name
  | .swift => if t.name == "Int" then literal else literal ++ " as " ++ t.name

/-- The form as the pin line writes it: a bound's name alone, the rest typed. -/
def Form.pin (e : Edition) (t : IntType) : Form → String
  | f@(.atMax _) => f.shown e t
  | f@(.atMin _) => f.shown e t
  | f => typed e t (f.shown e t)

def shown (e : Edition) (t : IntType) (n : Int) : String := (form t n).shown e t
def pin (e : Edition) (t : IntType) (n : Int) : String := (form t n).pin e t

/-- The outcome a value falls in, as a model following names it. -/
def Form.outcome : Form → String
  | .decimal _ => "decimal"
  | .atMax _ | .atMin _ => "bound"
  | .hex _ => "hex"

end BoundNames

/-!
## What's proved

Each theorem starts with its decision's number, then says what holds as a sentence: the name is
what a build, a failure and `proved` show. They're about `form`, the rule that picks how a number is
written; that the text of a form compiles to its value in a language is checked by that language's
tests, not here.
-/

open BoundNames

/-- Every form stands for the value it was made from: the pin compiles back to the number. -/
theorem DEC188_every_name_reads_back_to_its_number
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
theorem DEC188_a_number_named_from_a_bound_is_at_most_99_from_it
    (t : IntType) (n : Int) :
    (∀ d, form t n = .atMax d → d ≤ 99) ∧ (∀ d, form t n = .atMin d → d ≤ 99) := by
  unfold form
  constructor <;> intro d h <;> split at h <;> (try split at h) <;> (try split at h) <;>
    (try split at h) <;> simp_all <;> omega

/-- Decimal exactly when rule 1 holds or no other does. -/
theorem DEC188_a_number_stays_decimal_exactly_when_no_other_rule_takes_it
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
theorem DEC188_every_number_of_16_bits_or_fewer_stays_decimal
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
theorem DEC188_the_largest_number_of_32_bits_or_more_is_always_named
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
