import Lean

/-!
# A rule's theorems, found by their decision

`theorems_of% "DEC188"` is the names of every theorem that starts with `DEC188_`, in order, as the
build finds them. A model serves that list, so what it says is proved is what was. The build stops
if one of them:

* leans on an axiom beyond Lean's own three, as `sorry` and `native_decide` do; or
* has no doc comment.
-/

open Lean Elab Term Meta

/-- Lean's own axioms, which its tactics use. -/
def allowedAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

elab "theorems_of%" decision:str : term => do
  let start := decision.getString ++ "_"
  let env ← getEnv
  let names := env.constants.fold (init := #[]) fun found name info =>
    match info with
    | .thmInfo _ => if name.toString.startsWith start && !name.isInternalDetail then found.push name else found
    | _ => found
  let names := names.qsort (·.toString < ·.toString)
  if names.isEmpty then throwError "no theorem starts with {start}"
  for name in names do
    let extra := (← collectAxioms name).filter (!allowedAxioms.contains ·)
    unless extra.isEmpty do throwError "{name} isn't proved: it leans on {extra.toList}"
    if (← findDocString? env name).isNone then throwError "{name} has no doc comment"
  return toExpr (names.toList.map (·.toString))
