{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- S-1 in packaged form: the five status tokens are a resource algebra
-- that is a dioid in which 𝟘 annihilates, and `grade` is a strict
-- morphism into the MinMax signature
-- (docs/proposals/mathesis-research-programme.adoc, S-1).
--
-- The shape of the records follows the wording of the atlas claims
-- hyperpolymath/resource-algebra#C-1 ("alternatives form an idempotent
-- commutative monoid and sequencing a monoid") and #C-3 (dioid), as the
-- atlas of this repository quotes them.
--
-- What is proved.
--   `token-algebra`, `token-dioid`, `token-annihilating`: the laws, for
--   the join as alternatives and the weakest-step meet as sequence, with
--   `open′` as 𝟘 and `proven` as 𝟙.
--   `grade-hom`: `grade` preserves both operations and both units.
--   `≤→⊔` and `⊔→≤`: the order induced by the alternatives (a ⊔ b ≡ b)
--   is the token order of TokenLattice (a ⊓ b ≡ a).
--
-- What is NOT proved here, and what blocks it.  The records below are
-- LOCAL.  The kernel (hyperpolymath/resource-algebra) is not vendored in
-- this repository and is not imported, so that these records match the
-- kernel's `ResourceAlgebra`, dioid, annihilation and `Hom` field for
-- field is not checked, and neither is the direction in which the kernel
-- orients its induced order.  That MinMax itself satisfies the laws is
-- the kernel's own theorem and is not re-proved here: `minMaxSig` is a
-- signature only.  Closing the gap needs the kernel importable at a pin.
--
-- The import cone is this file, TokenLattice and Agda.Builtin.Nat.

module TokenAlgebra where

open import TokenLattice

cong₂ : {A B C : Set} (f : A → B → C) {a a′ : A} {b b′ : B} →
        a ≡ a′ → b ≡ b′ → f a b ≡ f a′ b′
cong₂ f refl refl = refl

record Signature : Set₁ where
  infixl 6 _⊞_
  infixl 7 _⊠_
  field
    Carrier : Set
    _⊞_     : Carrier → Carrier → Carrier   -- alternatives
    _⊠_     : Carrier → Carrier → Carrier   -- sequence
    𝟘       : Carrier
    𝟙       : Carrier

record ResourceAlgebra (S : Signature) : Set where
  open Signature S
  field
    ⊞-assoc : ∀ a b c → (a ⊞ b) ⊞ c ≡ a ⊞ (b ⊞ c)
    ⊞-comm  : ∀ a b → a ⊞ b ≡ b ⊞ a
    ⊞-idem  : ∀ a → a ⊞ a ≡ a
    ⊞-unitˡ : ∀ a → 𝟘 ⊞ a ≡ a
    ⊠-assoc : ∀ a b c → (a ⊠ b) ⊠ c ≡ a ⊠ (b ⊠ c)
    ⊠-unitˡ : ∀ a → 𝟙 ⊠ a ≡ a
    ⊠-unitʳ : ∀ a → a ⊠ 𝟙 ≡ a

record Dioid (S : Signature) : Set where
  open Signature S
  field
    distribˡ : ∀ a b c → a ⊠ (b ⊞ c) ≡ (a ⊠ b) ⊞ (a ⊠ c)
    distribʳ : ∀ a b c → (b ⊞ c) ⊠ a ≡ (b ⊠ a) ⊞ (c ⊠ a)

record Annihilating (S : Signature) : Set where
  open Signature S
  field
    zeroˡ : ∀ a → 𝟘 ⊠ a ≡ 𝟘
    zeroʳ : ∀ a → a ⊠ 𝟘 ≡ 𝟘

record Hom (S T : Signature) : Set where
  module A = Signature S
  module B = Signature T
  field
    map   : A.Carrier → B.Carrier
    map-⊞ : ∀ a b → map (a A.⊞ b) ≡ map a B.⊞ map b
    map-⊠ : ∀ a b → map (a A.⊠ b) ≡ map a B.⊠ map b
    map-𝟘 : map A.𝟘 ≡ B.𝟘
    map-𝟙 : map A.𝟙 ≡ B.𝟙

------------------------------------------------------------------------
-- The tokens

tokenSig : Signature
tokenSig = record
  { Carrier = Token ; _⊞_ = _⊔_ ; _⊠_ = _⊓_ ; 𝟘 = open′ ; 𝟙 = proven }

minMaxSig : Signature
minMaxSig = record
  { Carrier = Grade ; _⊞_ = _⊕_ ; _⊠_ = _⊗_ ; 𝟘 = inf ; 𝟙 = fin 0 }

token-algebra : ResourceAlgebra tokenSig
token-algebra = record
  { ⊞-assoc = ⊔-assoc
  ; ⊞-comm  = ⊔-comm
  ; ⊞-idem  = ⊔-idem
  ; ⊞-unitˡ = ⊔-unit
  ; ⊠-assoc = ⊓-assoc
  ; ⊠-unitˡ = ⊓-unit
  ; ⊠-unitʳ = λ a → trans (⊓-comm a proven) (⊓-unit a)
  }

token-dioid : Dioid tokenSig
token-dioid = record
  { distribˡ = ⊓-distrib-⊔
  ; distribʳ = λ a b c →
      trans (⊓-comm (b ⊔ c) a)
        (trans (⊓-distrib-⊔ a b c) (cong₂ _⊔_ (⊓-comm a b) (⊓-comm a c)))
  }

token-annihilating : Annihilating tokenSig
token-annihilating = record
  { zeroˡ = ⊓-zero
  ; zeroʳ = λ a → trans (⊓-comm a open′) (⊓-zero a)
  }

grade-hom : Hom tokenSig minMaxSig
grade-hom = record
  { map   = grade
  ; map-⊞ = grade-⊔
  ; map-⊠ = grade-⊓
  ; map-𝟘 = refl
  ; map-𝟙 = refl
  }

------------------------------------------------------------------------
-- The order induced by the alternatives is the token order

≤→⊔ : ∀ a b → a ≤ b → a ⊔ b ≡ b
≤→⊔ open′ open′ _ = refl
≤→⊔ open′ argued _ = refl
≤→⊔ open′ tested _ = refl
≤→⊔ open′ postulated _ = refl
≤→⊔ open′ proven _ = refl
≤→⊔ argued open′ ()
≤→⊔ argued argued _ = refl
≤→⊔ argued tested _ = refl
≤→⊔ argued postulated _ = refl
≤→⊔ argued proven _ = refl
≤→⊔ tested open′ ()
≤→⊔ tested argued ()
≤→⊔ tested tested _ = refl
≤→⊔ tested postulated _ = refl
≤→⊔ tested proven _ = refl
≤→⊔ postulated open′ ()
≤→⊔ postulated argued ()
≤→⊔ postulated tested ()
≤→⊔ postulated postulated _ = refl
≤→⊔ postulated proven _ = refl
≤→⊔ proven open′ ()
≤→⊔ proven argued ()
≤→⊔ proven tested ()
≤→⊔ proven postulated ()
≤→⊔ proven proven _ = refl

⊔→≤ : ∀ a b → a ⊔ b ≡ b → a ≤ b
⊔→≤ open′ open′ _ = refl
⊔→≤ open′ argued _ = refl
⊔→≤ open′ tested _ = refl
⊔→≤ open′ postulated _ = refl
⊔→≤ open′ proven _ = refl
⊔→≤ argued open′ ()
⊔→≤ argued argued _ = refl
⊔→≤ argued tested _ = refl
⊔→≤ argued postulated _ = refl
⊔→≤ argued proven _ = refl
⊔→≤ tested open′ ()
⊔→≤ tested argued ()
⊔→≤ tested tested _ = refl
⊔→≤ tested postulated _ = refl
⊔→≤ tested proven _ = refl
⊔→≤ postulated open′ ()
⊔→≤ postulated argued ()
⊔→≤ postulated tested ()
⊔→≤ postulated postulated _ = refl
⊔→≤ postulated proven _ = refl
⊔→≤ proven open′ ()
⊔→≤ proven argued ()
⊔→≤ proven tested ()
⊔→≤ proven postulated ()
⊔→≤ proven proven _ = refl
