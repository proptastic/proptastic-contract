module
import Rules
import Contract

/-!
`lake exe report` lists every decision modelled and what's proved of it, in words. With `--json` it's
for a program: each rule with its theorem's name, its statement and the axioms its proof uses.
-/

public def main (args : List String) : IO Unit :=
  IO.println (if args.contains "--json" then decisions_json% else decisions_text%)
