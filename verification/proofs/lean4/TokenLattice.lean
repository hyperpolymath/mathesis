/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

The token lattice (statement S-1), Lean leg, re-proved.

Source of truth: verification/proofs/agda/TokenLattice.agda. This file
restates the same definitions, clause for clause, and proves the same
theorems again; it is not a translation. What that file says is not proved
(the match with the kernel's own MinMax) is not proved here.

Correspondence choices:
- Agda's meet, join and order are `meet`, `join` and `le`; its `open` token
  (with a prime) is `open'`.
- Agda's own lists and append are Lean's `List` and `++`.
- Agda's `min`, `max` and the two MinMax operations are `gmin`, `gmax`,
  `oplus` and `otimes`, defined here, not Lean's.
- Agda's `Perm` is a relation in `Prop` here.

Only Lean core is used: no `import`, no Mathlib, no `simp`, no `omega`.
-/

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

/-! ## Row 2: the meet and the join are lawful -/

theorem meet_comm (a b : Token) : meet a b = meet b a := by
  cases a <;> cases b <;> rfl

theorem meet_assoc (a b c : Token) : meet (meet a b) c = meet a (meet b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem meet_idem (a : Token) : meet a a = a := by cases a <;> rfl

theorem meet_unit (a : Token) : meet .proven a = a := by cases a <;> rfl

theorem meet_zero (a : Token) : meet .open' a = .open' := by cases a <;> rfl

theorem join_comm (a b : Token) : join a b = join b a := by
  cases a <;> cases b <;> rfl

theorem join_assoc (a b c : Token) : join (join a b) c = join a (join b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_idem (a : Token) : join a a = a := by cases a <;> rfl

theorem join_unit (a : Token) : join .open' a = a := by cases a <;> rfl

theorem absorb_meet_join (a b : Token) : meet a (join a b) = a := by
  cases a <;> cases b <;> rfl

theorem absorb_join_meet (a b : Token) : join a (meet a b) = a := by
  cases a <;> cases b <;> rfl

theorem meet_distrib_join (a b c : Token) :
    meet a (join b c) = join (meet a b) (meet a c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_distrib_meet (a b c : Token) :
    join a (meet b c) = meet (join a b) (join a c) := by
  cases a <;> cases b <;> cases c <;> rfl

/-- The order of the chain: a is at most b when the weakest of the two is a. -/
def le (a b : Token) : Prop := meet a b = a

theorem meet_proven_argued : meet .proven .argued = .argued := rfl

/-- The falsifier of row 2 is refuted. -/
theorem falsifier_row2 : meet .proven .argued = .proven → False :=
  fun h => Token.noConfusion h

/-- Row 7, one direction: a weakest step never raises a level. -/
theorem meet_lower (a b : Token) : le (meet a b) a := by
  cases a <;> cases b <;> exact Eq.refl _

/-- The weakest step is monotone. -/
theorem meet_mono (a b c : Token) (h : le a b) : le (meet a c) (meet b c) := by
  cases a <;> cases b <;> cases c <;>
    first | exact Eq.refl _ | exact Token.noConfusion h

/-! ## Row 12: the status fold over attempts is the join -/

def fold : List Token → Token
  | [] => .open'
  | x :: xs => join x (fold xs)

theorem fold_app : ∀ xs ys : List Token, fold (xs ++ ys) = join (fold xs) (fold ys)
  | [], ys => (join_unit (fold ys)).symm
  | x :: xs, ys =>
    (congrArg (join x) (fold_app xs ys)).trans (join_assoc x (fold xs) (fold ys)).symm

theorem fold_swap (x y : Token) (xs : List Token) :
    fold (x :: y :: xs) = fold (y :: x :: xs) :=
  (join_assoc x y (fold xs)).symm.trans
    ((congrArg (fun t => join t (fold xs)) (join_comm x y)).trans
      (join_assoc y x (fold xs)))

theorem fold_repeat (x : Token) (xs : List Token) :
    fold (x :: x :: xs) = fold (x :: xs) :=
  (join_assoc x x (fold xs)).symm.trans
    (congrArg (fun t => join t (fold xs)) (join_idem x))

/-- Permutations, generated by adjacent swaps. -/
inductive Perm : List Token → List Token → Prop where
  | p_refl {xs} : Perm xs xs
  | p_prep {xs ys} (x) : Perm xs ys → Perm (x :: xs) (x :: ys)
  | p_swap {xs} (x y) : Perm (x :: y :: xs) (y :: x :: xs)
  | p_trans {xs ys zs} : Perm xs ys → Perm ys zs → Perm xs zs

/-- Two orders of one fold give one status: the falsifier of row 12 is
    refuted. -/
theorem fold_perm {xs ys : List Token} (p : Perm xs ys) : fold xs = fold ys := by
  induction p with
  | p_refl => rfl
  | p_prep x _ ih => exact congrArg (join x) ih
  | p_swap x y => exact fold_swap x y _
  | p_trans _ _ ihp ihq => exact ihp.trans ihq

theorem fold_app_comm (xs ys : List Token) : fold (xs ++ ys) = fold (ys ++ xs) :=
  (fold_app xs ys).trans ((join_comm (fold xs) (fold ys)).trans (fold_app ys xs).symm)

theorem fold_app_idem (xs : List Token) : fold (xs ++ xs) = fold xs :=
  (fold_app xs xs).trans (join_idem (fold xs))

/-! ## S-1: an injective strict map into a local copy of MinMax -/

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

theorem grade_zero : grade .open' = .inf := rfl

theorem grade_one : grade .proven = .fin 0 := rfl

theorem grade_join (a b : Token) : grade (join a b) = oplus (grade a) (grade b) := by
  cases a <;> cases b <;> rfl

theorem grade_meet (a b : Token) : grade (meet a b) = otimes (grade a) (grade b) := by
  cases a <;> cases b <;> rfl

/-- A left inverse of `grade`, used only to prove `grade_injective`: Lean's
    `cases` on an equation of numerals would use `propext`. -/
def ungrade : Grade → Token
  | .inf => .open'
  | .fin 0 => .proven
  | .fin 1 => .postulated
  | .fin 2 => .tested
  | .fin (_ + 3) => .argued

theorem ungrade_grade (a : Token) : ungrade (grade a) = a := by cases a <;> rfl

theorem grade_injective (a b : Token) (h : grade a = grade b) : a = b :=
  (ungrade_grade a).symm.trans ((congrArg ungrade h).trans (ungrade_grade b))

end TokenLattice
