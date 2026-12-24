module
public import BoundNames
public import Plausible

/-! Draws for the counterexample search: real types, and numbers at the edges of the rule. -/

open BoundNames Plausible

public section

namespace Draws

def everyType : List IntType := types .java ++ types .rust ++ types .swift

def edges : List Int :=
  let near := everyType.flatMap fun t => [t.max, t.min]
  let powers := (List.range 129).flatMap fun k : Nat => [(2 ^ k : Int), -(2 ^ k)]
  near ++ powers ++ [99999, -99999]

/-- How far a rule's thresholds sit from an edge, so half the draws land on one. A mistake of one
often changes the answer for a single number. -/
def steps : List Int := [0, 1, 2, 98, 99, 100, 101]

/-- An edge, or a number up to 130 from one, either side. -/
def nearAnEdge : Gen Int := do
  let ⟨i, _⟩ ← Gen.choose Nat 0 (edges.length - 1) (by omega)
  let ⟨far, _⟩ ← Gen.choose Nat 0 130 (by omega)
  let ⟨s, _⟩ ← Gen.choose Nat 0 (steps.length - 1) (by omega)
  let ⟨way, _⟩ ← Gen.choose Nat 0 3 (by omega)
  let d := if way < 2 then steps[s]! else far
  return edges[i]! + (if way % 2 == 0 then d else -d)

instance : Arbitrary Int := ⟨nearAnEdge⟩

instance : Repr IntType := ⟨fun t _ => t.name⟩

instance : Arbitrary IntType where
  arbitrary := do
    let ⟨i, _⟩ ← Gen.choose Nat 0 (everyType.length - 1) (by omega)
    return everyType[i]?.getD ⟨"u64", 64, false⟩

instance : Shrinkable IntType := {}

instance : Arbitrary Nat := ⟨Int.natAbs <$> nearAnEdge⟩

end Draws
