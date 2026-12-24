module

public section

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

/-- The editions, each with its own spelling. C# is proposed, its spellings provisional. -/
inductive Edition where
  | java
  | rust
  | swift
  | csharp
  deriving Repr, DecidableEq

/-- A fixed-width integer type as an edition names it. -/
structure IntType where
  name : String
  bits : Nat
  signed : Bool
  deriving Repr

@[expose] def IntType.max (t : IntType) : Int :=
  if t.signed then 2 ^ (t.bits - 1) - 1 else 2 ^ t.bits - 1

@[expose] def IntType.min (t : IntType) : Int :=
  if t.signed then -(2 ^ (t.bits - 1)) else 0

/-- Whether `n` is a value of `t`. -/
@[expose] def IntType.holds (t : IntType) (n : Int) : Bool := t.min ≤ n && n ≤ t.max

/-- The types each edition writes. `isize`, `usize`, Swift's `Int` and `UInt`, and C#'s `nint`
and `nuint` are 64 bits here, as on every platform CI runs. C# has no 128-bit literal, so its
`Int128` and `UInt128` are pinned by parsing their decimal digits. -/
@[expose] def types : Edition → List IntType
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
  | .csharp =>
    [⟨"sbyte", 8, true⟩, ⟨"short", 16, true⟩, ⟨"int", 32, true⟩, ⟨"long", 64, true⟩,
     ⟨"Int128", 128, true⟩, ⟨"nint", 64, true⟩,
     ⟨"byte", 8, false⟩, ⟨"ushort", 16, false⟩, ⟨"uint", 32, false⟩, ⟨"ulong", 64, false⟩,
     ⟨"UInt128", 128, false⟩, ⟨"nuint", 64, false⟩]

/-- Which form a value takes. A bound form carries which bound and the distance from it. -/
inductive Form where
  | decimal (n : Int)
  | atMax (d : Nat)
  | atMin (d : Nat)
  | hex (n : Int)
  deriving Repr, DecidableEq

/-- Rule 3, read literally: m is 2^k − 1, 2^k or 2^k + 1 for some k from 17. No type is wider than
128 bits, so k runs to 129. -/
@[expose] def nearPower (m : Nat) : Bool :=
  (List.range 130).any fun k => 17 ≤ k && (m + 1 == 2 ^ k || m == 2 ^ k || m == 2 ^ k + 1)

/-- Rules 1 to 4, in order. -/
@[expose] def form (t : IntType) (n : Int) : Form :=
  if n.natAbs ≤ 99999 then .decimal n
  else if 0 ≤ t.max - n ∧ t.max - n ≤ 99 then .atMax (t.max - n).toNat
  else if t.signed ∧ 0 ≤ n - t.min ∧ n - t.min ≤ 99 then .atMin (n - t.min).toNat
  else if nearPower n.natAbs then .hex n
  else .decimal n

/-- How far a form counts from the bound it names; 0 for a form that names none. -/
@[expose] def Form.distance : Form → Nat
  | .atMax d | .atMin d => d
  | .decimal _ | .hex _ => 0

/-- The number a form stands for, as the source it prints compiles to it. -/
@[expose] def Form.value (t : IntType) : Form → Int
  | .decimal n => n
  | .atMax d => t.max - d
  | .atMin d => t.min + d
  | .hex n => n

/-- Java's class for a bound: `Integer`, `Long`. Only `int` and `long` reach rule 2. -/
@[expose] def javaClass (t : IntType) : String :=
  match t.name with
  | "int" => "Integer"
  | "long" => "Long"
  | other => other

@[expose] def maxName : Edition → IntType → String
  | .java, t => javaClass t ++ ".MAX_VALUE"
  | .rust, t => t.name ++ "::MAX"
  | .swift, t => t.name ++ ".max"
  | .csharp, t => t.name ++ ".MaxValue"

@[expose] def minName : Edition → IntType → String
  | .java, t => javaClass t ++ ".MIN_VALUE"
  | .rust, t => t.name ++ "::MIN"
  | .swift, t => t.name ++ ".min"
  | .csharp, t => t.name ++ ".MinValue"

/-- Capital hex digits of `m`. -/
@[expose] def hexDigits (m : Nat) : String :=
  (String.ofList (Nat.toDigits 16 m)).toUpper

/-- Digits with `_` between each four from the right. -/
@[expose] def grouped (digits : String) : String :=
  let rec go (rest : List Char) (acc : List String) : List String :=
    if h : rest.length ≤ 4 then
      if rest.isEmpty then acc else String.ofList rest :: acc
    else
      go (rest.take (rest.length - 4)) (String.ofList (rest.drop (rest.length - 4)) :: acc)
  termination_by rest.length
  decreasing_by simp; omega
  "_".intercalate (go digits.toList [])

/-- The form as the counterexample line writes it. -/
@[expose] def Form.shown (e : Edition) (t : IntType) : Form → String
  | .decimal n => toString n
  | .atMax 0 => maxName e t
  | .atMax d => maxName e t ++ " - " ++ toString d
  | .atMin 0 => minName e t
  | .atMin d => minName e t ++ " + " ++ toString d
  | .hex n => (if n < 0 then "-" else "") ++ "0x" ++ grouped (hexDigits n.natAbs)

/-- C#'s literal for `t`: `int` bare, a suffix where C# has one, `50L`, `50U`, `50UL`, else a
cast, `(byte)127`. A cast to `nint` or `nuint` needs a negative literal in brackets, `(nint)(-5)`:
they aren't keywords C#'s grammar reads a cast by, so `(nint)-5` reads as a subtraction. And a
constant cast to `nint` past `int`'s range, or to `nuint` past `uint`'s, warns that it may overflow
on a 32-bit runtime (CS8778), which a build with warnings as errors refuses: those `n` are cast
inside `unchecked(…)`, `unchecked((nuint)0x1_0000_0000)`, and the rest keep the short form.
`Int128` and `UInt128` have no literal, so `n` is parsed from its decimal digits whatever form it's
shown in, `Int128.Parse("-131072")`: `Parse` takes neither `0x` nor `_`. -/
@[expose] def csharpTyped (t : IntType) (n : Int) (literal : String) : String :=
  match t.name with
  | "int" => literal
  | "long" => literal ++ "L"
  | "uint" => literal ++ "U"
  | "ulong" => literal ++ "UL"
  | "Int128" | "UInt128" => t.name ++ ".Parse(\"" ++ toString n ++ "\")"
  | "nint" | "nuint" =>
    let cast :=
      if literal.startsWith "-" then "(" ++ t.name ++ ")(" ++ literal ++ ")"
      else "(" ++ t.name ++ ")" ++ literal
    let narrow := if t.name == "nint" then -(2 ^ 31) ≤ n ∧ n < 2 ^ 31 else n < 2 ^ 32
    if narrow then cast else "unchecked(" ++ cast ++ ")"
  | other => "(" ++ other ++ ")" ++ literal

/-- A literal with the type's own suffix or cast. -/
@[expose] def typed (e : Edition) (t : IntType) (n : Int) (literal : String) : String :=
  match e with
  | .java =>
    match t.name with
    | "long" => literal ++ "L"
    | "byte" => "(byte) " ++ literal
    | "short" => "(short) " ++ literal
    | _ => literal
  | .rust => literal ++ "_" ++ t.name
  | .swift => if t.name == "Int" then literal else literal ++ " as " ++ t.name
  | .csharp => csharpTyped t n literal

/-- The form as the pin line writes it: a bound's name alone, the rest typed. -/
@[expose] def Form.pin (e : Edition) (t : IntType) : Form → String
  | f@(.atMax _) => f.shown e t
  | f@(.atMin _) => f.shown e t
  | f@(.decimal n) => typed e t n (f.shown e t)
  | f@(.hex n) => typed e t n (f.shown e t)

@[expose] def shown (e : Edition) (t : IntType) (n : Int) : String := (form t n).shown e t
@[expose] def pin (e : Edition) (t : IntType) (n : Int) : String := (form t n).pin e t

/-- The outcome a value falls in, as a model following names it. -/
@[expose] def Form.outcome : Form → String
  | .decimal _ => "decimal"
  | .atMax _ | .atMin _ => "bound"
  | .hex _ => "hex"

end BoundNames

