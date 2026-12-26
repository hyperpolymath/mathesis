/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

Positive evaluation is monotone (statement S-2), Lean leg, re-proved.

Source of truth: verification/proofs/agda/TokenMonotone.agda. This file
restates the same definitions and proves the same theorems again; it is not
a translation. What that file says is not proved (that the kernel's ordered
resource algebra is an instance) is not proved here.

Correspondence choices:
- The Agda file imports TokenLattice. The Lean gate runs `lean` on one file
  and writes no `.olean`, so an `import` of TokenLattice.lean cannot be
  resolved. The first namespace below is instead a verbatim copy of the
  declarations of TokenLattice.lean that this file uses, each proved again.
- The fields of `OrderedAlgebra` are `Carrier`, `prec`, `oplus`, `otimes`,
  `oplus_mono` and `otimes_mono`. Agda's order field has values in `Set`;
  `prec` has values in `Prop`, as `le` does.
- Agda's module `Positive` is dropped: `eval` and `eval_mono` take the
  algebra as their first argument.
- Agda's `⊓-mono₂`, `⊔-mono₂`, `≤-antisym` and `≤-resp` are `meet_mono2`,
  `join_mono2`, `le_antisym` and `le_resp`.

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

theorem meet_idem (a : Token) : meet a a = a := by cases a <;> rfl

theorem join_assoc (a b c : Token) : join (join a b) c = join a (join b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join_unit (a : Token) : join .open' a = a := by cases a <;> rfl

/-- The order of the chain: a is at most b when the weakest of the two is a. -/
def le (a b : Token) : Prop := meet a b = a

def fold : List Token → Token
  | [] => .open'
  | x :: xs => join x (fold xs)

theorem fold_app : ∀ xs ys : List Token, fold (xs ++ ys) = join (fold xs) (fold ys)
  | [], ys => (join_unit (fold ys)).symm
  | x :: xs, ys =>
    (congrArg (join x) (fold_app xs ys)).trans (join_assoc x (fold xs) (fold ys)).symm

end TokenLattice

namespace TokenMonotone

open TokenLattice

structure OrderedAlgebra where
  Carrier : Type
  prec : Carrier → Carrier → Prop
  oplus : Carrier → Carrier → Carrier
  otimes : Carrier → Carrier → Carrier
  oplus_mono : ∀ {a b c d}, prec a b → prec c d → prec (oplus a c) (oplus b d)
  otimes_mono : ∀ {a b c d}, prec a b → prec c d → prec (otimes a c) (otimes b d)

/-- Positive expressions: atoms, alternatives and sequence, nothing else. -/
inductive Expr (V : Type) where
  | atom : V → Expr V
  | alt : Expr V → Expr V → Expr V
  | seq : Expr V → Expr V → Expr V

def eval (A : OrderedAlgebra) {V : Type} (ρ : V → A.Carrier) : Expr V → A.Carrier
  | .atom v => ρ v
  | .alt e f => A.oplus (eval A ρ e) (eval A ρ f)
  | .seq e f => A.otimes (eval A ρ e) (eval A ρ f)

theorem eval_mono (A : OrderedAlgebra) {V : Type} (ρ σ : V → A.Carrier)
    (h : ∀ v, A.prec (ρ v) (σ v)) : ∀ e, A.prec (eval A ρ e) (eval A σ e)
  | .atom v => h v
  | .alt e f => A.oplus_mono (eval_mono A ρ σ h e) (eval_mono A ρ σ h f)
  | .seq e f => A.otimes_mono (eval_mono A ρ σ h e) (eval_mono A ρ σ h f)

/-! ## The tokens: both operations are monotone in both arguments -/

theorem meet_mono2 (a b c d : Token) (h : le a b) (k : le c d) :
    le (meet a c) (meet b d) := by
  cases a <;> cases b <;> cases c <;> cases d <;>
    first | exact Eq.refl _ | exact Token.noConfusion h | exact Token.noConfusion k

theorem join_mono2 (a b c d : Token) (h : le a b) (k : le c d) :
    le (join a c) (join b d) := by
  cases a <;> cases b <;> cases c <;> cases d <;>
    first | exact Eq.refl _ | exact Token.noConfusion h | exact Token.noConfusion k

theorem le_antisym (a b : Token) (h : le a b) (k : le b a) : a = b := by
  cases a <;> cases b <;>
    first | exact Eq.refl _ | exact Token.noConfusion h | exact Token.noConfusion k

/-- A new attempt does not lower a folded status. -/
theorem join_upper (a b : Token) : le a (join b a) := by
  cases a <;> cases b <;> exact Eq.refl _

theorem attempt_never_lowers (x : Token) (xs : List Token) :
    le (fold xs) (fold (x :: xs)) :=
  join_upper (fold xs) x

def tokenAlgebra : OrderedAlgebra where
  Carrier := Token
  prec := le
  oplus := join
  otimes := meet
  oplus_mono := fun {a b c d} => join_mono2 a b c d
  otimes_mono := fun {a b c d} => meet_mono2 a b c d

theorem token_eval_mono {V : Type} (ρ σ : V → Token) (h : ∀ v, le (ρ v) (σ v)) :
    ∀ e, le (eval tokenAlgebra ρ e) (eval tokenAlgebra σ e) :=
  eval_mono tokenAlgebra ρ σ h

/-- The falsifier of S-2 is refuted: values in the opposite order can only
    be equal. -/
theorem falsifier_S_2 {V : Type} (ρ σ : V → Token) (h : ∀ v, le (ρ v) (σ v))
    (e : Expr V) (ge : le (eval tokenAlgebra σ e) (eval tokenAlgebra ρ e)) :
    eval tokenAlgebra ρ e = eval tokenAlgebra σ e :=
  le_antisym _ _ (token_eval_mono ρ σ h e) ge

/-! ## Row 7: retraction never raises a level -/

theorem le_resp {a a' b b' : Token} (p : a = a') (q : b = b') (r : le a' b') :
    le a b := by
  subst p; subst q; exact r

/-- Withdrawing one attempt, at any position, never raises the folded
    status. -/
theorem retraction_never_raises (xs : List Token) (x : Token) (ys : List Token) :
    le (fold (xs ++ ys)) (fold (xs ++ x :: ys)) :=
  le_resp (fold_app xs ys) (fold_app xs (x :: ys))
    (join_mono2 (fold xs) (fold xs) (fold ys) (join x (fold ys))
      (meet_idem (fold xs)) (join_upper (fold ys) x))

end TokenMonotone
