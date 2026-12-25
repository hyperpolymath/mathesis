/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

Statement S-1 in packaged form, Lean leg, re-proved: the five status tokens
are a resource algebra that is a dioid in which zero annihilates, and `grade`
is a strict morphism into the MinMax signature.

Source of truth: verification/proofs/agda/TokenAlgebra.agda. This file
restates the same definitions and proves the same theorems again; it is not a
translation. What that file says is not proved (that these local records
match the kernel's, field for field; the direction of the kernel's induced
order; that MinMax itself satisfies the laws) is not proved here.

Correspondence choices:
- The Agda file imports TokenLattice. The Lean gate runs `lean` on one file
  and writes no `.olean`, so an `import` of TokenLattice.lean cannot be
  resolved. The first namespace below is instead a verbatim copy of the
  declarations of TokenLattice.lean that this file uses.
- The fields of `Signature` are `Carrier`, `plus` (alternatives), `times`
  (sequence), `zero` and `one`. The law fields are named after them, with
  `_l` and `_r` for Agda's superscripts.
- `ResourceAlgebra`, `Dioid` and `Annihilating` have only equations as
  fields, and are in `Prop` here. `Hom` carries its map and is in `Type`, so
  `grade_hom` is a `def`.
- Agda's names for the two directions of the induced order are `le_to_join`
  and `join_to_le`.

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

theorem meet_comm (a b : Token) : meet a b = meet b a := by
  cases a <;> cases b <;> rfl

theorem meet_assoc (a b c : Token) : meet (meet a b) c = meet a (meet b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem meet_unit (a : Token) : meet .proven a = a := by cases a <;> rfl

theorem meet_zero (a : Token) : meet .open' a = .open' := by cases a <;> rfl

theorem join_comm (a b : Token) : join a b = join b a := by
  cases a <;> cases b <;> rfl

theorem join_assoc (a b c : Token) : join (join a b) c = join a (join b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_idem (a : Token) : join a a = a := by cases a <;> rfl

theorem join_unit (a : Token) : join .open' a = a := by cases a <;> rfl

theorem meet_distrib_join (a b c : Token) :
    meet a (join b c) = join (meet a b) (meet a c) := by
  cases a <;> cases b <;> cases c <;> rfl

/-- The order of the chain: a is at most b when the weakest of the two is a. -/
def le (a b : Token) : Prop := meet a b = a

inductive Grade where
  | fin (n : Nat)
  | inf

def gmin : Nat → Nat → Nat
  | 0, _ => 0
  | _ + 1, 0 => 0
  | m + 1, n + 1 => gmin m n + 1

def gmax : Nat → Nat → Nat
  | 0, n => n
  | m + 1, 0 => m + 1
  | m + 1, n + 1 => gmax m n + 1

/-- Alternatives in MinMax: the minimum ("the better path"). -/
def oplus : Grade → Grade → Grade
  | .fin m, .fin n => .fin (gmin m n)
  | .fin m, .inf => .fin m
  | .inf, g => g

/-- Sequence in MinMax: the maximum ("the worst hop"). -/
def otimes : Grade → Grade → Grade
  | .fin m, .fin n => .fin (gmax m n)
  | .fin _, .inf => .inf
  | .inf, _ => .inf

def grade : Token → Grade
  | .proven => .fin 0
  | .postulated => .fin 1
  | .tested => .fin 2
  | .argued => .fin 3
  | .open' => .inf

theorem grade_join (a b : Token) : grade (join a b) = oplus (grade a) (grade b) := by
  cases a <;> cases b <;> rfl

theorem grade_meet (a b : Token) : grade (meet a b) = otimes (grade a) (grade b) := by
  cases a <;> cases b <;> rfl

end TokenLattice

namespace TokenAlgebra

open TokenLattice

theorem cong2 {A B C : Type} (f : A → B → C) {a a' : A} {b b' : B}
    (h : a = a') (k : b = b') : f a b = f a' b' := by
  cases h; cases k; rfl

structure Signature where
  Carrier : Type
  plus : Carrier → Carrier → Carrier
  times : Carrier → Carrier → Carrier
  zero : Carrier
  one : Carrier

structure ResourceAlgebra (S : Signature) : Prop where
  plus_assoc : ∀ a b c, S.plus (S.plus a b) c = S.plus a (S.plus b c)
  plus_comm : ∀ a b, S.plus a b = S.plus b a
  plus_idem : ∀ a, S.plus a a = a
  plus_unit_l : ∀ a, S.plus S.zero a = a
  times_assoc : ∀ a b c, S.times (S.times a b) c = S.times a (S.times b c)
  times_unit_l : ∀ a, S.times S.one a = a
  times_unit_r : ∀ a, S.times a S.one = a

structure Dioid (S : Signature) : Prop where
  distrib_l : ∀ a b c, S.times a (S.plus b c) = S.plus (S.times a b) (S.times a c)
  distrib_r : ∀ a b c, S.times (S.plus b c) a = S.plus (S.times b a) (S.times c a)

structure Annihilating (S : Signature) : Prop where
  zero_l : ∀ a, S.times S.zero a = S.zero
  zero_r : ∀ a, S.times a S.zero = S.zero

structure Hom (S T : Signature) where
  map : S.Carrier → T.Carrier
  map_plus : ∀ a b, map (S.plus a b) = T.plus (map a) (map b)
  map_times : ∀ a b, map (S.times a b) = T.times (map a) (map b)
  map_zero : map S.zero = T.zero
  map_one : map S.one = T.one

/-! ## The tokens -/

def tokenSig : Signature where
  Carrier := Token
  plus := join
  times := meet
  zero := .open'
  one := .proven

def minMaxSig : Signature where
  Carrier := Grade
  plus := oplus
  times := otimes
  zero := .inf
  one := .fin 0

theorem token_algebra : ResourceAlgebra tokenSig where
  plus_assoc := join_assoc
  plus_comm := join_comm
  plus_idem := join_idem
  plus_unit_l := join_unit
  times_assoc := meet_assoc
  times_unit_l := meet_unit
  times_unit_r := fun a => (meet_comm a .proven).trans (meet_unit a)

theorem token_dioid : Dioid tokenSig where
  distrib_l := meet_distrib_join
  distrib_r := fun a b c =>
    (meet_comm (join b c) a).trans
      ((meet_distrib_join a b c).trans
        (cong2 join (meet_comm a b) (meet_comm a c)))

theorem token_annihilating : Annihilating tokenSig where
  zero_l := meet_zero
  zero_r := fun a => (meet_comm a .open').trans (meet_zero a)

def grade_hom : Hom tokenSig minMaxSig where
  map := grade
  map_plus := grade_join
  map_times := grade_meet
  map_zero := rfl
  map_one := rfl

/-! ## The order induced by the alternatives is the token order -/

theorem le_to_join (a b : Token) (h : le a b) : join a b = b := by
  cases a <;> cases b <;>
    first | exact Eq.refl _ | exact Token.noConfusion h

theorem join_to_le (a b : Token) (h : join a b = b) : le a b := by
  cases a <;> cases b <;>
    first | exact Eq.refl _ | exact Token.noConfusion h

end TokenAlgebra
