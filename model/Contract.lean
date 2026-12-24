module
public meta import Lean
public meta import Plausible

/-!
# `decision`: a proved rule that belongs to a numbered decision of the contract

`decision 188 "every name reads back to its number" (…) : … := by …` proves a rule, names its theorem
`DEC188_every_name_reads_back_to_its_number` and lists it, so the report and `serve` say what was
proved and nothing else. The build stops on a rule that isn't: an unknown decision, no sentence, no
doc comment, the same rule twice, `sorry`, or a proof the kernel didn't check. When a rule is false,
the build says so and shows an input that breaks it.

`Tests.lean` pins each of those messages.
-/

open Lean Elab Command

public meta section
namespace Contract

/-- One rule of a decision, as `decision` recorded it. -/
structure Rule where
  id : Nat
  sentence : String
  theoremName : Name
  why : String
  file : String
  line : Nat
  proved : Bool
  deriving Inhabited

/-- How a rule reads to a person: in the report, and in `serve`'s first line, which an edition may show
when a test passes. This is the only place that chooses. For the theorem's name instead, answer
`rule.theoremName.toString`. The JSON report carries both, whichever is chosen. -/
def Rule.shown (rule : Rule) : String := rule.sentence

/-- What `contract_from` read, and the rules proved since. -/
structure Known where
  titles : Std.TreeMap Nat String := {}
  rules : Array Rule := #[]
  deriving Inhabited

inductive Entry where
  | title (id : Nat) (title : String)
  | rule (rule : Rule)
  deriving Inhabited

def Known.add (known : Known) : Entry → Known
  | .title id title => { known with titles := known.titles.insert id title }
  | .rule rule => { known with rules := known.rules.push rule }

initialize known : SimplePersistentEnvExtension Entry Known ←
  registerSimplePersistentEnvExtension {
    addEntryFn := Known.add
    addImportedFn := fun modules => modules.foldl (init := {}) fun s m => m.foldl Known.add s }

/-- Lean's own three axioms. -/
def allowedAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

/-- `DEC188_every_name_…` from the id and the sentence. -/
def theoremName (id : Nat) (sentence : String) : Name :=
  let words := sentence.map (fun c => if c.isAlphanum then c else ' ')
    |>.splitOn " " |>.filter (· ≠ "")
  .mkSimple s!"DEC{id}_{"_".intercalate words}"

/-- Reads the contract's decisions, so that `decision` refuses a number that isn't one. -/
elab "contract_from " file:str : command => do
  let path := (System.FilePath.mk (← getFileName)).parent.getD "." / file.getString
  let text ← try IO.FS.readFile path catch _ => throwErrorAt file "can't read the contract's decisions from {path}"
  let read : Except String (Array (Nat × String)) := do
    (← (← Json.parse text).getArr?).mapM fun d =>
      return (← d.getObjValAs? Nat "id", ← d.getObjValAs? String "title")
  match read with
  | .error why => throwErrorAt file "{path} isn't a list of decisions: {why}"
  | .ok decisions => for (id, title) in decisions do modifyEnv (known.addEntry · (.title id title))

/-- What the search for a breaking input came to. -/
inductive Search where
  | broke (values : String)
  | held
  | untried

/-- Asks Plausible for an input that breaks the statement, as lines of `name := value`. -/
def counterexample? (sig : TSyntax ``Parser.Command.declSig) : CommandElabM Search := do
  let before ← get
  try
    withScope (fun s => { s with opts := s.opts.setBool `Elab.async false }) do
      elabCommand (← `(theorem $(mkIdent `tried) $sig := by plausible (config := { numInst := 20000, randomSeed := some 188 })))
    let mut found := .untried
    for m in (← get).messages.toList do
      let text ← m.data.toString
      if (text.splitOn "Found a counter-example!").length > 1 then
        found := .broke <| "\n".intercalate <| text.splitOn "\n" |>.filter (fun l => (l.splitOn ":= ").length > 1)
          |>.map (fun l => "    " ++ l.trimAscii.toString)
      else if (text.splitOn "Unable to find a counter-example").length > 1 then found := .held
    set before
    return found
  catch _ => set before; return .untried

/--
`decision 188 "every name reads back to its number" (n : Int) : … := by …` is the theorem
`DEC188_every_name_reads_back_to_its_number`, listed under decision 188.
-/
syntax (name := decisionCmd) (docComment)? "decision " num (ppSpace str)? declSig declVal : command

@[command_elab decisionCmd] def elabDecision : CommandElab := fun stx => do
  let `($[$doc?:docComment]? decision $id:num $[$sentence?:str]? $sig:declSig $val:declVal) := stx
    | throwUnsupportedSyntax
  let state := known.getState (← getEnv)
  let n := id.getNat
  let some title := state.titles.get? n
    | throwErrorAt id "the contract has no decision {n}"
  let some sentence := sentence?
    | throwErrorAt id "decision {n} needs a sentence saying what holds, in quotes after its number:\n  decision {n} \"every name reads back to its number\" …"
  let said := sentence.getString
  if (said.splitOn " ").length < 3 || said.endsWith "." then
    throwErrorAt sentence "\"{said}\" isn't a sentence a reader can follow: use three words or more, with no full stop"
  let some doc := doc?
    | throwErrorAt sentence "decision {n}, \"{said}\", needs a doc comment above it: say why it matters to someone reading a failure"
  let name := theoremName n said
  if (← getEnv).contains name then
    throwErrorAt sentence "decision {n} already has a rule saying \"{said}\""
  let ident := mkIdentFrom sentence name
  -- Elaborate on this thread with the messages set aside, so a failure can open in plain words.
  let before := (← get).messages
  modify ({ · with messages := {} })
  withScope (fun s => { s with opts := s.opts.setBool `Elab.async false }) do
    elabCommand (← `($doc:docComment public theorem $ident $sig $val))
  let mut said? := (← get).messages
  modify ({ · with messages := before })
  let axioms ← if (← getEnv).contains name then liftCoreM (collectAxioms name) else pure #[``sorryAx]
  let extra := axioms.filter (!allowedAxioms.contains ·)
  let failed := said?.hasErrors || !extra.isEmpty
  let isSorry (m : Message) := m.kind == `hasSorry
  let other := said?.toList.any fun m => m.severity == .error && !isSorry m
  if failed then
    let found? ← if other then counterexample? sig else pure .untried
    let why : MessageData :=
      if other then
        match found? with
        | .broke "" => m!"The rule is FALSE for the model as written, and it has no input to vary."
        | .broke found => m!"The rule is FALSE for the model as written. For example, it breaks for:\n{found}"
        | .held => m!"20,000 inputs tried and none breaks it. Either the proof needs more steps, or the rule is false for an input that's rarer than that."
        | .untried => m!"The rule can't be tried on inputs as it is written, so it may be false or the proof may need more steps."
      else if extra.contains ``sorryAx then m!"The proof is unfinished: it says `sorry` where a step is missing."
      else m!"The proof runs compiled code (`native_decide` or `bv_decide`) that Lean's kernel doesn't check."
    logErrorAt sentence m!"NOT PROVED  decision {n}, {title}\n  rule: {said}\n  {why}"
    said? := { said? with unreported := said?.unreported.filter (!isSorry ·) }
  modify fun s => { s with messages := s.messages ++ said? }
  let line := (← getFileMap).toPosition (sentence.raw.getPos?.getD 0) |>.line
  let file := "/".intercalate ((← getMainModule).components.map toString) ++ ".lean"
  modifyEnv (known.addEntry · (.rule ⟨n, said, name, doc.getDocString.trimAscii.toString, file, line, !failed⟩))

/-- Stops the build when a decision has no proved rule, or a `DEC…` theorem was written without
`decision`. -/
elab "every_decision_has_a_proof" : command => do
  let env ← getEnv
  let state := known.getState env
  for (id, title) in state.titles do
    let proved := state.rules.any fun r => r.id == id && r.proved
    unless proved do logError m!"decision {id}, {title}, has no proved rule"
  for (name, info) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    -- A theorem that isn't public has the file's name in front of its own.
    let own := (privateToUserName? name).getD name
    if info.isTheorem && !own.isInternalDetail && own.toString.startsWith "DEC" then
      unless state.rules.any (·.theoremName == name) do
        logError m!"{own} isn't listed: write it with `decision`, not `theorem`"

/-- The report for a program: every rule, with its theorem's name, statement and axioms. -/
elab "decisions_json%" : term => do
  let state := known.getState (← getEnv)
  let rules ← state.rules.mapM fun r => do
    let axioms ← collectAxioms r.theoremName
    let statement ← Meta.ppExpr (← getConstInfo r.theoremName).type
    return Json.mkObj [
      ("decision", r.id), ("title", state.titles.get! r.id), ("rule", r.sentence),
      ("why", r.why),
      ("theorem", r.theoremName.toString), ("statement", statement.pretty),
      ("axioms", toJson (axioms.map toString)), ("file", r.file), ("line", r.line)]
  return toExpr (Json.arr rules).compress

/-- The report for a person: each decision, and its rules in words. -/
elab "decisions_text%" : term => do
  let state := known.getState (← getEnv)
  let mut out := ""
  for (id, title) in state.titles do
    let rules := state.rules.filter (·.id == id)
    out := out ++ s!"decision {id}, {title}\n"
    for r in rules do
      out := out ++ s!"  proved  {r.shown}\n          {" ".intercalate ((r.why.splitOn "\n").map (·.trimAscii.toString))}\n          {r.file}:{r.line}\n"
    out := out ++ "\n"
  return toExpr (out ++ "Proved means it holds for every input: Lean's kernel checked each proof, with no step\nskipped and nothing assumed beyond Lean's own three axioms.")

/-- The rules proved for one decision, for a model's first line. -/
elab "rules_of% " id:num : term => do
  let state := known.getState (← getEnv)
  let rules := state.rules.filter fun r => r.id == id.getNat && r.proved
  if rules.isEmpty then throwErrorAt id "decision {id.getNat} has no proved rule"
  return toExpr (rules.toList.map (·.shown))

end Contract
