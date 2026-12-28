{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- Trust expressions: the top level of the tower in
-- docs/proposals/mathesis-research-programme.adoc ("the chain is an image
-- of the seven values, and the seven values are an image of the trust
-- expression"), and questions Q-1.2 (what does a recheck leg buy?) and
-- Q-2.5 (when are two legs independent?).
--
-- A trust expression is a positive expression (TokenMonotone.Expr) whose
-- atoms are assumptions: "this kernel is sound", "this bridge is
-- faithful".  A scenario says of each assumption whether it holds.
--
-- What is proved, for atoms with a decidable equality.
--   Three statements about trust expressions e and f are equivalent:
--     (1) `Entails e f`: every scenario in which e holds, f holds;
--     (2) `check e f ≡ true`: a finite computation;
--     (3) `InEvery e f`: in every distributive lattice, and for every
--         grading of the assumptions, the grade of e is at most that of f.
--   (`entails→check`, `check→every`, `every→entails`.)  So a comparison of
--   grades is decided without choosing a grade scheme.
--   `complete→lattice` is the converse for the algebra: a preordered
--   algebra with monotone operations (the setting of S-2) in which (1)
--   implies the order of the grades IS a distributive lattice.  With
--   `lattice→complete`, the hypothesis is exactly right.
--   `Critical a e` is one computation: e fails when a alone fails.  It
--   holds exactly when the grade of e is at most the grade of a in every
--   distributive lattice (`critical→below`, `below→critical`).  It is
--   compositional: an assumption is critical to two alternatives exactly
--   when it is critical to both, and to a sequence exactly when it is
--   critical to one of its parts.
--
-- Instances.
--   The five tokens and the seven values are distributive lattices, so
--   both are images of the trust expression in the sense of (3).
--   Three recheck arrangements for one theorem: `rechecks` (two legs, one
--   reader compared both statements) is graded no higher than the reader;
--   `shared` (the same with the Agda kernel) has no single point of
--   failure but falls to two; `separate` (a bridge of its own for each
--   leg) stands after any two failures.
--
-- What is refuted.
--   `cost-not-complete`: in the naturals with maximum and addition both
--   operations are monotone, so S-2 holds, and addition distributes over
--   maximum, but the scenario theorem fails: a cost counts a repeated
--   assumption and a scenario does not.
--   `m3-not-complete`: it fails in the diamond M₃, which is a lattice
--   (`m3Lattice`) and is not distributive.
--   `shared≰separate` and `separate≰shared`: the check also says no.
--
-- Known results.  The equivalence of (1) and (3) is classical: positive
-- Boolean expressions up to equivalence are the free distributive lattice
-- (Birkhoff, Stone), used for query provenance as PosBool(X) by Green,
-- Karvounarakis and Tannen (PODS 2007).  `Critical` is the single point of
-- failure of fault-tree analysis.  No novelty is claimed.
--
-- What is NOT proved here.  That a given receipt has a given trust
-- expression: the three arrangements are models written by hand.  That an
-- assumption holds.  Nothing here changes a grade of PROOF-POLICY §8.
--
-- The import cone is this file, TokenMonotone, TokenSeven, TokenLattice,
-- Agda.Builtin.Nat and Agda.Builtin.Bool.

module TrustExpression where

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Bool using (Bool; true; false)
open import TokenLattice hiding (_⊕_; _⊗_; max)
open import TokenMonotone
open import TokenSeven

------------------------------------------------------------------------
-- The hypotheses: a preorder, and a distributive lattice

record Preorder (A : OrderedAlgebra) : Set where
  open OrderedAlgebra A
  field
    ≼-refl  : ∀ a → a ≼ a
    ≼-trans : ∀ {a b c} → a ≼ b → b ≼ c → a ≼ c

record IsLattice (A : OrderedAlgebra) : Set where
  open OrderedAlgebra A
  field
    ⊕-upperˡ   : ∀ a b → a ≼ (a ⊕ b)
    ⊕-upperʳ   : ∀ a b → b ≼ (a ⊕ b)
    ⊕-least    : ∀ {a b c} → a ≼ c → b ≼ c → (a ⊕ b) ≼ c
    ⊗-lowerˡ   : ∀ a b → (a ⊗ b) ≼ a
    ⊗-lowerʳ   : ∀ a b → (a ⊗ b) ≼ b
    ⊗-greatest : ∀ {a b c} → c ≼ a → c ≼ b → c ≼ (a ⊗ b)

record DistributiveLattice (A : OrderedAlgebra) : Set where
  open OrderedAlgebra A
  field
    isLattice : IsLattice A
    distrib   : ∀ a b c → (a ⊗ (b ⊕ c)) ≼ ((a ⊗ b) ⊕ (a ⊗ c))
  open IsLattice isLattice public

------------------------------------------------------------------------
-- Scenarios: evaluation in the two truth values

infixr 6 _and_
infixr 5 _or_

_and_ : Bool → Bool → Bool
true  and b = b
false and _ = false

_or_ : Bool → Bool → Bool
true  or _ = true
false or b = b

not : Bool → Bool
not true  = false
not false = true

true≢false : true ≡ false → ⊥
true≢false ()

and-intro : ∀ {a b} → a ≡ true → b ≡ true → a and b ≡ true
and-intro refl q = q

and-left : ∀ a {b} → a and b ≡ true → a ≡ true
and-left true _ = refl

and-right : ∀ a {b} → a and b ≡ true → b ≡ true
and-right true p = p

or-left : ∀ {a} b → a ≡ true → a or b ≡ true
or-left _ refl = refl

or-right : ∀ a {b} → b ≡ true → a or b ≡ true
or-right true  _ = refl
or-right false q = q

or-elim : ∀ a {b} {C : Set} → a or b ≡ true →
          (a ≡ true → C) → (b ≡ true → C) → C
or-elim true  _ f _ = f refl
or-elim false p _ g = g p

boolAlgebra : OrderedAlgebra
boolAlgebra = record
  { Carrier = Bool
  ; _≼_     = λ a b → a ≡ true → b ≡ true
  ; _⊕_     = _or_
  ; _⊗_     = _and_
  ; ⊕-mono  = λ {a} {b} {c} {d} f g p →
                or-elim a p (λ q → or-left d (f q)) (λ q → or-right b (g q))
  ; ⊗-mono  = λ {a} {b} {c} {d} f g p →
                and-intro (f (and-left a p)) (g (and-right a p))
  }

boolPreorder : Preorder boolAlgebra
boolPreorder = record { ≼-refl = λ _ p → p ; ≼-trans = λ f g p → g (f p) }

boolLattice : DistributiveLattice boolAlgebra
boolLattice = record
  { isLattice = record
      { ⊕-upperˡ   = λ _ b → or-left b
      ; ⊕-upperʳ   = λ a _ → or-right a
      ; ⊕-least    = λ {a} f g p → or-elim a p f g
      ; ⊗-lowerˡ   = λ a _ → and-left a
      ; ⊗-lowerʳ   = λ a _ → and-right a
      ; ⊗-greatest = λ f g p → and-intro (f p) (g p)
      }
  ; distrib = distr
  }
  where
  distr : ∀ a b c → a and (b or c) ≡ true → (a and b) or (a and c) ≡ true
  distr true _ _ p = p

grade-of : (A : OrderedAlgebra) {V : Set} →
           (V → OrderedAlgebra.Carrier A) → Expr V → OrderedAlgebra.Carrier A
grade-of A = Positive.eval A

holds : {V : Set} → (V → Bool) → Expr V → Bool
holds = grade-of boolAlgebra

holds-mono : {V : Set} (ν μ : V → Bool) →
             (∀ v → ν v ≡ true → μ v ≡ true) →
             ∀ e → holds ν e ≡ true → holds μ e ≡ true
holds-mono = Positive.eval-mono boolAlgebra

-- The three statements.
Entails : {V : Set} → Expr V → Expr V → Set
Entails {V} e f = ∀ (ν : V → Bool) → holds ν e ≡ true → holds ν f ≡ true

GradedBelow : (A : OrderedAlgebra) {V : Set} → Expr V → Expr V → Set
GradedBelow A {V} e f =
  ∀ (ρ : V → OrderedAlgebra.Carrier A) →
  OrderedAlgebra._≼_ A (grade-of A ρ e) (grade-of A ρ f)

InEvery : {V : Set} → Expr V → Expr V → Set₁
InEvery e f = ∀ (A : OrderedAlgebra) → Preorder A → DistributiveLattice A →
              GradedBelow A e f

------------------------------------------------------------------------
-- Atoms with a decidable equality

record DecEq (V : Set) : Set where
  field
    _==_    : V → V → Bool
    ==-refl : ∀ v → (v == v) ≡ true
    ==-true : ∀ v w → (v == w) ≡ true → v ≡ w

-- A clause: assumptions that hold together.
data Clause (V : Set) : Set where
  one  : V → Clause V
  _,,_ : Clause V → Clause V → Clause V

every : {V : Set} → Expr V → (Clause V → Bool) → Bool
every (atom v)  k = k (one v)
every (alt e f) k = every e k and every f k
every (seq e f) k = every e (λ C → every f (λ D → k (C ,, D)))

module Decide {V : Set} (E : DecEq V) where
  open DecEq E

  -- The least scenario in which the assumptions of a clause hold.
  only : Clause V → V → Bool
  only (one w)  v = w == v
  only (C ,, D) v = only C v or only D v

  -- Every clause of e, taken as a scenario, makes f hold.
  check : Expr V → Expr V → Bool
  check e f = every e (λ C → holds (only C) f)

  ----------------------------------------------------------------------
  -- (1) → (2)

  every-intro : ∀ e (k : Clause V → Bool) →
                (∀ C → holds (only C) e ≡ true → k C ≡ true) →
                every e k ≡ true
  every-intro (atom v)  k h = h (one v) (==-refl v)
  every-intro (alt e f) k h =
    and-intro (every-intro e k (λ C p → h C (or-left _ p)))
              (every-intro f k (λ C p → h C (or-right (holds (only C) e) p)))
  every-intro (seq e f) k h =
    every-intro e _ (λ C p → every-intro f _ (λ D q → h (C ,, D)
      (and-intro
        (holds-mono (only C) (only (C ,, D)) (λ v → or-left _) e p)
        (holds-mono (only D) (only (C ,, D)) (λ v → or-right (only C v)) f q))))

  entails→check : ∀ (e f : Expr V) → Entails e f → check e f ≡ true
  entails→check e f h = every-intro e _ (λ C → h (only C))

  ----------------------------------------------------------------------
  -- (2) → (3)

  module _ (A : OrderedAlgebra) (P : Preorder A) (L : DistributiveLattice A)
           (ρ : V → OrderedAlgebra.Carrier A) where
    open OrderedAlgebra A
    open Preorder P
    open DistributiveLattice L

    private
      eval : Expr V → Carrier
      eval = grade-of A ρ

    meets : Clause V → Carrier
    meets (one v)  = ρ v
    meets (C ,, D) = meets C ⊗ meets D

    meets-lower : ∀ C v → only C v ≡ true → meets C ≼ ρ v
    meets-lower (one w)  v p with ==-true w v p
    ... | refl = ≼-refl (ρ w)
    meets-lower (C ,, D) v p = or-elim (only C v) p
      (λ q → ≼-trans (⊗-lowerˡ _ _) (meets-lower C v q))
      (λ q → ≼-trans (⊗-lowerʳ _ _) (meets-lower D v q))

    clause-below : ∀ C f → holds (only C) f ≡ true → meets C ≼ eval f
    clause-below C (atom v)  p = meets-lower C v p
    clause-below C (alt f g) p = or-elim (holds (only C) f) p
      (λ q → ≼-trans (clause-below C f q) (⊕-upperˡ _ _))
      (λ q → ≼-trans (clause-below C g q) (⊕-upperʳ _ _))
    clause-below C (seq f g) p =
      ⊗-greatest (clause-below C f (and-left (holds (only C) f) p))
                 (clause-below C g (and-right (holds (only C) f) p))

    ⊗-swap : ∀ a b → (a ⊗ b) ≼ (b ⊗ a)
    ⊗-swap a b = ⊗-greatest (⊗-lowerʳ a b) (⊗-lowerˡ a b)

    -- What is below x beside each clause of e is below x beside e.
    every-elim : ∀ e (k : Clause V → Bool) z x → every e k ≡ true →
                 (∀ C → k C ≡ true → (meets C ⊗ z) ≼ x) →
                 (eval e ⊗ z) ≼ x
    every-elim (atom v)  k z x p h = h (one v) p
    every-elim (alt e f) k z x p h =
      ≼-trans (⊗-swap _ z)
      (≼-trans (distrib z (eval e) (eval f))
      (⊕-least
        (≼-trans (⊗-swap z _) (every-elim e k z x (and-left (every e k) p) h))
        (≼-trans (⊗-swap z _) (every-elim f k z x (and-right (every e k) p) h))))
    every-elim (seq e f) k z x p h =
      ≼-trans assoc
      (every-elim e _ (eval f ⊗ z) x p (λ C q →
        ≼-trans (rotate (meets C))
        (every-elim f _ (meets C ⊗ z) x q (λ D r →
          ≼-trans (regroup (meets C) (meets D)) (h (C ,, D) r)))))
      where
      assoc : ((eval e ⊗ eval f) ⊗ z) ≼ (eval e ⊗ (eval f ⊗ z))
      assoc = ⊗-greatest (≼-trans (⊗-lowerˡ _ _) (⊗-lowerˡ _ _))
                         (⊗-mono (⊗-lowerʳ _ _) (≼-refl z))
      rotate : ∀ c → (c ⊗ (eval f ⊗ z)) ≼ (eval f ⊗ (c ⊗ z))
      rotate c = ⊗-greatest (≼-trans (⊗-lowerʳ _ _) (⊗-lowerˡ _ _))
                            (⊗-mono (≼-refl c) (⊗-lowerʳ _ _))
      regroup : ∀ c d → (d ⊗ (c ⊗ z)) ≼ ((c ⊗ d) ⊗ z)
      regroup c d = ⊗-greatest
        (⊗-greatest (≼-trans (⊗-lowerʳ _ _) (⊗-lowerˡ _ _)) (⊗-lowerˡ _ _))
        (≼-trans (⊗-lowerʳ _ _) (⊗-lowerʳ _ _))

    check-sound : ∀ e f → check e f ≡ true → eval e ≼ eval f
    check-sound e f p =
      ≼-trans (⊗-greatest (≼-refl _) (≼-refl _))
      (every-elim e _ (eval e) (eval f) p
        (λ C q → ≼-trans (⊗-lowerˡ _ _) (clause-below C f q)))

  check→every : ∀ (e f : Expr V) → check e f ≡ true → InEvery e f
  check→every e f p A P L ρ = check-sound A P L ρ e f p

  ----------------------------------------------------------------------
  -- (3) → (1), and the main theorem in one step

  every→entails : ∀ (e f : Expr V) → InEvery e f → Entails e f
  every→entails e f h = h boolAlgebra boolPreorder boolLattice

  entails→every : ∀ (e f : Expr V) → Entails e f → InEvery e f
  entails→every e f h = check→every e f (entails→check e f h)

  ----------------------------------------------------------------------
  -- Critical assumptions: single points of failure

  -- Every assumption holds but a.
  except : V → V → Bool
  except a v = not (a == v)

  Critical : V → Expr V → Set
  Critical a e = holds (except a) e ≡ false

  critical→entails : ∀ (a : V) (e : Expr V) → Critical a e → Entails e (atom a)
  critical→entails a e c ν p = decide (ν a) refl
    where
    inside : ν a ≡ false → ∀ v → ν v ≡ true → except a v ≡ true
    inside na v q = go (a == v) refl
      where
      go : ∀ b → (a == v) ≡ b → not (a == v) ≡ true
      go false r = cong not r
      go true  r with ==-true a v r
      ... | refl = ⊥-elim (true≢false (trans (sym q) na))
        where
        ⊥-elim : {X : Set} → ⊥ → X
        ⊥-elim ()
    decide : ∀ b → ν a ≡ b → ν a ≡ true
    decide true  r = r
    decide false r
      with trans (sym (holds-mono ν (except a) (inside r) e p)) c
    ... | ()

  -- A critical assumption bounds the grade, in every grade scheme that is
  -- a distributive lattice.
  critical→below : ∀ (a : V) (e : Expr V) → Critical a e → InEvery e (atom a)
  critical→below a e c = entails→every e (atom a) (critical→entails a e c)

  below→critical : ∀ (a : V) (e : Expr V) → InEvery e (atom a) → Critical a e
  below→critical a e h = go (holds (except a) e) refl
    where
    self : except a a ≡ false
    self = cong not (==-refl a)
    go : ∀ b → holds (except a) e ≡ b → holds (except a) e ≡ false
    go false r = r
    go true  r
      with trans (sym (every→entails e (atom a) h (except a) r)) self
    ... | ()

  -- Q-2.5.  Alternatives share a point of failure exactly when it is one
  -- for each of them; a sequence inherits the points of each part.
  critical-alt : ∀ a e f → Critical a e → Critical a f → Critical a (alt e f)
  critical-alt a e f c d = trans (cong (_or holds (except a) f) c) d

  critical-altˡ : ∀ a e f → Critical a (alt e f) → Critical a e
  critical-altˡ a e f c with holds (except a) e
  ... | false = refl

  critical-altʳ : ∀ a e f → Critical a (alt e f) → Critical a f
  critical-altʳ a e f c with holds (except a) e
  ... | false = c

  critical-seqˡ : ∀ a e f → Critical a e → Critical a (seq e f)
  critical-seqˡ a e f c = cong (_and holds (except a) f) c

  critical-seqʳ : ∀ a e f → Critical a f → Critical a (seq e f)
  critical-seqʳ a e f c with holds (except a) e
  ... | true  = c
  ... | false = refl

  critical-seq : ∀ a e f → Critical a (seq e f) → Critical a e ⊎ Critical a f
  critical-seq a e f c with holds (except a) e
  ... | true  = inj₂ c
  ... | false = inj₁ refl

------------------------------------------------------------------------
-- The converse: only distributive lattices are determined by scenarios

eqNat : Nat → Nat → Bool
eqNat zero    zero    = true
eqNat zero    (suc _) = false
eqNat (suc _) zero    = false
eqNat (suc m) (suc n) = eqNat m n

natDecEq : DecEq Nat
natDecEq = record { _==_ = eqNat ; ==-refl = r ; ==-true = t }
  where
  r : ∀ n → eqNat n n ≡ true
  r zero    = refl
  r (suc n) = r n
  t : ∀ m n → eqNat m n ≡ true → m ≡ n
  t zero    zero    _ = refl
  t (suc m) (suc n) p = cong suc (t m n p)

ScenarioComplete : OrderedAlgebra → Set
ScenarioComplete A = ∀ (e f : Expr Nat) → Entails e f → GradedBelow A e f

lattice→complete : ∀ A → Preorder A → DistributiveLattice A →
                   ScenarioComplete A
lattice→complete A P L e f h = Decide.entails→every natDecEq e f h A P L

complete→lattice : ∀ A → Preorder A → ScenarioComplete A →
                   DistributiveLattice A
complete→lattice A P S = record
  { isLattice = record
      { ⊕-upperˡ   = λ a b → S x (alt x y) (λ ν → or-left _) (three a b b)
      ; ⊕-upperʳ   = λ a b → S y (alt x y) (λ ν → or-right (ν 0)) (three a b b)
      ; ⊕-least    = λ {a} {b} {c} p q → ≼-trans (⊕-mono p q)
                       (S (alt x x) x (λ ν p → or-elim (ν 0) p (λ q → q) (λ q → q))
                          (three c c c))
      ; ⊗-lowerˡ   = λ a b → S (seq x y) x (λ ν → and-left (ν 0)) (three a b b)
      ; ⊗-lowerʳ   = λ a b → S (seq x y) y (λ ν → and-right (ν 0)) (three a b b)
      ; ⊗-greatest = λ {a} {b} {c} p q → ≼-trans
                       (S x (seq x x) (λ ν p → and-intro p p) (three c c c))
                       (⊗-mono p q)
      }
  ; distrib = λ a b c → S (seq x (alt y z)) (alt (seq x y) (seq x z))
                   (λ ν → DistributiveLattice.distrib boolLattice (ν 0) (ν 1) (ν 2))
                   (three a b c)
  }
  where
  open OrderedAlgebra A
  open Preorder P
  x y z : Expr Nat
  x = atom 0
  y = atom 1
  z = atom 2
  three : Carrier → Carrier → Carrier → Nat → Carrier
  three a b c zero          = a
  three a b c (suc zero)    = b
  three a b c (suc (suc _)) = c

------------------------------------------------------------------------
-- The tokens and the seven values are distributive lattices

module FromEquations
  {A : Set} (_∙_ _+_ : A → A → A)
  (∙-comm    : ∀ a b → a ∙ b ≡ b ∙ a)
  (∙-assoc   : ∀ a b c → (a ∙ b) ∙ c ≡ a ∙ (b ∙ c))
  (∙-idem    : ∀ a → a ∙ a ≡ a)
  (+-comm    : ∀ a b → a + b ≡ b + a)
  (absorb    : ∀ a b → a ∙ (a + b) ≡ a)
  (∙-distr   : ∀ a b c → a ∙ (b + c) ≡ (a ∙ b) + (a ∙ c))
  where

  _⊑_ : A → A → Set
  a ⊑ b = a ∙ b ≡ a

  ⊑-refl : ∀ a → a ⊑ a
  ⊑-refl = ∙-idem

  ⊑-trans : ∀ {a b c} → a ⊑ b → b ⊑ c → a ⊑ c
  ⊑-trans {a} {b} {c} p q =
    trans (cong (_∙ c) (sym p))
    (trans (∙-assoc a b c) (trans (cong (a ∙_) q) p))

  lowerˡ : ∀ a b → (a ∙ b) ⊑ a
  lowerˡ a b = trans (∙-comm (a ∙ b) a)
    (trans (sym (∙-assoc a a b)) (cong (_∙ b) (∙-idem a)))

  lowerʳ : ∀ a b → (a ∙ b) ⊑ b
  lowerʳ a b = trans (∙-assoc a b b) (cong (a ∙_) (∙-idem b))

  greatest : ∀ {a b c} → c ⊑ a → c ⊑ b → c ⊑ (a ∙ b)
  greatest {a} {b} {c} p q =
    trans (sym (∙-assoc c a b)) (trans (cong (_∙ b) p) q)

  upperʳ : ∀ a b → b ⊑ (a + b)
  upperʳ a b = trans (cong (b ∙_) (+-comm a b)) (absorb b a)

  least : ∀ {a b c} → a ⊑ c → b ⊑ c → (a + b) ⊑ c
  least {a} {b} {c} p q =
    trans (∙-comm (a + b) c)
    (trans (∙-distr c a b)
    (trans (cong (_+ (c ∙ b)) (trans (∙-comm c a) p))
           (cong (a +_) (trans (∙-comm c b) q))))

  algebra : OrderedAlgebra
  algebra = record
    { Carrier = A ; _≼_ = _⊑_ ; _⊕_ = _+_ ; _⊗_ = _∙_
    ; ⊕-mono = λ {a} {b} {c} {d} p q →
        least (⊑-trans p (absorb b d)) (⊑-trans q (upperʳ b d))
    ; ⊗-mono = λ {a} {b} {c} {d} p q →
        greatest (⊑-trans (lowerˡ a c) p) (⊑-trans (lowerʳ a c) q)
    }

  preorder : Preorder algebra
  preorder = record { ≼-refl = ⊑-refl ; ≼-trans = ⊑-trans }

  lattice : DistributiveLattice algebra
  lattice = record
    { isLattice = record
        { ⊕-upperˡ = absorb ; ⊕-upperʳ = upperʳ ; ⊕-least = least
        ; ⊗-lowerˡ = lowerˡ ; ⊗-lowerʳ = lowerʳ ; ⊗-greatest = greatest
        }
    ; distrib = λ a b c → trans (cong (_∙ ((a ∙ b) + (a ∙ c))) (∙-distr a b c))
                                (trans (∙-idem _) (sym (∙-distr a b c)))
    }

module Tokens = FromEquations _⊓_ _⊔_ ⊓-comm ⊓-assoc ⊓-idem ⊔-comm
                              absorb-⊓⊔ ⊓-distrib-⊔
module Sevens = FromEquations _∧_ _∨_ ∧-comm ∧-assoc ∧-idem ∨-comm
                              absorb-∧∨ ∧-distrib-∨

-- The order of the token algebra of TokenMonotone is the same relation, so
-- its grades are determined by scenarios as well.
tokenLattice : DistributiveLattice tokenAlgebra
tokenLattice = record
  { isLattice = record { IsLattice (DistributiveLattice.isLattice Tokens.lattice) }
  ; distrib   = DistributiveLattice.distrib Tokens.lattice
  }

tokenPreorder : Preorder tokenAlgebra
tokenPreorder = record { Preorder Tokens.preorder }

------------------------------------------------------------------------
-- Q-1.2 and Q-2.5: three arrangements of recheck legs for one theorem

data Assumption : Set where
  agda rocq lean : Assumption           -- the kernel is sound
  rocq-bridge lean-bridge : Assumption  -- the leg states the same theorem
  reader : Assumption                   -- one reader compared both legs

same? : Assumption → Assumption → Bool
same? agda        agda        = true
same? rocq        rocq        = true
same? lean        lean        = true
same? rocq-bridge rocq-bridge = true
same? lean-bridge lean-bridge = true
same? reader      reader      = true
same? _           _           = false

assumptionDecEq : DecEq Assumption
assumptionDecEq = record { _==_ = same? ; ==-refl = r ; ==-true = t }
  where
  r : ∀ a → same? a a ≡ true
  r agda        = refl
  r rocq        = refl
  r lean        = refl
  r rocq-bridge = refl
  r lean-bridge = refl
  r reader      = refl
  t : ∀ a b → same? a b ≡ true → a ≡ b
  t agda        agda        _ = refl
  t rocq        rocq        _ = refl
  t lean        lean        _ = refl
  t rocq-bridge rocq-bridge _ = refl
  t lean-bridge lean-bridge _ = refl
  t reader      reader      _ = refl

open Decide assumptionDecEq

rechecks shared separate : Expr Assumption
rechecks = alt (seq (atom rocq) (atom reader)) (seq (atom lean) (atom reader))
shared   = alt (atom agda) rechecks
separate = alt (atom agda) (alt (seq (atom rocq) (atom rocq-bridge))
                                (seq (atom lean) (atom lean-bridge)))

-- Two legs that one reader compared are graded no higher than the reader,
-- in every distributive lattice.
reader-bounds : InEvery rechecks (atom reader)
reader-bounds = critical→below reader rechecks refl

-- For the five tokens: a proven kernel and an argued comparison give at
-- most an argued recheck.
token-reader-bounds : ∀ (ρ : Assumption → Token) →
                      grade-of tokenAlgebra ρ rechecks ≤ ρ reader
token-reader-bounds = reader-bounds tokenAlgebra tokenPreorder tokenLattice

-- They are worth exactly one bridge, used once.
factored : Expr Assumption
factored = seq (alt (atom rocq) (atom lean)) (atom reader)

rechecks-factor : InEvery rechecks factored
rechecks-factor = check→every rechecks factored refl

rechecks-factor′ : InEvery factored rechecks
rechecks-factor′ = check→every factored rechecks refl

-- A recheck never lowers the grade of the Agda proof.
recheck-adds : InEvery (atom agda) shared
recheck-adds = check→every (atom agda) shared refl

-- The check refuses: neither arrangement of the bridges is below the other,
-- because they rest on different assumptions.
shared≰separate : InEvery shared separate → ⊥
shared≰separate h
  with entails→check shared separate (every→entails shared separate h)
... | ()

separate≰shared : InEvery separate shared → ⊥
separate≰shared h
  with entails→check separate shared (every→entails separate shared h)
... | ()

shared-no-single : ∀ a → Critical a shared → ⊥
shared-no-single agda        ()
shared-no-single rocq        ()
shared-no-single lean        ()
shared-no-single rocq-bridge ()
shared-no-single lean-bridge ()
shared-no-single reader      ()

except₂ : Assumption → Assumption → Assumption → Bool
except₂ a b v = except a v and except b v

shared-falls-to-two : holds (except₂ agda reader) shared ≡ false
shared-falls-to-two = refl

everyAssumption : (Assumption → Bool) → Bool
everyAssumption p =
  p agda and p rocq and p lean and p rocq-bridge and p lean-bridge and p reader

everyAssumption-elim : ∀ p → everyAssumption p ≡ true → ∀ a → p a ≡ true
everyAssumption-elim p h agda = and-left (p agda) h
everyAssumption-elim p h rocq = and-left (p rocq) (and-right (p agda) h)
everyAssumption-elim p h lean =
  and-left (p lean) (and-right (p rocq) (and-right (p agda) h))
everyAssumption-elim p h rocq-bridge =
  and-left (p rocq-bridge)
    (and-right (p lean) (and-right (p rocq) (and-right (p agda) h)))
everyAssumption-elim p h lean-bridge =
  and-left (p lean-bridge) (and-right (p rocq-bridge)
    (and-right (p lean) (and-right (p rocq) (and-right (p agda) h))))
everyAssumption-elim p h reader =
  and-right (p lean-bridge) (and-right (p rocq-bridge)
    (and-right (p lean) (and-right (p rocq) (and-right (p agda) h))))

separate-stands-after-two : ∀ a b → holds (except₂ a b) separate ≡ true
separate-stands-after-two a =
  everyAssumption-elim (λ b → holds (except₂ a b) separate)
    (everyAssumption-elim
      (λ a → everyAssumption (λ b → holds (except₂ a b) separate)) refl a)

------------------------------------------------------------------------
-- Both hypotheses on the algebra are needed

leq : Nat → Nat → Bool
leq zero    _       = true
leq (suc _) zero    = false
leq (suc m) (suc n) = leq m n

plus max : Nat → Nat → Nat
plus zero    n = n
plus (suc m) n = suc (plus m n)
max zero    n       = n
max (suc m) zero    = suc m
max (suc m) (suc n) = suc (max m n)

leq-refl : ∀ m → leq m m ≡ true
leq-refl zero    = refl
leq-refl (suc m) = leq-refl m

leq-trans : ∀ a b c → leq a b ≡ true → leq b c ≡ true → leq a c ≡ true
leq-trans zero    _       _       _ _ = refl
leq-trans (suc a) (suc b) (suc c) p q = leq-trans a b c p q

leq-suc : ∀ m n → leq m n ≡ true → leq m (suc n) ≡ true
leq-suc zero    _       _ = refl
leq-suc (suc m) (suc n) p = leq-suc m n p

plus-mono : ∀ a b c d → leq a b ≡ true → leq c d ≡ true →
            leq (plus a c) (plus b d) ≡ true
plus-mono zero    zero    c d _ q = q
plus-mono zero    (suc b) c d _ q =
  leq-suc c (plus b d) (plus-mono zero b c d refl q)
plus-mono (suc a) (suc b) c d p q = plus-mono a b c d p q

max-upperˡ : ∀ m n → leq m (max m n) ≡ true
max-upperˡ zero    _       = refl
max-upperˡ (suc m) zero    = leq-refl m
max-upperˡ (suc m) (suc n) = max-upperˡ m n

max-upperʳ : ∀ m n → leq n (max m n) ≡ true
max-upperʳ zero    n       = leq-refl n
max-upperʳ (suc m) zero    = refl
max-upperʳ (suc m) (suc n) = max-upperʳ m n

max-least : ∀ m n k → leq m k ≡ true → leq n k ≡ true → leq (max m n) k ≡ true
max-least zero    n       k       _ q = q
max-least (suc m) zero    k       p _ = p
max-least (suc m) (suc n) (suc k) p q = max-least m n k p q

costAlgebra : OrderedAlgebra
costAlgebra = record
  { Carrier = Nat ; _≼_ = λ a b → leq a b ≡ true ; _⊕_ = max ; _⊗_ = plus
  ; ⊕-mono = λ {a} {b} {c} {d} p q → max-least a c (max b d)
      (leq-trans a b (max b d) p (max-upperˡ b d))
      (leq-trans c d (max b d) q (max-upperʳ b d))
  ; ⊗-mono = λ {a} {b} {c} {d} → plus-mono a b c d
  }

costPreorder : Preorder costAlgebra
costPreorder = record
  { ≼-refl = leq-refl ; ≼-trans = λ {a} {b} {c} → leq-trans a b c }

plus-distrib-max : ∀ a b c → plus a (max b c) ≡ max (plus a b) (plus a c)
plus-distrib-max zero    b c = refl
plus-distrib-max (suc a) b c = cong suc (plus-distrib-max a b c)

cost-not-complete : ScenarioComplete costAlgebra → ⊥
cost-not-complete S
  with S (seq (atom 0) (atom 0)) (atom 0) (λ ν → and-left (ν 0)) (λ _ → 1)
... | ()

-- The diamond: a bottom, three incomparable members and a top.
data M₃ : Set where
  bot p₁ p₂ p₃ top : M₃

below : M₃ → M₃ → Bool
below bot _   = true
below _   top = true
below p₁  p₁  = true
below p₂  p₂  = true
below p₃  p₃  = true
below _   _   = false

meet₃ : M₃ → M₃ → M₃
meet₃ top b   = b
meet₃ a   top = a
meet₃ p₁  p₁  = p₁
meet₃ p₂  p₂  = p₂
meet₃ p₃  p₃  = p₃
meet₃ _   _   = bot

join₃ : M₃ → M₃ → M₃
join₃ bot b   = b
join₃ a   bot = a
join₃ p₁  p₁  = p₁
join₃ p₂  p₂  = p₂
join₃ p₃  p₃  = p₃
join₃ _   _   = top

all₃ : (M₃ → Bool) → Bool
all₃ p = p bot and p p₁ and p p₂ and p p₃ and p top

all₃-elim : ∀ p → all₃ p ≡ true → ∀ a → p a ≡ true
all₃-elim p h bot = and-left (p bot) h
all₃-elim p h p₁  = and-left (p p₁) (and-right (p bot) h)
all₃-elim p h p₂  = and-left (p p₂) (and-right (p p₁) (and-right (p bot) h))
all₃-elim p h p₃  =
  and-left (p p₃) (and-right (p p₂) (and-right (p p₁) (and-right (p bot) h)))
all₃-elim p h top =
  and-right (p p₃) (and-right (p p₂) (and-right (p p₁) (and-right (p bot) h)))

implies : Bool → Bool → Bool
implies a b = not a or b

implies-elim : ∀ {a b} → implies a b ≡ true → a ≡ true → b ≡ true
implies-elim h refl = h

below-refl : ∀ a → below a a ≡ true
below-refl = all₃-elim _ refl

m3-upperˡ : ∀ a b → below a (join₃ a b) ≡ true
m3-upperˡ a = all₃-elim _
  (all₃-elim (λ a → all₃ (λ b → below a (join₃ a b))) refl a)

m3-upperʳ : ∀ a b → below b (join₃ a b) ≡ true
m3-upperʳ a = all₃-elim _
  (all₃-elim (λ a → all₃ (λ b → below b (join₃ a b))) refl a)

m3-lowerˡ : ∀ a b → below (meet₃ a b) a ≡ true
m3-lowerˡ a = all₃-elim _
  (all₃-elim (λ a → all₃ (λ b → below (meet₃ a b) a)) refl a)

m3-lowerʳ : ∀ a b → below (meet₃ a b) b ≡ true
m3-lowerʳ a = all₃-elim _
  (all₃-elim (λ a → all₃ (λ b → below (meet₃ a b) b)) refl a)

private
  trans₃ least₃ greatest₃ : M₃ → M₃ → M₃ → Bool
  trans₃    a b c = implies (below a b) (implies (below b c) (below a c))
  least₃    a b c = implies (below a c) (implies (below b c) (below (join₃ a b) c))
  greatest₃ a b c = implies (below c a) (implies (below c b) (below c (meet₃ a b)))

  all³ : (t : M₃ → M₃ → M₃ → Bool) →
         all₃ (λ a → all₃ (λ b → all₃ (t a b))) ≡ true →
         ∀ a b c → t a b c ≡ true
  all³ t h a b = all₃-elim (t a b)
    (all₃-elim (λ b → all₃ (t a b))
      (all₃-elim (λ a → all₃ (λ b → all₃ (t a b))) h a) b)

m3-trans : ∀ a b c → below a b ≡ true → below b c ≡ true → below a c ≡ true
m3-trans a b c p q = implies-elim {below b c}
  (implies-elim {below a b} (all³ trans₃ refl a b c) p) q

m3-least : ∀ a b c → below a c ≡ true → below b c ≡ true →
           below (join₃ a b) c ≡ true
m3-least a b c p q = implies-elim {below b c}
  (implies-elim {below a c} (all³ least₃ refl a b c) p) q

m3-greatest : ∀ a b c → below c a ≡ true → below c b ≡ true →
              below c (meet₃ a b) ≡ true
m3-greatest a b c p q = implies-elim {below c b}
  (implies-elim {below c a} (all³ greatest₃ refl a b c) p) q

m3Algebra : OrderedAlgebra
m3Algebra = record
  { Carrier = M₃ ; _≼_ = λ a b → below a b ≡ true ; _⊕_ = join₃ ; _⊗_ = meet₃
  ; ⊕-mono = λ {a} {b} {c} {d} p q → m3-least a c (join₃ b d)
      (m3-trans a b _ p (m3-upperˡ b d)) (m3-trans c d _ q (m3-upperʳ b d))
  ; ⊗-mono = λ {a} {b} {c} {d} p q → m3-greatest b d (meet₃ a c)
      (m3-trans _ a b (m3-lowerˡ a c) p) (m3-trans _ c d (m3-lowerʳ a c) q)
  }

m3Preorder : Preorder m3Algebra
m3Preorder = record
  { ≼-refl = below-refl ; ≼-trans = λ {a} {b} {c} → m3-trans a b c }

m3Lattice : IsLattice m3Algebra
m3Lattice = record
  { ⊕-upperˡ   = m3-upperˡ
  ; ⊕-upperʳ   = m3-upperʳ
  ; ⊕-least    = λ {a} {b} {c} → m3-least a b c
  ; ⊗-lowerˡ   = m3-lowerˡ
  ; ⊗-lowerʳ   = m3-lowerʳ
  ; ⊗-greatest = λ {a} {b} {c} → m3-greatest a b c
  }

m3-not-complete : ScenarioComplete m3Algebra → ⊥
m3-not-complete S
  with DistributiveLattice.distrib (complete→lattice m3Algebra m3Preorder S)
         p₁ p₂ p₃
... | ()
