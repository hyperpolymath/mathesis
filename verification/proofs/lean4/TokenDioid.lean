/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

S-2 proved once, for every dioid, and what a morphism does to a status
expression, Lean leg, re-proved.

Source of truth: verification/proofs/agda/TokenDioid.agda. This file restates
the same definitions and proves the same theorems again; it is not a
translation. What that file says is not proved (that the local records match
the kernel's) is not proved here.

Correspondence choices:
- The Agda file imports TokenLattice, TokenAlgebra, TokenMonotone and
  TokenSeven. The Lean gate runs `lean` on one file and writes no `.olean`,
  so an `import` cannot be resolved. The first four namespaces below are
  instead verbatim copies of the declarations of those Lean files that this
  file uses, each proved again.
- Agda's modules `Eval` and `HomEval` are dropped: `eval` takes the signature
  as its first argument, and `hom_eval` takes the morphism. Agda's module
  `Ordered` is a namespace whose declarations take the records they use as
  their first arguments; `TokenOrdered` is their application to
  `token_algebra` and `token_dioid`.
- Agda's order on a dioid is `prec`; it has values in `Prop`. Its laws are
  `prec_refl`, `prec_trans`, `prec_antisym`, `plus_mono`, `times_mono_l`,
  `times_mono_r` and `times_mono`.
- Agda's `token-eval-mono-≤` is `token_eval_mono_le`; its `low-∨`, `low-∧`,
  `high-∨` and `high-∧` are `low_join`, `low_meet`, `high_join` and
  `high_meet`.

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

/-! ## Copied from TokenAlgebra.lean -/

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

/-! ## Copied from TokenMonotone.lean -/

namespace TokenMonotone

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

end TokenMonotone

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

def chain : Seven → Token
  | .proven7 => .proven
  | .postulated7 => .postulated
  | .both => .tested
  | .tested7 => .tested
  | .argued7 => .argued
  | .mixed => .argued
  | .open7 => .open'

theorem chain_join (a b : Seven) : chain (join7 a b) = join (chain a) (chain b) := by
  cases a <;> cases b <;> rfl

theorem chain_meet (a b : Seven) : chain (meet7 a b) = meet (chain a) (chain b) := by
  cases a <;> cases b <;> rfl

end TokenSeven

namespace TokenDioid

open TokenLattice TokenAlgebra TokenMonotone TokenSeven

def eval (S : Signature) {V : Type} (ρ : V → S.Carrier) : Expr V → S.Carrier
  | .atom v => ρ v
  | .alt e f => S.plus (eval S ρ e) (eval S ρ f)
  | .seq e f => S.times (eval S ρ e) (eval S ρ f)

theorem eval_cong (S : Signature) {V : Type} (ρ σ : V → S.Carrier)
    (h : ∀ v, ρ v = σ v) : ∀ e, eval S ρ e = eval S σ e
  | .atom v => h v
  | .alt e f => cong2 S.plus (eval_cong S ρ σ h e) (eval_cong S ρ σ h f)
  | .seq e f => cong2 S.times (eval_cong S ρ σ h e) (eval_cong S ρ σ h f)

/-! ## Every dioid is ordered, and positive evaluation is monotone -/

namespace Ordered

def prec (S : Signature) (a b : S.Carrier) : Prop := S.plus a b = b

theorem prec_refl {S : Signature} (R : ResourceAlgebra S) (a : S.Carrier) :
    prec S a a := R.plus_idem a

theorem prec_trans {S : Signature} (R : ResourceAlgebra S) {x y z : S.Carrier}
    (p : prec S x y) (q : prec S y z) : prec S x z :=
  (congrArg (S.plus x) (Eq.symm q)).trans
    ((R.plus_assoc x y z).symm.trans
      ((congrArg (fun w => S.plus w z) p).trans q))

theorem prec_antisym {S : Signature} (R : ResourceAlgebra S) {x y : S.Carrier}
    (p : prec S x y) (q : prec S y x) : x = y :=
  (Eq.symm q).trans ((R.plus_comm y x).trans p)

theorem interchange {S : Signature} (R : ResourceAlgebra S) (a c b d : S.Carrier) :
    S.plus (S.plus a c) (S.plus b d) = S.plus (S.plus a b) (S.plus c d) :=
  (R.plus_assoc a c (S.plus b d)).trans
    ((congrArg (S.plus a)
      ((R.plus_assoc c b d).symm.trans
        ((congrArg (fun w => S.plus w d) (R.plus_comm c b)).trans
          (R.plus_assoc b c d)))).trans
      (R.plus_assoc a b (S.plus c d)).symm)

theorem plus_mono {S : Signature} (R : ResourceAlgebra S) {a b c d : S.Carrier}
    (p : prec S a b) (q : prec S c d) : prec S (S.plus a c) (S.plus b d) :=
  (interchange R a c b d).trans (cong2 S.plus p q)

theorem times_mono_l {S : Signature} (D : Dioid S) (a : S.Carrier) {c d : S.Carrier}
    (q : prec S c d) : prec S (S.times a c) (S.times a d) :=
  (D.distrib_l a c d).symm.trans (congrArg (S.times a) q)

theorem times_mono_r {S : Signature} (D : Dioid S) {a b : S.Carrier} (c : S.Carrier)
    (p : prec S a b) : prec S (S.times a c) (S.times b c) :=
  (D.distrib_r c a b).symm.trans (congrArg (fun w => S.times w c) p)

theorem times_mono {S : Signature} (R : ResourceAlgebra S) (D : Dioid S)
    {a b c d : S.Carrier} (p : prec S a b) (q : prec S c d) :
    prec S (S.times a c) (S.times b d) :=
  prec_trans R (times_mono_l D a q) (times_mono_r D d p)

/-- A dioid is an instance of the hypotheses of TokenMonotone. -/
def ordered {S : Signature} (R : ResourceAlgebra S) (D : Dioid S) : OrderedAlgebra where
  Carrier := S.Carrier
  prec := prec S
  oplus := S.plus
  otimes := S.times
  oplus_mono := plus_mono R
  otimes_mono := times_mono R D

theorem eval_mono {S : Signature} (R : ResourceAlgebra S) (D : Dioid S) {V : Type}
    (ρ σ : V → S.Carrier) (h : ∀ v, prec S (ρ v) (σ v)) :
    ∀ e, prec S (eval S ρ e) (eval S σ e)
  | .atom v => h v
  | .alt e f => plus_mono R (eval_mono R D ρ σ h e) (eval_mono R D ρ σ h f)
  | .seq e f => times_mono R D (eval_mono R D ρ σ h e) (eval_mono R D ρ σ h f)

end Ordered

/-! ## A morphism commutes with evaluation -/

theorem hom_eval {S T : Signature} (h : Hom S T) {V : Type} (ρ : V → S.Carrier) :
    ∀ e, h.map (eval S ρ e) = eval T (fun v => h.map (ρ v)) e
  | .atom _ => rfl
  | .alt e f =>
    (h.map_plus (eval S ρ e) (eval S ρ f)).trans
      (cong2 T.plus (hom_eval h ρ e) (hom_eval h ρ f))
  | .seq e f =>
    (h.map_times (eval S ρ e) (eval S ρ f)).trans
      (cong2 T.times (hom_eval h ρ e) (hom_eval h ρ f))

/-! ## The tokens: S-2 by instantiation -/

theorem token_eval_mono_dioid {V : Type} (ρ σ : V → Token)
    (h : ∀ v, join (ρ v) (σ v) = σ v) :
    ∀ e, join (eval tokenSig ρ e) (eval tokenSig σ e) = eval tokenSig σ e :=
  Ordered.eval_mono token_algebra token_dioid ρ σ h

theorem token_eval_mono_le {V : Type} (ρ σ : V → Token) (h : ∀ v, le (ρ v) (σ v))
    (e : Expr V) : le (eval tokenSig ρ e) (eval tokenSig σ e) :=
  join_to_le _ _
    (Ordered.eval_mono token_algebra token_dioid ρ σ
      (fun v => le_to_join (ρ v) (σ v) (h v)) e)

theorem grade_eval {V : Type} (ρ : V → Token) (e : Expr V) :
    grade (eval tokenSig ρ e) = eval minMaxSig (fun v => grade (ρ v)) e :=
  hom_eval grade_hom ρ e

/-! ## The seven values over the tokens -/

def sevenSig : Signature where
  Carrier := Seven
  plus := join7
  times := meet7
  zero := .open7
  one := .proven7

def chain_hom : Hom sevenSig tokenSig where
  map := chain
  map_plus := chain_join
  map_times := chain_meet
  map_zero := rfl
  map_one := rfl

theorem chain_eval {V : Type} (ρ : V → Seven) (e : Expr V) :
    chain (eval sevenSig ρ e) = eval tokenSig (fun v => chain (ρ v)) e :=
  hom_eval chain_hom ρ e

/-- The section of `chain` that takes the lower member of each fibre. -/
def low : Token → Seven
  | .open' => .open7
  | .argued => .mixed
  | .tested => .tested7
  | .postulated => .postulated7
  | .proven => .proven7

/-- The section of `chain` that takes the upper member of each fibre. -/
def high : Token → Seven
  | .open' => .open7
  | .argued => .argued7
  | .tested => .both
  | .postulated => .postulated7
  | .proven => .proven7

theorem chain_low (t : Token) : chain (low t) = t := by cases t <;> rfl

theorem low_join (a b : Token) : low (join a b) = join7 (low a) (low b) := by
  cases a <;> cases b <;> rfl

theorem low_meet (a b : Token) : low (meet a b) = meet7 (low a) (low b) := by
  cases a <;> cases b <;> rfl

theorem chain_high (t : Token) : chain (high t) = t := by cases t <;> rfl

theorem high_join (a b : Token) : high (join a b) = join7 (high a) (high b) := by
  cases a <;> cases b <;> rfl

theorem high_meet (a b : Token) : high (meet a b) = meet7 (high a) (high b) := by
  cases a <;> cases b <;> rfl

def low_hom : Hom tokenSig sevenSig where
  map := low
  map_plus := low_join
  map_times := low_meet
  map_zero := rfl
  map_one := rfl

def high_hom : Hom tokenSig sevenSig where
  map := high
  map_plus := high_join
  map_times := high_meet
  map_zero := rfl
  map_one := rfl

/-- Each result in the chain is the image of a result in the seven values. -/
theorem chain_image {V : Type} (τ : V → Token) (e : Expr V) :
    eval tokenSig τ e = chain (eval sevenSig (fun v => low (τ v)) e) :=
  ((chain_eval (fun v => low (τ v)) e).trans
    (eval_cong tokenSig (fun v => chain (low (τ v))) τ
      (fun v => chain_low (τ v)) e)).symm

end TokenDioid
