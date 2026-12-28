/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

When a threshold gate can be moved from a composite to its parts, Lean leg,
re-proved.

Source of truth: verification/proofs/agda/TrustGate.agda. This file restates
the same definitions and proves the same theorems again; it is not a
translation. What that file says is not proved is not proved here.

Correspondence choices:
- The Agda file imports TrustExpression and its cone. The Lean gate runs
  `lean` on one file and writes no `.olean`, so an `import` cannot be
  resolved. The first four namespaces below are copies of declarations of
  those Lean files; of TrustExpression, the part up to "The converse,
  continued".
- Agda's record `Gate` is a structure; `JoinPrime` and `CommutesWith` take
  the gate. Agda's module `Gates` is a section, whose theorems take the
  preorder, the lattice and the gate.
- Case analysis replaces Agda's exhaustive checks `allT` and `allS`; the
  equality tests `eqT` and `eqS` are defined through the same codes.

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

end TrustExpression

namespace TrustGate

open TokenLattice TokenSeven TokenMonotone TrustExpression

structure Gate (A : OrderedAlgebra) where
  threshold : A.Carrier
  passes : A.Carrier → Bool
  passes_above : ∀ x, passes x = true → A.prec threshold x
  above_passes : ∀ x, A.prec threshold x → passes x = true

def JoinPrime {A : OrderedAlgebra} (G : Gate A) : Prop :=
  ∀ x y, G.passes (A.oplus x y) = true → or (G.passes x) (G.passes y) = true

/-- Grading the whole and then gating agrees with gating the parts. -/
def CommutesWith {A : OrderedAlgebra} (G : Gate A) {V : Type} (e : Expr V) : Prop :=
  ∀ ρ : V → A.Carrier,
    G.passes (grade_of A ρ e) = holds (fun v => G.passes (ρ v)) e

theorem same_truth : ∀ a b : Bool, (a = true → b = true) → (b = true → a = true) →
    a = b
  | true, true, _, _ => rfl
  | false, false, _, _ => rfl
  | true, false, f, _ => (f rfl).symm
  | false, true, _, g => g rfl

section Gates

variable {A : OrderedAlgebra} (P : Preorder A) (L : IsLattice A) (G : Gate A)

include P

theorem passes_mono (x y : A.Carrier) (le : A.prec x y) (p : G.passes x = true) :
    G.passes y = true :=
  G.above_passes y (P.trans (G.passes_above x p) le)

include L

theorem passes_seq (x y : A.Carrier) :
    G.passes (A.otimes x y) = and (G.passes x) (G.passes y) :=
  same_truth _ _
    (fun p => and_intro (passes_mono P G _ x (L.lower_l x y) p)
      (passes_mono P G _ y (L.lower_r x y) p))
    (fun p => G.above_passes _ (L.greatest
      (G.passes_above x (and_left (G.passes x) p))
      (G.passes_above y (and_right (G.passes x) p))))

theorem passes_alt (x y : A.Carrier) (p : or (G.passes x) (G.passes y) = true) :
    G.passes (A.oplus x y) = true :=
  or_elim (G.passes x) p
    (passes_mono P G x _ (L.upper_l x y)) (passes_mono P G y _ (L.upper_r x y))

theorem parts_whole {V : Type} (ρ : V → A.Carrier) : ∀ e : Expr V,
    holds (fun v => G.passes (ρ v)) e = true → G.passes (grade_of A ρ e) = true
  | .atom _, p => p
  | .alt e f, p => passes_alt P L G _ _
      (or_elim (holds (fun v => G.passes (ρ v)) e) p
        (fun q => or_left _ (parts_whole ρ e q))
        (fun q => or_right (G.passes (grade_of A ρ e)) (parts_whole ρ f q)))
  | .seq e f, p => (passes_seq P L G _ _).trans
      (and_intro
        (parts_whole ρ e (and_left (holds (fun v => G.passes (ρ v)) e) p))
        (parts_whole ρ f (and_right (holds (fun v => G.passes (ρ v)) e) p)))

theorem whole_parts (J : JoinPrime G) {V : Type} (ρ : V → A.Carrier) :
    ∀ e : Expr V, G.passes (grade_of A ρ e) = true →
      holds (fun v => G.passes (ρ v)) e = true
  | .atom _, p => p
  | .alt e f, p => or_elim (G.passes (grade_of A ρ e)) (J _ _ p)
      (fun q => or_left _ (whole_parts J ρ e q))
      (fun q => or_right (holds (fun v => G.passes (ρ v)) e) (whole_parts J ρ f q))
  | .seq e f, p =>
    have q : and (G.passes (grade_of A ρ e)) (G.passes (grade_of A ρ f)) = true :=
      (passes_seq P L G _ _).symm.trans p
    and_intro (whole_parts J ρ e (and_left _ q))
      (whole_parts J ρ f (and_right (G.passes (grade_of A ρ e)) q))

theorem prime_commutes (J : JoinPrime G) {V : Type} (e : Expr V) :
    CommutesWith G e :=
  fun ρ => same_truth _ _ (whole_parts P L G J ρ e) (parts_whole P L G ρ e)

omit P L in
/-- One expression is enough: two alternatives. -/
theorem commutes_prime (h : CommutesWith G (.alt (.atom true) (.atom false))) :
    JoinPrime G :=
  fun x y p => (h (fun b => match b with | true => x | false => y)).symm.trans p

end Gates

/-! ## The gates on the five tokens -/

def codeT : Token → Nat
  | .open' => 0
  | .argued => 1
  | .tested => 2
  | .postulated => 3
  | .proven => 4

def eqT (a b : Token) : Bool := eqNat (codeT a) (codeT b)

theorem eqT_true (a b : Token) (p : eqT a b = true) : a = b := by
  cases a <;> cases b <;> first | rfl | exact Bool.noConfusion p

theorem eqT_refl {a b : Token} (p : a = b) : eqT a b = true := by
  cases p; exact eqNat_refl (codeT a)

def tokenGate (t : Token) : Gate tokenAlgebra where
  threshold := t
  passes := fun x => eqT (meet t x) t
  passes_above := fun x => eqT_true (meet t x) t
  above_passes := fun _ => eqT_refl

theorem token_prime (t x y : Token) (p : eqT (meet t (join x y)) t = true) :
    or (eqT (meet t x) t) (eqT (meet t y) t) = true := by
  cases t <;> cases x <;> cases y <;> first | rfl | exact Bool.noConfusion p

theorem token_gates_prime (t : Token) : JoinPrime (tokenGate t) := token_prime t

theorem token_gates_commute (t : Token) {V : Type} (e : Expr V) :
    CommutesWith (tokenGate t) e :=
  prime_commutes tokenPreorder tokenLattice.isLattice (tokenGate t)
    (token_gates_prime t) e

/-! ## The gates on the seven values -/

def codeS : Seven → Nat
  | .open7 => 0
  | .mixed => 1
  | .argued7 => 2
  | .tested7 => 3
  | .both => 4
  | .postulated7 => 5
  | .proven7 => 6

def eqS (a b : Seven) : Bool := eqNat (codeS a) (codeS b)

theorem eqS_true (a b : Seven) (p : eqS a b = true) : a = b := by
  cases a <;> cases b <;> first | rfl | exact Bool.noConfusion p

theorem eqS_refl {a b : Seven} (p : a = b) : eqS a b = true := by
  cases p; exact eqNat_refl (codeS a)

def sevenGate (t : Seven) : Gate sevens_algebra where
  threshold := t
  passes := fun x => eqS (meet7 t x) t
  passes_above := fun x => eqS_true (meet7 t x) t
  above_passes := fun _ => eqS_refl

theorem seven_prime (t : Seven) (n : t = .both → False) (x y : Seven)
    (p : eqS (meet7 t (join7 x y)) t = true) :
    or (eqS (meet7 t x) t) (eqS (meet7 t y) t) = true := by
  cases t <;> first
    | exact (n rfl).elim
    | (cases x <;> cases y <;> first | rfl | exact Bool.noConfusion p)

theorem seven_gates_prime (t : Seven) (n : t = .both → False) :
    JoinPrime (sevenGate t) := seven_prime t n

theorem seven_gates_commute (t : Seven) (n : t = .both → False) {V : Type}
    (e : Expr V) : CommutesWith (sevenGate t) e :=
  prime_commutes sevens_preorder sevens_lattice.isLattice (sevenGate t)
    (seven_gates_prime t n) e

/-- The exception.  One argued attempt and one tested attempt. -/
theorem both_not_prime (J : JoinPrime (sevenGate .both)) : False :=
  Bool.noConfusion (show false = true from J Seven.argued7 Seven.tested7 rfl)

def attempts : Expr Bool := .alt (.atom true) (.atom false)

def kinds : Bool → Seven
  | true => .argued7
  | false => .tested7

theorem both_counterexample (h : CommutesWith (sevenGate .both) attempts) : False :=
  Bool.noConfusion (show true = false from h kinds)

theorem both_splits (x : Seven) :
    (sevenGate .both).passes x =
      and ((sevenGate .argued7).passes x) ((sevenGate .tested7).passes x) := by
  cases x <;> rfl

/-- The repair: two gates on the parts that do commute. -/
theorem both_from_parts {V : Type} (e : Expr V) (ρ : V → Seven) :
    (sevenGate .both).passes (grade_of sevens_algebra ρ e) =
      and (holds (fun v => (sevenGate .argued7).passes (ρ v)) e)
        (holds (fun v => (sevenGate .tested7).passes (ρ v)) e) :=
  (both_splits _).trans
    ((congrArg (and · _)
        (seven_gates_commute .argued7 (fun h => Seven.noConfusion h) e ρ)).trans
      (congrArg (and _ ·)
        (seven_gates_commute .tested7 (fun h => Seven.noConfusion h) e ρ)))

/-! ## A gate on the tokens is a gate on the seven values -/

/-- The least value that the chain sends to t or above. -/
def floor : Token → Seven
  | .open' => .open7
  | .argued => .mixed
  | .tested => .tested7
  | .postulated => .postulated7
  | .proven => .proven7

theorem floor_ne_both (t : Token) (h : floor t = .both) : False := by
  cases t <;> exact Seven.noConfusion h

theorem chain_gate (t : Token) (x : Seven) :
    (tokenGate t).passes (chain x) = (sevenGate (floor t)).passes x := by
  cases t <;> cases x <;> rfl

theorem chain_gate_commutes (t : Token) {V : Type} (e : Expr V) :
    CommutesWith (sevenGate (floor t)) e :=
  seven_gates_commute (floor t) (floor_ne_both t) e

end TrustGate
