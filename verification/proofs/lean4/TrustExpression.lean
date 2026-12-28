/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

Trust expressions, Lean leg, re-proved.

Source of truth: verification/proofs/agda/TrustExpression.agda. This file
restates the same definitions and proves the same theorems again; it is not a
translation. What that file says is not proved is not proved here.

Correspondence choices:
- The Agda file imports TokenLattice, TokenSeven and TokenMonotone. The Lean
  gate runs `lean` on one file and writes no `.olean`, so an `import` cannot
  be resolved. The first three namespaces below are copies of the
  declarations of those Lean files that this file uses.
- Agda's `_and_`, `_or_` and `not` are Lean core's `and`, `or` and `not` on
  `Bool`; the lemmas about them are proved here.
- `Preorder`, `IsLattice` and `DistributiveLattice` are structures in `Prop`.
- Agda's module `Decide` is a namespace whose declarations take the `DecEq`
  first; its inner module takes the algebra, its laws and the grading.
- Agda's module `FromEquations` is the structure `Equations` and the
  namespace of its consequences.
- The naturals' `max` and `plus` are `cmax` and `gplus`, defined here.
- Case analysis replaces Agda's `everyAssumption` and `all₃`.

Only Lean core is used: no `import`, no Mathlib, no `simp`, no `omega`.
-/

/-! ## Copied from TokenLattice.lean -/

namespace TokenLattice

inductive Token where
  | open' | argued | tested | postulated | proven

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

theorem meet_idem (a : Token) : meet a a = a := by cases a <;> rfl

theorem join_comm (a b : Token) : join a b = join b a := by
  cases a <;> cases b <;> rfl

theorem absorb_meet_join (a b : Token) : meet a (join a b) = a := by
  cases a <;> cases b <;> rfl

theorem meet_distrib_join (a b c : Token) :
    meet a (join b c) = join (meet a b) (meet a c) := by
  cases a <;> cases b <;> cases c <;> rfl

def le (a b : Token) : Prop := meet a b = a

end TokenLattice

/-! ## Copied from TokenSeven.lean -/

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

theorem meet7_comm (a b : Seven) : meet7 a b = meet7 b a := by
  cases a <;> cases b <;> rfl

theorem meet7_assoc (a b c : Seven) : meet7 (meet7 a b) c = meet7 a (meet7 b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem meet7_idem (a : Seven) : meet7 a a = a := by cases a <;> rfl

theorem join7_comm (a b : Seven) : join7 a b = join7 b a := by
  cases a <;> cases b <;> rfl

theorem absorb_meet7_join7 (a b : Seven) : meet7 a (join7 a b) = a := by
  cases a <;> cases b <;> rfl

theorem meet7_distrib_join7 (a b c : Seven) :
    meet7 a (join7 b c) = join7 (meet7 a b) (meet7 a c) := by
  cases a <;> cases b <;> cases c <;> rfl

def chain : Seven → Token
  | .proven7 => .proven
  | .postulated7 => .postulated
  | .both => .tested
  | .tested7 => .tested
  | .argued7 => .argued
  | .mixed => .argued
  | .open7 => .open'

end TokenSeven

/-! ## Copied from TokenMonotone.lean -/

namespace TokenMonotone

open TokenLattice

structure OrderedAlgebra where
  Carrier : Type
  prec : Carrier → Carrier → Prop
  oplus : Carrier → Carrier → Carrier
  otimes : Carrier → Carrier → Carrier
  oplus_mono : ∀ {a b c d}, prec a b → prec c d → prec (oplus a c) (oplus b d)
  otimes_mono : ∀ {a b c d}, prec a b → prec c d → prec (otimes a c) (otimes b d)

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

theorem meet_mono2 (a b c d : Token) (h : le a b) (k : le c d) :
    le (meet a c) (meet b d) := by
  cases a <;> cases b <;> cases c <;> cases d <;>
    first | exact Eq.refl _ | exact Token.noConfusion h | exact Token.noConfusion k

theorem join_mono2 (a b c d : Token) (h : le a b) (k : le c d) :
    le (join a c) (join b d) := by
  cases a <;> cases b <;> cases c <;> cases d <;>
    first | exact Eq.refl _ | exact Token.noConfusion h | exact Token.noConfusion k

def tokenAlgebra : OrderedAlgebra where
  Carrier := Token
  prec := le
  oplus := join
  otimes := meet
  oplus_mono := fun {a b c d} => join_mono2 a b c d
  otimes_mono := fun {a b c d} => meet_mono2 a b c d

end TokenMonotone

namespace TrustExpression

open TokenLattice TokenSeven TokenMonotone

/-! ## The hypotheses: a preorder, and a distributive lattice -/

structure Preorder (A : OrderedAlgebra) : Prop where
  refl : ∀ a, A.prec a a
  trans : ∀ {a b c}, A.prec a b → A.prec b c → A.prec a c

structure IsLattice (A : OrderedAlgebra) : Prop where
  upper_l : ∀ a b, A.prec a (A.oplus a b)
  upper_r : ∀ a b, A.prec b (A.oplus a b)
  least : ∀ {a b c}, A.prec a c → A.prec b c → A.prec (A.oplus a b) c
  lower_l : ∀ a b, A.prec (A.otimes a b) a
  lower_r : ∀ a b, A.prec (A.otimes a b) b
  greatest : ∀ {a b c}, A.prec c a → A.prec c b → A.prec c (A.otimes a b)

structure DistributiveLattice (A : OrderedAlgebra) : Prop where
  isLattice : IsLattice A
  distrib : ∀ a b c,
    A.prec (A.otimes a (A.oplus b c)) (A.oplus (A.otimes a b) (A.otimes a c))

/-! ## Scenarios: evaluation in the two truth values -/

theorem and_intro : ∀ {a b : Bool}, a = true → b = true → and a b = true
  | true, _, _, q => q

theorem and_left : ∀ (a : Bool) {b : Bool}, and a b = true → a = true
  | true, _, _ => rfl

theorem and_right : ∀ (a : Bool) {b : Bool}, and a b = true → b = true
  | true, _, p => p

theorem or_left : ∀ {a : Bool} (b : Bool), a = true → or a b = true
  | true, _, _ => rfl

theorem or_right : ∀ (a : Bool) {b : Bool}, b = true → or a b = true
  | true, _, _ => rfl
  | false, _, q => q

theorem or_elim : ∀ (a : Bool) {b : Bool} {C : Prop}, or a b = true →
    (a = true → C) → (b = true → C) → C
  | true, _, _, _, f, _ => f rfl
  | false, _, _, p, _, g => g p

def boolAlgebra : OrderedAlgebra where
  Carrier := Bool
  prec := fun a b => a = true → b = true
  oplus := or
  otimes := and
  oplus_mono := fun {a b _ d} f g p =>
    or_elim a p (fun q => or_left d (f q)) (fun q => or_right b (g q))
  otimes_mono := fun {a _ _ _} f g p =>
    and_intro (f (and_left a p)) (g (and_right a p))

theorem boolPreorder : Preorder boolAlgebra where
  refl := fun _ p => p
  trans := fun f g p => g (f p)

theorem bool_distrib : ∀ a b c : Bool,
    and a (or b c) = true → or (and a b) (and a c) = true
  | true, _, _, p => p

theorem boolLattice : DistributiveLattice boolAlgebra where
  isLattice :=
    { upper_l := fun _ b => or_left b
      upper_r := fun a _ => or_right a
      least := fun {a _ _} f g p => or_elim a p f g
      lower_l := fun a _ => and_left a
      lower_r := fun a _ => and_right a
      greatest := fun f g p => and_intro (f p) (g p) }
  distrib := bool_distrib

def grade_of (A : OrderedAlgebra) {V : Type} (ρ : V → A.Carrier) (e : Expr V) :
    A.Carrier := eval A ρ e

def holds {V : Type} (ν : V → Bool) (e : Expr V) : Bool := grade_of boolAlgebra ν e

theorem holds_mono {V : Type} (ν μ : V → Bool)
    (h : ∀ v, ν v = true → μ v = true) (e : Expr V) :
    holds ν e = true → holds μ e = true :=
  eval_mono boolAlgebra ν μ h e

def Entails {V : Type} (e f : Expr V) : Prop :=
  ∀ ν : V → Bool, holds ν e = true → holds ν f = true

def GradedBelow (A : OrderedAlgebra) {V : Type} (e f : Expr V) : Prop :=
  ∀ ρ : V → A.Carrier, A.prec (grade_of A ρ e) (grade_of A ρ f)

def InEvery {V : Type} (e f : Expr V) : Prop :=
  ∀ A : OrderedAlgebra, Preorder A → DistributiveLattice A → GradedBelow A e f

/-! ## Atoms with a decidable equality -/

structure DecEq (V : Type) where
  eqb : V → V → Bool
  eqb_refl : ∀ v, eqb v v = true
  eqb_true : ∀ v w, eqb v w = true → v = w

/-- A clause: assumptions that hold together. -/
inductive Clause (V : Type) where
  | one : V → Clause V
  | both_of : Clause V → Clause V → Clause V

def every {V : Type} : Expr V → (Clause V → Bool) → Bool
  | .atom v, k => k (.one v)
  | .alt e f, k => and (every e k) (every f k)
  | .seq e f, k => every e (fun C => every f (fun D => k (.both_of C D)))

/-- The least scenario in which the assumptions of a clause hold. -/
def only {V : Type} (E : DecEq V) : Clause V → V → Bool
  | .one w, v => E.eqb w v
  | .both_of C D, v => or (only E C v) (only E D v)

/-- Every clause of e, taken as a scenario, makes f hold. -/
def check {V : Type} (E : DecEq V) (e f : Expr V) : Bool :=
  every e (fun C => holds (only E C) f)

/-! ### (1) to (2) -/

theorem every_intro {V : Type} (E : DecEq V) : ∀ (e : Expr V) (k : Clause V → Bool),
    (∀ C, holds (only E C) e = true → k C = true) → every e k = true
  | .atom v, _, h => h (.one v) (E.eqb_refl v)
  | .alt e f, k, h =>
    and_intro (every_intro E e k (fun C p => h C (or_left _ p)))
      (every_intro E f k (fun C p => h C (or_right (holds (only E C) e) p)))
  | .seq e f, _, h =>
    every_intro E e _ (fun C p => every_intro E f _ (fun D q => h (.both_of C D)
      (and_intro
        (holds_mono (only E C) (only E (.both_of C D)) (fun _ => or_left _) e p)
        (holds_mono (only E D) (only E (.both_of C D))
          (fun v => or_right (only E C v)) f q))))

theorem entails_check {V : Type} (E : DecEq V) (e f : Expr V) (h : Entails e f) :
    check E e f = true :=
  every_intro E e _ (fun C => h (only E C))

/-! ### (2) to (3) -/

section Sound

variable {V : Type} (E : DecEq V) (A : OrderedAlgebra) (P : Preorder A)
  (L : DistributiveLattice A) (ρ : V → A.Carrier)

def meets : Clause V → A.Carrier
  | .one v => ρ v
  | .both_of C D => A.otimes (meets C) (meets D)

include P L

theorem meets_lower : ∀ (C : Clause V) (v : V), only E C v = true →
    A.prec (meets A ρ C) (ρ v)
  | .one w, v, p => (E.eqb_true w v p) ▸ P.refl (ρ w)
  | .both_of C D, v, p => or_elim (only E C v) p
      (fun q => P.trans (L.isLattice.lower_l _ _) (meets_lower C v q))
      (fun q => P.trans (L.isLattice.lower_r _ _) (meets_lower D v q))

theorem clause_below (C : Clause V) : ∀ f : Expr V, holds (only E C) f = true →
    A.prec (meets A ρ C) (eval A ρ f)
  | .atom v, p => meets_lower E A P L ρ C v p
  | .alt f g, p => or_elim (holds (only E C) f) p
      (fun q => P.trans (clause_below C f q) (L.isLattice.upper_l _ _))
      (fun q => P.trans (clause_below C g q) (L.isLattice.upper_r _ _))
  | .seq f g, p => L.isLattice.greatest
      (clause_below C f (and_left (holds (only E C) f) p))
      (clause_below C g (and_right (holds (only E C) f) p))

omit P in
theorem otimes_swap (a b : A.Carrier) : A.prec (A.otimes a b) (A.otimes b a) :=
  L.isLattice.greatest (L.isLattice.lower_r a b) (L.isLattice.lower_l a b)

/-- What is below x beside each clause of e is below x beside e. -/
theorem every_elim : ∀ (e : Expr V) (k : Clause V → Bool) (z x : A.Carrier),
    every e k = true →
    (∀ C, k C = true → A.prec (A.otimes (meets A ρ C) z) x) →
    A.prec (A.otimes (eval A ρ e) z) x
  | .atom v, _, _, _, p, h => h (.one v) p
  | .alt e f, k, z, x, p, h =>
    P.trans (otimes_swap A L _ z)
    (P.trans (L.distrib z (eval A ρ e) (eval A ρ f))
    (L.isLattice.least
      (P.trans (otimes_swap A L z _)
        (every_elim e k z x (and_left (every e k) p) h))
      (P.trans (otimes_swap A L z _)
        (every_elim f k z x (and_right (every e k) p) h))))
  | .seq e f, _, z, x, p, h =>
    have I := L.isLattice
    P.trans
      (I.greatest (P.trans (I.lower_l _ _) (I.lower_l _ _))
        (A.otimes_mono (I.lower_r _ _) (P.refl z)))
      (every_elim e _ (A.otimes (eval A ρ f) z) x p (fun C q =>
        P.trans
          (I.greatest (P.trans (I.lower_r _ _) (I.lower_l _ _))
            (A.otimes_mono (P.refl _) (I.lower_r _ _)))
          (every_elim f _ (A.otimes (meets A ρ C) z) x q (fun D r =>
            P.trans
              (I.greatest
                (I.greatest (P.trans (I.lower_r _ _) (I.lower_l _ _))
                  (I.lower_l _ _))
                (P.trans (I.lower_r _ _) (I.lower_r _ _)))
              (h (.both_of C D) r)))))

theorem check_sound (e f : Expr V) (p : check E e f = true) :
    A.prec (eval A ρ e) (eval A ρ f) :=
  P.trans (L.isLattice.greatest (P.refl _) (P.refl _))
    (every_elim A P L ρ e _ (eval A ρ e) (eval A ρ f) p
      (fun C q => P.trans (L.isLattice.lower_l _ _)
        (clause_below E A P L ρ C f q)))

end Sound

theorem check_every {V : Type} (E : DecEq V) (e f : Expr V)
    (p : check E e f = true) : InEvery e f :=
  fun A P L ρ => check_sound E A P L ρ e f p

/-! ### (3) to (1), and the main theorem in one step -/

theorem every_entails {V : Type} (e f : Expr V) (h : InEvery e f) : Entails e f :=
  h boolAlgebra boolPreorder boolLattice

theorem entails_every {V : Type} (E : DecEq V) (e f : Expr V) (h : Entails e f) :
    InEvery e f :=
  check_every E e f (entails_check E e f h)

/-! ## The converse: only distributive lattices are determined by scenarios -/

def eqNat : Nat → Nat → Bool
  | 0, 0 => true
  | 0, _ + 1 => false
  | _ + 1, 0 => false
  | m + 1, n + 1 => eqNat m n

theorem eqNat_refl : ∀ n, eqNat n n = true
  | 0 => rfl
  | n + 1 => eqNat_refl n

theorem eqNat_true : ∀ m n, eqNat m n = true → m = n
  | 0, 0, _ => rfl
  | m + 1, n + 1, p => congrArg (· + 1) (eqNat_true m n p)

def natDecEq : DecEq Nat where
  eqb := eqNat
  eqb_refl := eqNat_refl
  eqb_true := eqNat_true

/-! ## The tokens and the seven values are distributive lattices -/

structure Equations {A : Type} (m j : A → A → A) : Prop where
  m_comm : ∀ a b, m a b = m b a
  m_assoc : ∀ a b c, m (m a b) c = m a (m b c)
  m_idem : ∀ a, m a a = a
  j_comm : ∀ a b, j a b = j b a
  absorb : ∀ a b, m a (j a b) = a
  m_distr : ∀ a b c, m a (j b c) = j (m a b) (m a c)

namespace Equations

variable {A : Type} {m j : A → A → A} (Q : Equations m j)

include Q

theorem trans {a b c : A} (p : m a b = a) (q : m b c = b) : m a c = a :=
  (congrArg (m · c) p.symm).trans
    ((Q.m_assoc a b c).trans ((congrArg (m a) q).trans p))

theorem lower_l (a b : A) : m (m a b) a = m a b :=
  (Q.m_comm _ a).trans ((Q.m_assoc a a b).symm.trans (congrArg (m · b) (Q.m_idem a)))

theorem lower_r (a b : A) : m (m a b) b = m a b :=
  (Q.m_assoc a b b).trans (congrArg (m a) (Q.m_idem b))

theorem greatest {a b c : A} (p : m c a = c) (q : m c b = c) : m c (m a b) = c :=
  (Q.m_assoc c a b).symm.trans ((congrArg (m · b) p).trans q)

theorem upper_r (a b : A) : m b (j a b) = b :=
  (congrArg (m b) (Q.j_comm a b)).trans (Q.absorb b a)

theorem least {a b c : A} (p : m a c = a) (q : m b c = b) : m (j a b) c = j a b :=
  (Q.m_comm _ c).trans ((Q.m_distr c a b).trans
    ((congrArg (j · (m c b)) ((Q.m_comm c a).trans p)).trans
      (congrArg (j a) ((Q.m_comm c b).trans q))))

def algebra : OrderedAlgebra where
  Carrier := A
  prec := fun a b => m a b = a
  oplus := j
  otimes := m
  oplus_mono := fun {_ b _ d} p q =>
    Q.least (Q.trans p (Q.absorb b d)) (Q.trans q (Q.upper_r b d))
  otimes_mono := fun {a _ c _} p q =>
    Q.greatest (Q.trans (Q.lower_l a c) p) (Q.trans (Q.lower_r a c) q)

theorem preorder : Preorder Q.algebra where
  refl := Q.m_idem
  trans := Q.trans

theorem lattice : DistributiveLattice Q.algebra where
  isLattice :=
    { upper_l := Q.absorb
      upper_r := Q.upper_r
      least := Q.least
      lower_l := Q.lower_l
      lower_r := Q.lower_r
      greatest := Q.greatest }
  distrib := fun a b c =>
    (congrArg (m · (j (m a b) (m a c))) (Q.m_distr a b c)).trans
      ((Q.m_idem _).trans (Q.m_distr a b c).symm)

end Equations

theorem token_equations : Equations meet join :=
  ⟨meet_comm, meet_assoc, meet_idem, join_comm, absorb_meet_join, meet_distrib_join⟩

theorem seven_equations : Equations meet7 join7 :=
  ⟨meet7_comm, meet7_assoc, meet7_idem, join7_comm, absorb_meet7_join7,
   meet7_distrib_join7⟩

def sevens_algebra : OrderedAlgebra := seven_equations.algebra

theorem sevens_preorder : Preorder sevens_algebra := seven_equations.preorder

theorem sevens_lattice : DistributiveLattice sevens_algebra := seven_equations.lattice

theorem tokenPreorder : Preorder tokenAlgebra where
  refl := token_equations.m_idem
  trans := token_equations.trans

theorem tokenLattice : DistributiveLattice tokenAlgebra where
  isLattice :=
    { upper_l := token_equations.absorb
      upper_r := token_equations.upper_r
      least := token_equations.least
      lower_l := token_equations.lower_l
      lower_r := token_equations.lower_r
      greatest := token_equations.greatest }
  distrib := token_equations.lattice.distrib

/-! ## The converse, continued -/

def ScenarioComplete (A : OrderedAlgebra) : Prop :=
  ∀ e f : Expr Nat, Entails e f → GradedBelow A e f

theorem lattice_complete (A : OrderedAlgebra) (P : Preorder A)
    (L : DistributiveLattice A) : ScenarioComplete A :=
  fun e f h => entails_every natDecEq e f h A P L

def three {A : OrderedAlgebra} (a b c : A.Carrier) : Nat → A.Carrier
  | 0 => a
  | 1 => b
  | _ + 2 => c

theorem complete_lattice (A : OrderedAlgebra) (P : Preorder A)
    (S : ScenarioComplete A) : DistributiveLattice A where
  isLattice :=
    { upper_l := fun a b =>
        S (.atom 0) (.alt (.atom 0) (.atom 1)) (fun _ => or_left _) (three a b b)
      upper_r := fun a b =>
        S (.atom 1) (.alt (.atom 0) (.atom 1)) (fun ν => or_right (ν 0)) (three a b b)
      least := fun {_ _ c} p q => P.trans (A.oplus_mono p q)
        (S (.alt (.atom 0) (.atom 0)) (.atom 0)
          (fun ν r => or_elim (ν 0) r (fun s => s) (fun s => s)) (three c c c))
      lower_l := fun a b =>
        S (.seq (.atom 0) (.atom 1)) (.atom 0) (fun ν => and_left (ν 0)) (three a b b)
      lower_r := fun a b =>
        S (.seq (.atom 0) (.atom 1)) (.atom 1) (fun ν => and_right (ν 0)) (three a b b)
      greatest := fun {_ _ c} p q => P.trans
        (S (.atom 0) (.seq (.atom 0) (.atom 0)) (fun _ r => and_intro r r)
          (three c c c))
        (A.otimes_mono p q) }
  distrib := fun a b c =>
    S (.seq (.atom 0) (.alt (.atom 1) (.atom 2)))
      (.alt (.seq (.atom 0) (.atom 1)) (.seq (.atom 0) (.atom 2)))
      (fun ν => bool_distrib (ν 0) (ν 1) (ν 2)) (three a b c)

/-! ## Critical assumptions: single points of failure -/

/-- Every assumption holds but a. -/
def except {V : Type} (E : DecEq V) (a v : V) : Bool := not (E.eqb a v)

def Critical {V : Type} (E : DecEq V) (a : V) (e : Expr V) : Prop :=
  holds (except E a) e = false

theorem true_ne_false {C : Prop} (h : true = false) : C := Bool.noConfusion h

theorem critical_entails {V : Type} (E : DecEq V) (a : V) (e : Expr V)
    (c : Critical E a e) : Entails e (.atom a) := by
  intro ν p
  show ν a = true
  cases na : ν a with
  | true => rfl
  | false =>
    refine true_ne_false ((holds_mono ν (except E a) ?_ e p).symm.trans c)
    intro v q
    show not (E.eqb a v) = true
    cases r : E.eqb a v with
    | false => rfl
    | true =>
      cases E.eqb_true a v r
      exact true_ne_false (q.symm.trans na)

theorem critical_below {V : Type} (E : DecEq V) (a : V) (e : Expr V)
    (c : Critical E a e) : InEvery e (.atom a) :=
  entails_every E e (.atom a) (critical_entails E a e c)

theorem below_critical {V : Type} (E : DecEq V) (a : V) (e : Expr V)
    (h : InEvery e (.atom a)) : Critical E a e := by
  show holds (except E a) e = false
  cases r : holds (except E a) e with
  | false => rfl
  | true =>
    have q : not (E.eqb a a) = true := every_entails e (.atom a) h (except E a) r
    exact true_ne_false (q.symm.trans (congrArg not (E.eqb_refl a)))

theorem or_false_intro : ∀ {a b : Bool}, a = false → b = false → or a b = false
  | false, _, _, q => q

theorem or_false_left : ∀ (a : Bool) {b : Bool}, or a b = false → a = false
  | false, _, _ => rfl

theorem or_false_right : ∀ (a : Bool) {b : Bool}, or a b = false → b = false
  | false, _, p => p

theorem and_false_left : ∀ {a : Bool} (b : Bool), a = false → and a b = false
  | false, _, _ => rfl

theorem and_false_right : ∀ (a : Bool) {b : Bool}, b = false → and a b = false
  | true, _, q => q
  | false, _, _ => rfl

theorem and_false_elim : ∀ (a : Bool) {b : Bool}, and a b = false →
    a = false ∨ b = false
  | true, _, p => Or.inr p
  | false, _, _ => Or.inl rfl

section Calculus

variable {V : Type} (E : DecEq V) (a : V) (e f : Expr V)

theorem critical_alt (c : Critical E a e) (d : Critical E a f) :
    Critical E a (.alt e f) := or_false_intro c d

theorem critical_alt_l (c : Critical E a (.alt e f)) : Critical E a e :=
  or_false_left (holds (except E a) e) c

theorem critical_alt_r (c : Critical E a (.alt e f)) : Critical E a f :=
  or_false_right (holds (except E a) e) c

theorem critical_seq_l (c : Critical E a e) : Critical E a (.seq e f) :=
  and_false_left (holds (except E a) f) c

theorem critical_seq_r (c : Critical E a f) : Critical E a (.seq e f) :=
  and_false_right (holds (except E a) e) c

theorem critical_seq (c : Critical E a (.seq e f)) :
    Critical E a e ∨ Critical E a f :=
  and_false_elim (holds (except E a) e) c

end Calculus

/-! ## Q-1.2 and Q-2.5: three arrangements of recheck legs for one theorem -/

inductive Assumption where
  | agda | rocq | lean | rocq_bridge | lean_bridge | reader

def same : Assumption → Assumption → Bool
  | .agda, .agda => true
  | .agda, .rocq => false
  | .agda, .lean => false
  | .agda, .rocq_bridge => false
  | .agda, .lean_bridge => false
  | .agda, .reader => false
  | .rocq, .agda => false
  | .rocq, .rocq => true
  | .rocq, .lean => false
  | .rocq, .rocq_bridge => false
  | .rocq, .lean_bridge => false
  | .rocq, .reader => false
  | .lean, .agda => false
  | .lean, .rocq => false
  | .lean, .lean => true
  | .lean, .rocq_bridge => false
  | .lean, .lean_bridge => false
  | .lean, .reader => false
  | .rocq_bridge, .agda => false
  | .rocq_bridge, .rocq => false
  | .rocq_bridge, .lean => false
  | .rocq_bridge, .rocq_bridge => true
  | .rocq_bridge, .lean_bridge => false
  | .rocq_bridge, .reader => false
  | .lean_bridge, .agda => false
  | .lean_bridge, .rocq => false
  | .lean_bridge, .lean => false
  | .lean_bridge, .rocq_bridge => false
  | .lean_bridge, .lean_bridge => true
  | .lean_bridge, .reader => false
  | .reader, .agda => false
  | .reader, .rocq => false
  | .reader, .lean => false
  | .reader, .rocq_bridge => false
  | .reader, .lean_bridge => false
  | .reader, .reader => true

def assumptionDecEq : DecEq Assumption where
  eqb := same
  eqb_refl := fun a => by cases a <;> rfl
  eqb_true := fun a b p => by
    cases a <;> cases b <;> first | rfl | exact Bool.noConfusion p

def rechecks : Expr Assumption :=
  .alt (.seq (.atom .rocq) (.atom .reader)) (.seq (.atom .lean) (.atom .reader))

def shared : Expr Assumption := .alt (.atom .agda) rechecks

def separate : Expr Assumption :=
  .alt (.atom .agda) (.alt (.seq (.atom .rocq) (.atom .rocq_bridge))
    (.seq (.atom .lean) (.atom .lean_bridge)))

def factored : Expr Assumption :=
  .seq (.alt (.atom .rocq) (.atom .lean)) (.atom .reader)

theorem reader_bounds : InEvery rechecks (.atom .reader) :=
  critical_below assumptionDecEq .reader rechecks rfl

theorem token_reader_bounds (ρ : Assumption → Token) :
    le (grade_of tokenAlgebra ρ rechecks) (ρ .reader) :=
  reader_bounds tokenAlgebra tokenPreorder tokenLattice ρ

theorem rechecks_factor : InEvery rechecks factored :=
  check_every assumptionDecEq rechecks factored rfl

theorem rechecks_factor' : InEvery factored rechecks :=
  check_every assumptionDecEq factored rechecks rfl

theorem recheck_adds : InEvery (.atom .agda) shared :=
  check_every assumptionDecEq (.atom .agda) shared rfl

theorem shared_nle_separate (h : InEvery shared separate) : False :=
  Bool.noConfusion (show false = true from
    entails_check assumptionDecEq shared separate (every_entails shared separate h))

theorem separate_nle_shared (h : InEvery separate shared) : False :=
  Bool.noConfusion (show false = true from
    entails_check assumptionDecEq separate shared (every_entails separate shared h))

theorem shared_no_single (a : Assumption)
    (c : Critical assumptionDecEq a shared) : False := by
  cases a <;> exact Bool.noConfusion (show true = false from c)

def except2 (a b v : Assumption) : Bool :=
  and (except assumptionDecEq a v) (except assumptionDecEq b v)

theorem shared_falls_to_two : holds (except2 .agda .reader) shared = false := rfl

theorem separate_stands_after_two (a b : Assumption) :
    holds (except2 a b) separate = true := by
  cases a <;> cases b <;> rfl

/-! ## Both hypotheses on the algebra are needed -/

def leq : Nat → Nat → Bool
  | 0, _ => true
  | _ + 1, 0 => false
  | m + 1, n + 1 => leq m n

def gplus : Nat → Nat → Nat
  | 0, n => n
  | m + 1, n => gplus m n + 1

def cmax : Nat → Nat → Nat
  | 0, n => n
  | m + 1, 0 => m + 1
  | m + 1, n + 1 => cmax m n + 1

theorem leq_refl : ∀ m, leq m m = true
  | 0 => rfl
  | m + 1 => leq_refl m

theorem leq_zero (n : Nat) : leq 0 n = true := by cases n <;> rfl

theorem leq_trans : ∀ a b c, leq a b = true → leq b c = true → leq a c = true
  | 0, _, c, _, _ => leq_zero c
  | a + 1, b + 1, c + 1, p, q => leq_trans a b c p q

theorem leq_suc : ∀ m n, leq m n = true → leq m (n + 1) = true
  | 0, _, _ => rfl
  | m + 1, n + 1, p => leq_suc m n p

theorem gplus_mono : ∀ a b c d, leq a b = true → leq c d = true →
    leq (gplus a c) (gplus b d) = true
  | 0, 0, _, _, _, q => q
  | 0, b + 1, c, d, _, q => leq_suc c (gplus b d) (gplus_mono 0 b c d (leq_zero b) q)
  | a + 1, b + 1, c, d, p, q => gplus_mono a b c d p q

theorem cmax_upper_l : ∀ m n, leq m (cmax m n) = true
  | 0, n => leq_zero (cmax 0 n)
  | m + 1, 0 => leq_refl m
  | m + 1, n + 1 => cmax_upper_l m n

theorem cmax_upper_r : ∀ m n, leq n (cmax m n) = true
  | 0, 0 => rfl
  | 0, n + 1 => leq_refl n
  | _ + 1, 0 => rfl
  | m + 1, n + 1 => cmax_upper_r m n

theorem cmax_least : ∀ m n k, leq m k = true → leq n k = true →
    leq (cmax m n) k = true
  | 0, 0, _, _, q => q
  | 0, _ + 1, _, _, q => q
  | _ + 1, 0, _, p, _ => p
  | m + 1, n + 1, k + 1, p, q => cmax_least m n k p q

def costAlgebra : OrderedAlgebra where
  Carrier := Nat
  prec := fun a b => leq a b = true
  oplus := cmax
  otimes := gplus
  oplus_mono := fun {a b c d} p q => cmax_least a c (cmax b d)
    (leq_trans a b _ p (cmax_upper_l b d)) (leq_trans c d _ q (cmax_upper_r b d))
  otimes_mono := fun {a b c d} => gplus_mono a b c d

theorem costPreorder : Preorder costAlgebra where
  refl := leq_refl
  trans := fun {a b c} => leq_trans a b c

theorem gplus_distrib_cmax : ∀ a b c,
    gplus a (cmax b c) = cmax (gplus a b) (gplus a c)
  | 0, _, _ => rfl
  | a + 1, b, c => congrArg (· + 1) (gplus_distrib_cmax a b c)

theorem cost_not_complete (S : ScenarioComplete costAlgebra) : False :=
  Bool.noConfusion (show false = true from
    S (.seq (.atom 0) (.atom 0)) (.atom 0) (fun ν => and_left (ν 0)) (fun _ => (1 : Nat)))

/-- The diamond: a bottom, three incomparable members and a top. -/
inductive M3 where
  | bot | p1 | p2 | p3 | top

def below3 : M3 → M3 → Bool
  | .bot, .bot => true
  | .bot, .p1 => true
  | .bot, .p2 => true
  | .bot, .p3 => true
  | .bot, .top => true
  | .p1, .bot => false
  | .p1, .p1 => true
  | .p1, .p2 => false
  | .p1, .p3 => false
  | .p1, .top => true
  | .p2, .bot => false
  | .p2, .p1 => false
  | .p2, .p2 => true
  | .p2, .p3 => false
  | .p2, .top => true
  | .p3, .bot => false
  | .p3, .p1 => false
  | .p3, .p2 => false
  | .p3, .p3 => true
  | .p3, .top => true
  | .top, .bot => false
  | .top, .p1 => false
  | .top, .p2 => false
  | .top, .p3 => false
  | .top, .top => true

def meet3 : M3 → M3 → M3
  | .bot, .bot => .bot
  | .bot, .p1 => .bot
  | .bot, .p2 => .bot
  | .bot, .p3 => .bot
  | .bot, .top => .bot
  | .p1, .bot => .bot
  | .p1, .p1 => .p1
  | .p1, .p2 => .bot
  | .p1, .p3 => .bot
  | .p1, .top => .p1
  | .p2, .bot => .bot
  | .p2, .p1 => .bot
  | .p2, .p2 => .p2
  | .p2, .p3 => .bot
  | .p2, .top => .p2
  | .p3, .bot => .bot
  | .p3, .p1 => .bot
  | .p3, .p2 => .bot
  | .p3, .p3 => .p3
  | .p3, .top => .p3
  | .top, .bot => .bot
  | .top, .p1 => .p1
  | .top, .p2 => .p2
  | .top, .p3 => .p3
  | .top, .top => .top

def join3 : M3 → M3 → M3
  | .bot, .bot => .bot
  | .bot, .p1 => .p1
  | .bot, .p2 => .p2
  | .bot, .p3 => .p3
  | .bot, .top => .top
  | .p1, .bot => .p1
  | .p1, .p1 => .p1
  | .p1, .p2 => .top
  | .p1, .p3 => .top
  | .p1, .top => .top
  | .p2, .bot => .p2
  | .p2, .p1 => .top
  | .p2, .p2 => .p2
  | .p2, .p3 => .top
  | .p2, .top => .top
  | .p3, .bot => .p3
  | .p3, .p1 => .top
  | .p3, .p2 => .top
  | .p3, .p3 => .p3
  | .p3, .top => .top
  | .top, .bot => .top
  | .top, .p1 => .top
  | .top, .p2 => .top
  | .top, .p3 => .top
  | .top, .top => .top

theorem m3_trans (a b c : M3) (p : below3 a b = true) (q : below3 b c = true) :
    below3 a c = true := by
  cases a <;> cases b <;> cases c <;>
    first | rfl | exact Bool.noConfusion p | exact Bool.noConfusion q

theorem m3_least (a b c : M3) (p : below3 a c = true) (q : below3 b c = true) :
    below3 (join3 a b) c = true := by
  cases a <;> cases b <;> cases c <;>
    first | rfl | exact Bool.noConfusion p | exact Bool.noConfusion q

theorem m3_greatest (a b c : M3) (p : below3 c a = true) (q : below3 c b = true) :
    below3 c (meet3 a b) = true := by
  cases a <;> cases b <;> cases c <;>
    first | rfl | exact Bool.noConfusion p | exact Bool.noConfusion q

theorem m3_upper_l (a b : M3) : below3 a (join3 a b) = true := by
  cases a <;> cases b <;> rfl

theorem m3_upper_r (a b : M3) : below3 b (join3 a b) = true := by
  cases a <;> cases b <;> rfl

theorem m3_lower_l (a b : M3) : below3 (meet3 a b) a = true := by
  cases a <;> cases b <;> rfl

theorem m3_lower_r (a b : M3) : below3 (meet3 a b) b = true := by
  cases a <;> cases b <;> rfl

def m3Algebra : OrderedAlgebra where
  Carrier := M3
  prec := fun a b => below3 a b = true
  oplus := join3
  otimes := meet3
  oplus_mono := fun {a b c d} p q => m3_least a c (join3 b d)
    (m3_trans a b _ p (m3_upper_l b d)) (m3_trans c d _ q (m3_upper_r b d))
  otimes_mono := fun {a b c d} p q => m3_greatest b d (meet3 a c)
    (m3_trans _ a b (m3_lower_l a c) p) (m3_trans _ c d (m3_lower_r a c) q)

theorem m3Preorder : Preorder m3Algebra where
  refl := fun a => by cases a <;> rfl
  trans := fun {a b c} => m3_trans a b c

theorem m3Lattice : IsLattice m3Algebra where
  upper_l := m3_upper_l
  upper_r := m3_upper_r
  least := fun {a b c} => m3_least a b c
  lower_l := m3_lower_l
  lower_r := m3_lower_r
  greatest := fun {a b c} => m3_greatest a b c

theorem m3_not_complete (S : ScenarioComplete m3Algebra) : False :=
  Bool.noConfusion (show false = true from
    (complete_lattice m3Algebra m3Preorder S).distrib .p1 .p2 .p3)

end TrustExpression
