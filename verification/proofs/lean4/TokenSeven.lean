/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

The seven-value candidate of experiment X-PF1, Lean leg, re-proved.

Source of truth: verification/proofs/agda/TokenSeven.agda. This file
restates the same definitions, clause for clause, and proves the same
theorems again; it is not a translation. What that file says is not proved
(freeness of the lattice; whether any use of a token tells the members of a
fibre apart) is not proved here.

Correspondence choices:
- The Agda file imports TokenLattice. The Lean gate runs `lean` on one file
  and writes no `.olean`, so an `import` of TokenLattice.lean cannot be
  resolved. The first namespace below is instead a verbatim copy of the
  declarations of TokenLattice.lean that this file uses.
- Agda's subscript 7 is a plain 7; its meet and join of seven values are
  `meet7` and `join7`, and the laws are named after them.
- Agda's `chain-𝟘`, `chain-𝟙`, `chain-∨` and `chain-∧` are `chain_zero`,
  `chain_one`, `chain_join` and `chain_meet`.
- `Fibre` has values in `Type`, as in Agda, so `fibres` is a `def`.
- Agda's own sum of two equations is Lean's `Or`.

Only Lean core is used: no `import`, no Mathlib, no `simp`, no `omega`.
-/

/-! ## Copied from TokenLattice.lean -/

namespace TokenLattice

inductive Token where
  | open' | argued | tested | postulated | proven

/-- Sequence: the weakest step. -/
def meet : Token → Token → Token
  | .open', .open' => .open'
  | .open', .argued => .open'
  | .open', .tested => .open'
  | .open', .postulated => .open'
  | .open', .proven => .open'
  | .argued, .open' => .open'
  | .argued, .argued => .argued
  | .argued, .tested => .argued
  | .argued, .postulated => .argued
  | .argued, .proven => .argued
  | .tested, .open' => .open'
  | .tested, .argued => .argued
  | .tested, .tested => .tested
  | .tested, .postulated => .tested
  | .tested, .proven => .tested
  | .postulated, .open' => .open'
  | .postulated, .argued => .argued
  | .postulated, .tested => .tested
  | .postulated, .postulated => .postulated
  | .postulated, .proven => .postulated
  | .proven, .open' => .open'
  | .proven, .argued => .argued
  | .proven, .tested => .tested
  | .proven, .postulated => .postulated
  | .proven, .proven => .proven

/-- Alternatives: the best attempt. -/
def join : Token → Token → Token
  | .open', .open' => .open'
  | .open', .argued => .argued
  | .open', .tested => .tested
  | .open', .postulated => .postulated
  | .open', .proven => .proven
  | .argued, .open' => .argued
  | .argued, .argued => .argued
  | .argued, .tested => .tested
  | .argued, .postulated => .postulated
  | .argued, .proven => .proven
  | .tested, .open' => .tested
  | .tested, .argued => .tested
  | .tested, .tested => .tested
  | .tested, .postulated => .postulated
  | .tested, .proven => .proven
  | .postulated, .open' => .postulated
  | .postulated, .argued => .postulated
  | .postulated, .tested => .postulated
  | .postulated, .postulated => .postulated
  | .postulated, .proven => .proven
  | .proven, .open' => .proven
  | .proven, .argued => .proven
  | .proven, .tested => .proven
  | .proven, .postulated => .proven
  | .proven, .proven => .proven

end TokenLattice

namespace TokenSeven

open TokenLattice

inductive Seven where
  | open7 | mixed | argued7 | tested7 | both | postulated7 | proven7

def meet7 : Seven → Seven → Seven
  | .open7, .open7 => .open7
  | .open7, .mixed => .open7
  | .open7, .argued7 => .open7
  | .open7, .tested7 => .open7
  | .open7, .both => .open7
  | .open7, .postulated7 => .open7
  | .open7, .proven7 => .open7
  | .mixed, .open7 => .open7
  | .mixed, .mixed => .mixed
  | .mixed, .argued7 => .mixed
  | .mixed, .tested7 => .mixed
  | .mixed, .both => .mixed
  | .mixed, .postulated7 => .mixed
  | .mixed, .proven7 => .mixed
  | .argued7, .open7 => .open7
  | .argued7, .mixed => .mixed
  | .argued7, .argued7 => .argued7
  | .argued7, .tested7 => .mixed
  | .argued7, .both => .argued7
  | .argued7, .postulated7 => .argued7
  | .argued7, .proven7 => .argued7
  | .tested7, .open7 => .open7
  | .tested7, .mixed => .mixed
  | .tested7, .argued7 => .mixed
  | .tested7, .tested7 => .tested7
  | .tested7, .both => .tested7
  | .tested7, .postulated7 => .tested7
  | .tested7, .proven7 => .tested7
  | .both, .open7 => .open7
  | .both, .mixed => .mixed
  | .both, .argued7 => .argued7
  | .both, .tested7 => .tested7
  | .both, .both => .both
  | .both, .postulated7 => .both
  | .both, .proven7 => .both
  | .postulated7, .open7 => .open7
  | .postulated7, .mixed => .mixed
  | .postulated7, .argued7 => .argued7
  | .postulated7, .tested7 => .tested7
  | .postulated7, .both => .both
  | .postulated7, .postulated7 => .postulated7
  | .postulated7, .proven7 => .postulated7
  | .proven7, .open7 => .open7
  | .proven7, .mixed => .mixed
  | .proven7, .argued7 => .argued7
  | .proven7, .tested7 => .tested7
  | .proven7, .both => .both
  | .proven7, .postulated7 => .postulated7
  | .proven7, .proven7 => .proven7

def join7 : Seven → Seven → Seven
  | .open7, .open7 => .open7
  | .open7, .mixed => .mixed
  | .open7, .argued7 => .argued7
  | .open7, .tested7 => .tested7
  | .open7, .both => .both
  | .open7, .postulated7 => .postulated7
  | .open7, .proven7 => .proven7
  | .mixed, .open7 => .mixed
  | .mixed, .mixed => .mixed
  | .mixed, .argued7 => .argued7
  | .mixed, .tested7 => .tested7
  | .mixed, .both => .both
  | .mixed, .postulated7 => .postulated7
  | .mixed, .proven7 => .proven7
  | .argued7, .open7 => .argued7
  | .argued7, .mixed => .argued7
  | .argued7, .argued7 => .argued7
  | .argued7, .tested7 => .both
  | .argued7, .both => .both
  | .argued7, .postulated7 => .postulated7
  | .argued7, .proven7 => .proven7
  | .tested7, .open7 => .tested7
  | .tested7, .mixed => .tested7
  | .tested7, .argued7 => .both
  | .tested7, .tested7 => .tested7
  | .tested7, .both => .both
  | .tested7, .postulated7 => .postulated7
  | .tested7, .proven7 => .proven7
  | .both, .open7 => .both
  | .both, .mixed => .both
  | .both, .argued7 => .both
  | .both, .tested7 => .both
  | .both, .both => .both
  | .both, .postulated7 => .postulated7
  | .both, .proven7 => .proven7
  | .postulated7, .open7 => .postulated7
  | .postulated7, .mixed => .postulated7
  | .postulated7, .argued7 => .postulated7
  | .postulated7, .tested7 => .postulated7
  | .postulated7, .both => .postulated7
  | .postulated7, .postulated7 => .postulated7
  | .postulated7, .proven7 => .proven7
  | .proven7, .open7 => .proven7
  | .proven7, .mixed => .proven7
  | .proven7, .argued7 => .proven7
  | .proven7, .tested7 => .proven7
  | .proven7, .both => .proven7
  | .proven7, .postulated7 => .proven7
  | .proven7, .proven7 => .proven7

/-! ## The seven values are a distributive lattice -/

theorem meet7_comm (a b : Seven) : meet7 a b = meet7 b a := by
  cases a <;> cases b <;> rfl

theorem meet7_assoc (a b c : Seven) : meet7 (meet7 a b) c = meet7 a (meet7 b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem meet7_idem (a : Seven) : meet7 a a = a := by cases a <;> rfl

theorem meet7_unit (a : Seven) : meet7 .proven7 a = a := by cases a <;> rfl

theorem meet7_zero (a : Seven) : meet7 .open7 a = .open7 := by cases a <;> rfl

theorem join7_comm (a b : Seven) : join7 a b = join7 b a := by
  cases a <;> cases b <;> rfl

theorem join7_assoc (a b c : Seven) : join7 (join7 a b) c = join7 a (join7 b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join7_idem (a : Seven) : join7 a a = a := by cases a <;> rfl

theorem join7_unit (a : Seven) : join7 .open7 a = a := by cases a <;> rfl

theorem absorb_meet7_join7 (a b : Seven) : meet7 a (join7 a b) = a := by
  cases a <;> cases b <;> rfl

theorem absorb_join7_meet7 (a b : Seven) : join7 a (meet7 a b) = a := by
  cases a <;> cases b <;> rfl

theorem meet7_distrib_join7 (a b c : Seven) :
    meet7 a (join7 b c) = join7 (meet7 a b) (meet7 a c) := by
  cases a <;> cases b <;> cases c <;> rfl

/-! ## The link to the chain -/

def chain : Seven → Token
  | .proven7 => .proven
  | .postulated7 => .postulated
  | .both => .tested
  | .tested7 => .tested
  | .argued7 => .argued
  | .mixed => .argued
  | .open7 => .open'

theorem chain_zero : chain .open7 = .open' := rfl

theorem chain_one : chain .proven7 = .proven := rfl

theorem chain_join (a b : Seven) : chain (join7 a b) = join (chain a) (chain b) := by
  cases a <;> cases b <;> rfl

theorem chain_meet (a b : Seven) : chain (meet7 a b) = meet (chain a) (chain b) := by
  cases a <;> cases b <;> rfl

theorem forgets_mixed : chain .mixed = chain .argued7 := rfl

theorem forgets_both : chain .both = chain .tested7 := rfl

theorem mixed_ne_argued : Seven.mixed = .argued7 → False :=
  fun h => Seven.noConfusion h

theorem both_ne_tested : Seven.both = .tested7 → False :=
  fun h => Seven.noConfusion h

/-- The two fibres with more than one member, and no other. -/
inductive Fibre : Seven → Seven → Type where
  | same {a} : Fibre a a
  | ma : Fibre .mixed .argued7
  | am : Fibre .argued7 .mixed
  | bt : Fibre .both .tested7
  | tb : Fibre .tested7 .both

def fibres (a b : Seven) (h : chain a = chain b) : Fibre a b := by
  cases a <;> cases b <;>
    first
      | exact Fibre.same | exact Fibre.ma | exact Fibre.am
      | exact Fibre.bt | exact Fibre.tb | exact Token.noConfusion h

/-- Not a chain: argued and tested are incomparable in the seven values. -/
theorem not_a_chain :
    (meet7 .argued7 .tested7 = .argued7) ∨ (meet7 .argued7 .tested7 = .tested7) → False
  | .inl h => Seven.noConfusion h
  | .inr h => Seven.noConfusion h

end TokenSeven
