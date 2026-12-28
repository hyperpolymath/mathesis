{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- When a threshold gate can be moved from a composite to its parts.
--
-- A gate accepts a grade at or above its threshold.  Take a trust
-- expression and a grading of its assumptions.  Either grade the whole and
-- put the gate on the result, or put the gate on each assumption and
-- evaluate the expression on yes and no.  Do the two agree?  This bears on
-- outcomes B and C of experiment X-PF1
-- (docs/proposals/mathesis-research-programme.adoc): what changes for a
-- gate when the five tokens are replaced by the seven values.
--
-- What is proved, for any preordered lattice; distributivity is not used.
--   `parts→whole`: if the expression holds on the gated assumptions, then
--   the grade of the whole passes.  Gating the parts never accepts too
--   much.
--   `passes-seq`: a gate always commutes with sequence.
--   `prime→commutes`, `commutes→prime`: the gate agrees with every
--   expression and grading exactly when it is join-prime: it accepts a
--   join only if it accepts one of the two members.
--
-- Instances.
--   Every gate on the five tokens is join-prime (`token-gates-commute`).
--   On the seven values every gate is, except the one at `both`
--   (`seven-gates-commute`, `both-not-prime`).  One argued attempt and one
--   tested attempt pass that gate together and neither passes it alone
--   (`both-counterexample`).  Two gates on the parts do suffice: the whole
--   passes at `both` exactly when the expression holds on the parts gated
--   at argued and also on the parts gated at tested (`both-from-parts`).
--   Every gate on the tokens is a gate on the seven values (`chain-gate`),
--   at a threshold where gates commute (`chain-gate-commutes`).  So moving
--   a gate that reads the tokens to the seven values does not change its
--   answer.
--
-- Known results.  That join-prime elements are exactly the ones whose
-- up-sets are prime filters, and so give lattice maps to the two truth
-- values, is standard lattice theory.  No novelty is claimed.
--
-- What is NOT proved here.  Which gates the estate uses.  That is the
-- empirical part of X-PF1, and this file does not decide its outcome.
--
-- The import cone is this file, TrustExpression, TokenMonotone, TokenSeven,
-- TokenLattice, Agda.Builtin.Nat and Agda.Builtin.Bool.

module TrustGate where

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Bool using (Bool; true; false)
open import TokenLattice hiding (_⊕_; _⊗_; max)
open import TokenMonotone
open import TokenSeven
open import TrustExpression

record Gate (A : OrderedAlgebra) : Set where
  open OrderedAlgebra A
  field
    threshold    : Carrier
    passes       : Carrier → Bool
    passes→above : ∀ x → passes x ≡ true → threshold ≼ x
    above→passes : ∀ x → threshold ≼ x → passes x ≡ true

  JoinPrime : Set
  JoinPrime = ∀ x y → passes (x ⊕ y) ≡ true → passes x or passes y ≡ true

  -- Grading the whole and then gating agrees with gating the parts.
  CommutesWith : {V : Set} → Expr V → Set
  CommutesWith {V} e = ∀ (ρ : V → Carrier) →
    passes (grade-of A ρ e) ≡ holds (λ v → passes (ρ v)) e

-- Two truth values with the same yes are equal.
same-truth : ∀ a b → (a ≡ true → b ≡ true) → (b ≡ true → a ≡ true) → a ≡ b
same-truth true  true  _ _ = refl
same-truth false false _ _ = refl
same-truth true  false f _ = sym (f refl)
same-truth false true  _ g = g refl

module Gates (A : OrderedAlgebra) (P : Preorder A) (L : IsLattice A)
             (G : Gate A) where
  open OrderedAlgebra A
  open Preorder P
  open IsLattice L
  open Gate G

  passes-mono : ∀ x y → x ≼ y → passes x ≡ true → passes y ≡ true
  passes-mono x y le p = above→passes y (≼-trans (passes→above x p) le)

  passes-seq : ∀ x y → passes (x ⊗ y) ≡ passes x and passes y
  passes-seq x y = same-truth _ _
    (λ p → and-intro (passes-mono _ x (⊗-lowerˡ x y) p)
                     (passes-mono _ y (⊗-lowerʳ x y) p))
    (λ p → above→passes _ (⊗-greatest
             (passes→above x (and-left (passes x) p))
             (passes→above y (and-right (passes x) p))))

  passes-alt : ∀ x y → passes x or passes y ≡ true → passes (x ⊕ y) ≡ true
  passes-alt x y p = or-elim (passes x) p
    (passes-mono x _ (⊕-upperˡ x y)) (passes-mono y _ (⊕-upperʳ x y))

  module _ {V : Set} (ρ : V → Carrier) where
    private
      gated : V → Bool
      gated v = passes (ρ v)

    parts→whole : ∀ e → holds gated e ≡ true → passes (grade-of A ρ e) ≡ true
    parts→whole (atom v)  p = p
    parts→whole (alt e f) p = passes-alt _ _ (or-elim (holds gated e) p
      (λ q → or-left _ (parts→whole e q))
      (λ q → or-right (passes (grade-of A ρ e)) (parts→whole f q)))
    parts→whole (seq e f) p = trans (passes-seq _ _)
      (and-intro (parts→whole e (and-left (holds gated e) p))
                 (parts→whole f (and-right (holds gated e) p)))

    whole→parts : JoinPrime →
                  ∀ e → passes (grade-of A ρ e) ≡ true → holds gated e ≡ true
    whole→parts J (atom v)  p = p
    whole→parts J (alt e f) p = or-elim (passes (grade-of A ρ e)) (J _ _ p)
      (λ q → or-left _ (whole→parts J e q))
      (λ q → or-right (holds gated e) (whole→parts J f q))
    whole→parts J (seq e f) p =
      and-intro (whole→parts J e (and-left _ q)) (whole→parts J f (and-right _ q))
      where
      q : passes (grade-of A ρ e) and passes (grade-of A ρ f) ≡ true
      q = trans (sym (passes-seq _ _)) p

  prime→commutes : JoinPrime → {V : Set} (e : Expr V) → CommutesWith e
  prime→commutes J e ρ =
    same-truth _ _ (whole→parts ρ J e) (parts→whole ρ e)

  -- One expression is enough: two alternatives.
  commutes→prime : CommutesWith (alt (atom true) (atom false)) → JoinPrime
  commutes→prime h x y p = trans (sym (h two)) p
    where
    two : Bool → Carrier
    two true  = x
    two false = y

------------------------------------------------------------------------
-- The gates on the five tokens

codeT : Token → Nat
codeT open′      = 0
codeT argued     = 1
codeT tested     = 2
codeT postulated = 3
codeT proven     = 4

decodeT : Nat → Token
decodeT 0 = open′
decodeT 1 = argued
decodeT 2 = tested
decodeT 3 = postulated
decodeT _ = proven

decode-codeT : ∀ t → decodeT (codeT t) ≡ t
decode-codeT open′      = refl
decode-codeT argued     = refl
decode-codeT tested     = refl
decode-codeT postulated = refl
decode-codeT proven     = refl

eqT : Token → Token → Bool
eqT a b = eqNat (codeT a) (codeT b)

eqT-true : ∀ a b → eqT a b ≡ true → a ≡ b
eqT-true a b p = trans (sym (decode-codeT a))
  (trans (cong decodeT (DecEq.==-true natDecEq (codeT a) (codeT b) p))
         (decode-codeT b))

eqT-refl : ∀ {a b} → a ≡ b → eqT a b ≡ true
eqT-refl {a} refl = DecEq.==-refl natDecEq (codeT a)

tokenGate : Token → Gate tokenAlgebra
tokenGate t = record
  { threshold    = t
  ; passes       = λ x → eqT (t ⊓ x) t
  ; passes→above = λ x → eqT-true (t ⊓ x) t
  ; above→passes = λ x → eqT-refl
  }

allT : (Token → Bool) → Bool
allT p = p open′ and p argued and p tested and p postulated and p proven

allT-elim : ∀ p → allT p ≡ true → ∀ a → p a ≡ true
allT-elim p h open′  = and-left (p open′) h
allT-elim p h argued = and-left (p argued) (and-right (p open′) h)
allT-elim p h tested =
  and-left (p tested) (and-right (p argued) (and-right (p open′) h))
allT-elim p h postulated = and-left (p postulated)
  (and-right (p tested) (and-right (p argued) (and-right (p open′) h)))
allT-elim p h proven = and-right (p postulated)
  (and-right (p tested) (and-right (p argued) (and-right (p open′) h)))

private
  primeT : Token → Token → Token → Bool
  primeT t x y = implies (passes (x ⊔ y)) (passes x or passes y)
    where open Gate (tokenGate t)

token-gates-prime : ∀ t → Gate.JoinPrime (tokenGate t)
token-gates-prime t x y = implies-elim
  (allT-elim (primeT t x)
    (allT-elim (λ x → allT (primeT t x))
      (allT-elim (λ t → allT (λ x → allT (primeT t x))) refl t) x) y)

token-gates-commute : ∀ t {V : Set} (e : Expr V) →
                      Gate.CommutesWith (tokenGate t) e
token-gates-commute t = Gates.prime→commutes tokenAlgebra tokenPreorder
  (DistributiveLattice.isLattice tokenLattice) (tokenGate t)
  (token-gates-prime t)

------------------------------------------------------------------------
-- The gates on the seven values

codeS : Seven → Nat
codeS open₇       = 0
codeS mixed       = 1
codeS argued₇     = 2
codeS tested₇     = 3
codeS both        = 4
codeS postulated₇ = 5
codeS proven₇     = 6

decodeS : Nat → Seven
decodeS 0 = open₇
decodeS 1 = mixed
decodeS 2 = argued₇
decodeS 3 = tested₇
decodeS 4 = both
decodeS 5 = postulated₇
decodeS _ = proven₇

decode-codeS : ∀ t → decodeS (codeS t) ≡ t
decode-codeS open₇       = refl
decode-codeS mixed       = refl
decode-codeS argued₇     = refl
decode-codeS tested₇     = refl
decode-codeS both        = refl
decode-codeS postulated₇ = refl
decode-codeS proven₇     = refl

eqS : Seven → Seven → Bool
eqS a b = eqNat (codeS a) (codeS b)

eqS-true : ∀ a b → eqS a b ≡ true → a ≡ b
eqS-true a b p = trans (sym (decode-codeS a))
  (trans (cong decodeS (DecEq.==-true natDecEq (codeS a) (codeS b) p))
         (decode-codeS b))

eqS-refl : ∀ {a b} → a ≡ b → eqS a b ≡ true
eqS-refl {a} refl = DecEq.==-refl natDecEq (codeS a)

sevenGate : Seven → Gate Sevens.algebra
sevenGate t = record
  { threshold    = t
  ; passes       = λ x → eqS (t ∧ x) t
  ; passes→above = λ x → eqS-true (t ∧ x) t
  ; above→passes = λ x → eqS-refl
  }

allS : (Seven → Bool) → Bool
allS p = p open₇ and p mixed and p argued₇ and p tested₇ and p both and
         p postulated₇ and p proven₇

allS-elim : ∀ p → allS p ≡ true → ∀ a → p a ≡ true
allS-elim p h = go
  where
  h₁ = and-right (p open₇) h
  h₂ = and-right (p mixed) h₁
  h₃ = and-right (p argued₇) h₂
  h₄ = and-right (p tested₇) h₃
  h₅ = and-right (p both) h₄
  go : ∀ a → p a ≡ true
  go open₇       = and-left (p open₇) h
  go mixed       = and-left (p mixed) h₁
  go argued₇     = and-left (p argued₇) h₂
  go tested₇     = and-left (p tested₇) h₃
  go both        = and-left (p both) h₄
  go postulated₇ = and-left (p postulated₇) h₅
  go proven₇     = and-right (p postulated₇) h₅

private
  primeS : Seven → Seven → Seven → Bool
  primeS t x y = eqS t both or
                 implies (passes (x ∨ y)) (passes x or passes y)
    where open Gate (sevenGate t)

seven-gates-prime : ∀ t → (t ≡ both → ⊥) → Gate.JoinPrime (sevenGate t)
seven-gates-prime t t≢both x y p = or-elim (eqS t both)
  (allS-elim (primeS t x)
    (allS-elim (λ x → allS (primeS t x))
      (allS-elim (λ t → allS (λ x → allS (primeS t x))) refl t) x) y)
  (λ q → absurd (t≢both (eqS-true t both q)))
  (λ q → implies-elim q p)
  where
  absurd : {X : Set} → ⊥ → X
  absurd ()

seven-gates-commute : ∀ t → (t ≡ both → ⊥) → {V : Set} (e : Expr V) →
                      Gate.CommutesWith (sevenGate t) e
seven-gates-commute t n = Gates.prime→commutes Sevens.algebra Sevens.preorder
  (DistributiveLattice.isLattice Sevens.lattice) (sevenGate t)
  (seven-gates-prime t n)

-- The exception.  One argued attempt and one tested attempt.
both-not-prime : Gate.JoinPrime (sevenGate both) → ⊥
both-not-prime J with J argued₇ tested₇ refl
... | ()

attempts : Expr Bool
attempts = alt (atom true) (atom false)

kinds : Bool → Seven
kinds true  = argued₇
kinds false = tested₇

both-counterexample :
  Gate.CommutesWith (sevenGate both) attempts → ⊥
both-counterexample h with h kinds
... | ()

-- The repair: `both` is the join of argued and tested, so the gate at `both`
-- is the conjunction of two gates that do commute.
private
  iff : Bool → Bool → Bool
  iff true  b = b
  iff false b = not b

  iff-elim : ∀ a b → iff a b ≡ true → a ≡ b
  iff-elim true  true  _ = refl
  iff-elim false false _ = refl

  splitS : Seven → Bool
  splitS x = iff (Gate.passes (sevenGate both) x)
                 (Gate.passes (sevenGate argued₇) x and
                  Gate.passes (sevenGate tested₇) x)

both-splits : ∀ x → Gate.passes (sevenGate both) x ≡
                    Gate.passes (sevenGate argued₇) x and
                    Gate.passes (sevenGate tested₇) x
both-splits x = iff-elim _ _ (allS-elim splitS refl x)

both-from-parts : ∀ {V : Set} (e : Expr V) (ρ : V → Seven) →
  Gate.passes (sevenGate both) (grade-of Sevens.algebra ρ e) ≡
  holds (λ v → Gate.passes (sevenGate argued₇) (ρ v)) e and
  holds (λ v → Gate.passes (sevenGate tested₇) (ρ v)) e
both-from-parts e ρ = trans (both-splits x)
  (trans (cong (_and Gate.passes (sevenGate tested₇) x)
               (seven-gates-commute argued₇ (λ ()) e ρ))
         (cong (holds (λ v → Gate.passes (sevenGate argued₇) (ρ v)) e and_)
               (seven-gates-commute tested₇ (λ ()) e ρ)))
  where
  x : Seven
  x = grade-of Sevens.algebra ρ e

------------------------------------------------------------------------
-- A gate on the tokens is a gate on the seven values

-- The least value that the chain sends to t or above.
floor : Token → Seven
floor open′      = open₇
floor argued     = mixed
floor tested     = tested₇
floor postulated = postulated₇
floor proven     = proven₇

floor≢both : ∀ t → floor t ≡ both → ⊥
floor≢both open′      ()
floor≢both argued     ()
floor≢both tested     ()
floor≢both postulated ()
floor≢both proven     ()

private
  agree : Token → Seven → Bool
  agree t x = iff (Gate.passes (tokenGate t) (chain x))
                  (Gate.passes (sevenGate (floor t)) x)

chain-gate : ∀ t x → Gate.passes (tokenGate t) (chain x) ≡
                     Gate.passes (sevenGate (floor t)) x
chain-gate t x = iff-elim _ _
  (allS-elim (agree t)
    (allT-elim (λ t → allS (agree t)) refl t) x)

chain-gate-commutes : ∀ t {V : Set} (e : Expr V) →
                      Gate.CommutesWith (sevenGate (floor t)) e
chain-gate-commutes t = seven-gates-commute (floor t) (floor≢both t)
