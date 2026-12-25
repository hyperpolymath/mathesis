{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- S-2 proved once, for every dioid, and what a morphism does to a status
-- expression (docs/proposals/mathesis-research-programme.adoc: S-2,
-- experiment E-1.2, and "Each result in the chain is the image of a
-- result in the larger algebra").
--
-- What is proved.
--   `Ordered`: in any resource algebra that is a dioid, the relation
--   a ≼ b := a ⊞ b ≡ b is reflexive, transitive and antisymmetric, both
--   operations are monotone for it, and so positive evaluation is
--   monotone (`eval-mono`).  Only the laws of the records are used.
--   `token-eval-mono-dioid`, `token-eval-mono-≤`: S-2 for the tokens by
--   instantiation.  These two have no case analysis of their own; the
--   case analyses they rest on are the token laws of S-1
--   (TokenLattice) and the agreement of the two forms of the order
--   (TokenAlgebra).  This is the pass condition of E-1.2, for the local
--   records.
--   `hom-eval`: a morphism commutes with the evaluation of a positive
--   expression.  `chain-eval` and `grade-eval` are its instances for the
--   map from the seven values to the tokens and for `grade`.
--   `low` and `high`: two maps from the tokens to the seven values that
--   preserve join and meet and are sections of `chain`.
--   `chain-image`: every value of a token expression is the image under
--   `chain` of the value of the same expression in the seven values.
--
-- What is NOT proved here.  The records are the local ones of
-- TokenAlgebra, not the kernel's.  The kernel has its own proof that a
-- dioid is ordered (atlas claim hyperpolymath/resource-algebra#C-3); the
-- proof below is a local derivation, because the kernel is not
-- importable here, and should give way to the kernel's lemma when it is.
--
-- The import cone is this file, TokenAlgebra, TokenMonotone, TokenSeven,
-- TokenLattice and Agda.Builtin.Nat.

module TokenDioid where

open import TokenLattice hiding (_⊕_; _⊗_)
open import TokenAlgebra
open import TokenMonotone using (Expr; atom; alt; seq; OrderedAlgebra)
open import TokenSeven

module Eval (S : Signature) {V : Set} where
  open Signature S

  eval : (V → Carrier) → Expr V → Carrier
  eval ρ (atom v)  = ρ v
  eval ρ (alt e f) = eval ρ e ⊞ eval ρ f
  eval ρ (seq e f) = eval ρ e ⊠ eval ρ f

  eval-cong : ∀ ρ σ → (∀ v → ρ v ≡ σ v) → ∀ e → eval ρ e ≡ eval σ e
  eval-cong ρ σ eq (atom v)  = eq v
  eval-cong ρ σ eq (alt e f) =
    cong₂ _⊞_ (eval-cong ρ σ eq e) (eval-cong ρ σ eq f)
  eval-cong ρ σ eq (seq e f) =
    cong₂ _⊠_ (eval-cong ρ σ eq e) (eval-cong ρ σ eq f)

------------------------------------------------------------------------
-- Every dioid is ordered, and positive evaluation is monotone

module Ordered (S : Signature) (R : ResourceAlgebra S) (D : Dioid S) where
  open Signature S
  open ResourceAlgebra R
  open Dioid D

  infix 4 _≼_
  _≼_ : Carrier → Carrier → Set
  a ≼ b = a ⊞ b ≡ b

  ≼-refl : ∀ a → a ≼ a
  ≼-refl = ⊞-idem

  ≼-trans : ∀ {x y z} → x ≼ y → y ≼ z → x ≼ z
  ≼-trans {x} {y} {z} p q =
    trans (cong (x ⊞_) (sym q))
      (trans (sym (⊞-assoc x y z)) (trans (cong (_⊞ z) p) q))

  ≼-antisym : ∀ {x y} → x ≼ y → y ≼ x → x ≡ y
  ≼-antisym {x} {y} p q = trans (sym q) (trans (⊞-comm y x) p)

  interchange : ∀ a c b d → (a ⊞ c) ⊞ (b ⊞ d) ≡ (a ⊞ b) ⊞ (c ⊞ d)
  interchange a c b d =
    trans (⊞-assoc a c (b ⊞ d))
      (trans (cong (a ⊞_)
               (trans (sym (⊞-assoc c b d))
                 (trans (cong (_⊞ d) (⊞-comm c b)) (⊞-assoc b c d))))
        (sym (⊞-assoc a b (c ⊞ d))))

  ⊞-mono : ∀ {a b c d} → a ≼ b → c ≼ d → (a ⊞ c) ≼ (b ⊞ d)
  ⊞-mono {a} {b} {c} {d} p q = trans (interchange a c b d) (cong₂ _⊞_ p q)

  ⊠-monoˡ : ∀ a {c d} → c ≼ d → (a ⊠ c) ≼ (a ⊠ d)
  ⊠-monoˡ a {c} {d} q = trans (sym (distribˡ a c d)) (cong (a ⊠_) q)

  ⊠-monoʳ : ∀ {a b} c → a ≼ b → (a ⊠ c) ≼ (b ⊠ c)
  ⊠-monoʳ {a} {b} c p = trans (sym (distribʳ c a b)) (cong (_⊠ c) p)

  ⊠-mono : ∀ {a b c d} → a ≼ b → c ≼ d → (a ⊠ c) ≼ (b ⊠ d)
  ⊠-mono {a} {b} {c} {d} p q = ≼-trans (⊠-monoˡ a q) (⊠-monoʳ d p)

  -- A dioid is an instance of the hypotheses of TokenMonotone.
  ordered : OrderedAlgebra
  ordered = record
    { Carrier = Carrier
    ; _≼_     = _≼_
    ; _⊕_     = _⊞_
    ; _⊗_     = _⊠_
    ; ⊕-mono  = ⊞-mono
    ; ⊗-mono  = ⊠-mono
    }

  module _ {V : Set} where
    open Eval S {V}

    eval-mono : ∀ (ρ σ : V → Carrier) → (∀ v → ρ v ≼ σ v) →
                ∀ e → eval ρ e ≼ eval σ e
    eval-mono ρ σ le (atom v)  = le v
    eval-mono ρ σ le (alt e f) =
      ⊞-mono (eval-mono ρ σ le e) (eval-mono ρ σ le f)
    eval-mono ρ σ le (seq e f) =
      ⊠-mono (eval-mono ρ σ le e) (eval-mono ρ σ le f)

------------------------------------------------------------------------
-- A morphism commutes with evaluation

module HomEval {S T : Signature} (h : Hom S T) {V : Set} where
  open Hom h using (map; map-⊞; map-⊠)
  private
    module ES = Eval S {V}
    module ET = Eval T {V}

  hom-eval : ∀ ρ e → map (ES.eval ρ e) ≡ ET.eval (λ v → map (ρ v)) e
  hom-eval ρ (atom v)  = refl
  hom-eval ρ (alt e f) =
    trans (map-⊞ (ES.eval ρ e) (ES.eval ρ f))
      (cong₂ (Signature._⊞_ T) (hom-eval ρ e) (hom-eval ρ f))
  hom-eval ρ (seq e f) =
    trans (map-⊠ (ES.eval ρ e) (ES.eval ρ f))
      (cong₂ (Signature._⊠_ T) (hom-eval ρ e) (hom-eval ρ f))

------------------------------------------------------------------------
-- The tokens: S-2 by instantiation

module TokenOrdered = Ordered tokenSig token-algebra token-dioid

token-eval-mono-dioid :
  ∀ {V : Set} (ρ σ : V → Token) → (∀ v → ρ v ⊔ σ v ≡ σ v) →
  ∀ e → Eval.eval tokenSig ρ e ⊔ Eval.eval tokenSig σ e
        ≡ Eval.eval tokenSig σ e
token-eval-mono-dioid = TokenOrdered.eval-mono

token-eval-mono-≤ :
  ∀ {V : Set} (ρ σ : V → Token) → (∀ v → ρ v ≤ σ v) →
  ∀ e → Eval.eval tokenSig ρ e ≤ Eval.eval tokenSig σ e
token-eval-mono-≤ ρ σ le e =
  ⊔→≤ _ _ (TokenOrdered.eval-mono ρ σ (λ v → ≤→⊔ (ρ v) (σ v) (le v)) e)

grade-eval :
  ∀ {V : Set} (ρ : V → Token) e →
  grade (Eval.eval tokenSig ρ e) ≡ Eval.eval minMaxSig (λ v → grade (ρ v)) e
grade-eval = HomEval.hom-eval grade-hom

------------------------------------------------------------------------
-- The seven values over the tokens

sevenSig : Signature
sevenSig = record
  { Carrier = Seven ; _⊞_ = _∨_ ; _⊠_ = _∧_ ; 𝟘 = open₇ ; 𝟙 = proven₇ }

chain-hom : Hom sevenSig tokenSig
chain-hom = record
  { map = chain ; map-⊞ = chain-∨ ; map-⊠ = chain-∧
  ; map-𝟘 = refl ; map-𝟙 = refl }

chain-eval :
  ∀ {V : Set} (ρ : V → Seven) e →
  chain (Eval.eval sevenSig ρ e) ≡ Eval.eval tokenSig (λ v → chain (ρ v)) e
chain-eval = HomEval.hom-eval chain-hom

-- Two sections of `chain`: the lower and the upper member of each fibre.
low : Token → Seven
low open′      = open₇
low argued     = mixed
low tested     = tested₇
low postulated = postulated₇
low proven     = proven₇

high : Token → Seven
high open′      = open₇
high argued     = argued₇
high tested     = both
high postulated = postulated₇
high proven     = proven₇

chain-low : ∀ t → chain (low t) ≡ t
chain-low open′ = refl
chain-low argued = refl
chain-low tested = refl
chain-low postulated = refl
chain-low proven = refl

low-∨ : ∀ a b → low (a ⊔ b) ≡ low a ∨ low b
low-∨ open′ open′ = refl
low-∨ open′ argued = refl
low-∨ open′ tested = refl
low-∨ open′ postulated = refl
low-∨ open′ proven = refl
low-∨ argued open′ = refl
low-∨ argued argued = refl
low-∨ argued tested = refl
low-∨ argued postulated = refl
low-∨ argued proven = refl
low-∨ tested open′ = refl
low-∨ tested argued = refl
low-∨ tested tested = refl
low-∨ tested postulated = refl
low-∨ tested proven = refl
low-∨ postulated open′ = refl
low-∨ postulated argued = refl
low-∨ postulated tested = refl
low-∨ postulated postulated = refl
low-∨ postulated proven = refl
low-∨ proven open′ = refl
low-∨ proven argued = refl
low-∨ proven tested = refl
low-∨ proven postulated = refl
low-∨ proven proven = refl

low-∧ : ∀ a b → low (a ⊓ b) ≡ low a ∧ low b
low-∧ open′ open′ = refl
low-∧ open′ argued = refl
low-∧ open′ tested = refl
low-∧ open′ postulated = refl
low-∧ open′ proven = refl
low-∧ argued open′ = refl
low-∧ argued argued = refl
low-∧ argued tested = refl
low-∧ argued postulated = refl
low-∧ argued proven = refl
low-∧ tested open′ = refl
low-∧ tested argued = refl
low-∧ tested tested = refl
low-∧ tested postulated = refl
low-∧ tested proven = refl
low-∧ postulated open′ = refl
low-∧ postulated argued = refl
low-∧ postulated tested = refl
low-∧ postulated postulated = refl
low-∧ postulated proven = refl
low-∧ proven open′ = refl
low-∧ proven argued = refl
low-∧ proven tested = refl
low-∧ proven postulated = refl
low-∧ proven proven = refl

chain-high : ∀ t → chain (high t) ≡ t
chain-high open′ = refl
chain-high argued = refl
chain-high tested = refl
chain-high postulated = refl
chain-high proven = refl

high-∨ : ∀ a b → high (a ⊔ b) ≡ high a ∨ high b
high-∨ open′ open′ = refl
high-∨ open′ argued = refl
high-∨ open′ tested = refl
high-∨ open′ postulated = refl
high-∨ open′ proven = refl
high-∨ argued open′ = refl
high-∨ argued argued = refl
high-∨ argued tested = refl
high-∨ argued postulated = refl
high-∨ argued proven = refl
high-∨ tested open′ = refl
high-∨ tested argued = refl
high-∨ tested tested = refl
high-∨ tested postulated = refl
high-∨ tested proven = refl
high-∨ postulated open′ = refl
high-∨ postulated argued = refl
high-∨ postulated tested = refl
high-∨ postulated postulated = refl
high-∨ postulated proven = refl
high-∨ proven open′ = refl
high-∨ proven argued = refl
high-∨ proven tested = refl
high-∨ proven postulated = refl
high-∨ proven proven = refl

high-∧ : ∀ a b → high (a ⊓ b) ≡ high a ∧ high b
high-∧ open′ open′ = refl
high-∧ open′ argued = refl
high-∧ open′ tested = refl
high-∧ open′ postulated = refl
high-∧ open′ proven = refl
high-∧ argued open′ = refl
high-∧ argued argued = refl
high-∧ argued tested = refl
high-∧ argued postulated = refl
high-∧ argued proven = refl
high-∧ tested open′ = refl
high-∧ tested argued = refl
high-∧ tested tested = refl
high-∧ tested postulated = refl
high-∧ tested proven = refl
high-∧ postulated open′ = refl
high-∧ postulated argued = refl
high-∧ postulated tested = refl
high-∧ postulated postulated = refl
high-∧ postulated proven = refl
high-∧ proven open′ = refl
high-∧ proven argued = refl
high-∧ proven tested = refl
high-∧ proven postulated = refl
high-∧ proven proven = refl

low-hom : Hom tokenSig sevenSig
low-hom = record
  { map = low ; map-⊞ = low-∨ ; map-⊠ = low-∧ ; map-𝟘 = refl ; map-𝟙 = refl }

high-hom : Hom tokenSig sevenSig
high-hom = record
  { map = high ; map-⊞ = high-∨ ; map-⊠ = high-∧ ; map-𝟘 = refl ; map-𝟙 = refl }

-- Each result in the chain is the image of a result in the seven values.
chain-image :
  ∀ {V : Set} (τ : V → Token) e →
  Eval.eval tokenSig τ e ≡ chain (Eval.eval sevenSig (λ v → low (τ v)) e)
chain-image τ e =
  sym (trans (chain-eval (λ v → low (τ v)) e)
        (Eval.eval-cong tokenSig (λ v → chain (low (τ v))) τ
          (λ v → chain-low (τ v)) e))
