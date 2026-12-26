{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- In what sense the seven values of experiment X-PF1 are free
-- (docs/proposals/mathesis-research-programme.adoc: "the free
-- distributive lattice on the two kinds of weak evidence, with `open`
-- below and the two proof tokens above").
--
-- What is proved.
--   `Four` (mixed, argued, tested, both) is a distributive lattice.
--   Universal property (`lift`, `lift-∧`, `lift-∨`, `lift-a`, `lift-t`,
--   `unique`): for ANY lattice L and any x, y in L there is exactly one
--   map Four → L that preserves meet and join and sends argued to x and
--   tested to y.  The target need not be distributive, so Four is the
--   free lattice on two generators, and so also the free distributive
--   lattice on them.
--   `ι` embeds Four in Seven, injectively, preserving meet and join, and
--   every one of the seven values is `open₇`, a value of Four,
--   `postulated₇` or `proven₇` (`shape`), in that order from below.
--
-- What is refuted.
--   The seven values are NOT the free BOUNDED distributive lattice on
--   argued and tested: `not-unique` gives two different maps Seven → Seven
--   that preserve meet, join, bottom and top and fix both generators.
--   (The free bounded distributive lattice on two generators has six
--   members; that count is not proved here.)  The true statement is the
--   one above: the middle four are free, and a bottom and a two-member
--   chain on top are adjoined.
--
-- What is NOT proved here.  `Lattice` is stated in this file
-- (commutativity, associativity and absorption; idempotence is derived).
-- It is not imported from a library or from the kernel.
--
-- The import cone is this file, TokenSeven, TokenLattice and
-- Agda.Builtin.Nat.

module TokenFree where

open import TokenLattice hiding (_⊕_; _⊗_)
open import TokenSeven

cong₂ : {A B C : Set} (f : A → B → C) {a a′ : A} {b b′ : B} →
        a ≡ a′ → b ≡ b′ → f a b ≡ f a′ b′
cong₂ f refl refl = refl

record Lattice : Set₁ where
  infixl 7 _∙_
  infixl 6 _+_
  field
    Carrier   : Set
    _∙_       : Carrier → Carrier → Carrier   -- meet
    _+_       : Carrier → Carrier → Carrier   -- join
    ∙-comm    : ∀ a b → a ∙ b ≡ b ∙ a
    ∙-assoc   : ∀ a b c → (a ∙ b) ∙ c ≡ a ∙ (b ∙ c)
    +-comm    : ∀ a b → a + b ≡ b + a
    +-assoc   : ∀ a b c → (a + b) + c ≡ a + (b + c)
    absorb-∙+ : ∀ a b → a ∙ (a + b) ≡ a
    absorb-+∙ : ∀ a b → a + (a ∙ b) ≡ a

  ∙-idem : ∀ a → a ∙ a ≡ a
  ∙-idem a = trans (cong (a ∙_) (sym (absorb-+∙ a a))) (absorb-∙+ a (a ∙ a))

  +-idem : ∀ a → a + a ≡ a
  +-idem a = trans (cong (a +_) (sym (absorb-∙+ a a))) (absorb-+∙ a (a + a))

------------------------------------------------------------------------
-- The middle four values

data Four : Set where
  m₄ a₄ t₄ b₄ : Four   -- mixed, argued, tested, both

infixl 7 _∧₄_
infixl 6 _∨₄_

_∧₄_ : Four → Four → Four
m₄ ∧₄ m₄ = m₄
m₄ ∧₄ a₄ = m₄
m₄ ∧₄ t₄ = m₄
m₄ ∧₄ b₄ = m₄
a₄ ∧₄ m₄ = m₄
a₄ ∧₄ a₄ = a₄
a₄ ∧₄ t₄ = m₄
a₄ ∧₄ b₄ = a₄
t₄ ∧₄ m₄ = m₄
t₄ ∧₄ a₄ = m₄
t₄ ∧₄ t₄ = t₄
t₄ ∧₄ b₄ = t₄
b₄ ∧₄ m₄ = m₄
b₄ ∧₄ a₄ = a₄
b₄ ∧₄ t₄ = t₄
b₄ ∧₄ b₄ = b₄

_∨₄_ : Four → Four → Four
m₄ ∨₄ m₄ = m₄
m₄ ∨₄ a₄ = a₄
m₄ ∨₄ t₄ = t₄
m₄ ∨₄ b₄ = b₄
a₄ ∨₄ m₄ = a₄
a₄ ∨₄ a₄ = a₄
a₄ ∨₄ t₄ = b₄
a₄ ∨₄ b₄ = b₄
t₄ ∨₄ m₄ = t₄
t₄ ∨₄ a₄ = b₄
t₄ ∨₄ t₄ = t₄
t₄ ∨₄ b₄ = b₄
b₄ ∨₄ m₄ = b₄
b₄ ∨₄ a₄ = b₄
b₄ ∨₄ t₄ = b₄
b₄ ∨₄ b₄ = b₄

∧₄-comm : ∀ a b → a ∧₄ b ≡ b ∧₄ a
∧₄-comm m₄ m₄ = refl
∧₄-comm m₄ a₄ = refl
∧₄-comm m₄ t₄ = refl
∧₄-comm m₄ b₄ = refl
∧₄-comm a₄ m₄ = refl
∧₄-comm a₄ a₄ = refl
∧₄-comm a₄ t₄ = refl
∧₄-comm a₄ b₄ = refl
∧₄-comm t₄ m₄ = refl
∧₄-comm t₄ a₄ = refl
∧₄-comm t₄ t₄ = refl
∧₄-comm t₄ b₄ = refl
∧₄-comm b₄ m₄ = refl
∧₄-comm b₄ a₄ = refl
∧₄-comm b₄ t₄ = refl
∧₄-comm b₄ b₄ = refl

∧₄-assoc : ∀ a b c → (a ∧₄ b) ∧₄ c ≡ a ∧₄ (b ∧₄ c)
∧₄-assoc m₄ m₄ m₄ = refl
∧₄-assoc m₄ m₄ a₄ = refl
∧₄-assoc m₄ m₄ t₄ = refl
∧₄-assoc m₄ m₄ b₄ = refl
∧₄-assoc m₄ a₄ m₄ = refl
∧₄-assoc m₄ a₄ a₄ = refl
∧₄-assoc m₄ a₄ t₄ = refl
∧₄-assoc m₄ a₄ b₄ = refl
∧₄-assoc m₄ t₄ m₄ = refl
∧₄-assoc m₄ t₄ a₄ = refl
∧₄-assoc m₄ t₄ t₄ = refl
∧₄-assoc m₄ t₄ b₄ = refl
∧₄-assoc m₄ b₄ m₄ = refl
∧₄-assoc m₄ b₄ a₄ = refl
∧₄-assoc m₄ b₄ t₄ = refl
∧₄-assoc m₄ b₄ b₄ = refl
∧₄-assoc a₄ m₄ m₄ = refl
∧₄-assoc a₄ m₄ a₄ = refl
∧₄-assoc a₄ m₄ t₄ = refl
∧₄-assoc a₄ m₄ b₄ = refl
∧₄-assoc a₄ a₄ m₄ = refl
∧₄-assoc a₄ a₄ a₄ = refl
∧₄-assoc a₄ a₄ t₄ = refl
∧₄-assoc a₄ a₄ b₄ = refl
∧₄-assoc a₄ t₄ m₄ = refl
∧₄-assoc a₄ t₄ a₄ = refl
∧₄-assoc a₄ t₄ t₄ = refl
∧₄-assoc a₄ t₄ b₄ = refl
∧₄-assoc a₄ b₄ m₄ = refl
∧₄-assoc a₄ b₄ a₄ = refl
∧₄-assoc a₄ b₄ t₄ = refl
∧₄-assoc a₄ b₄ b₄ = refl
∧₄-assoc t₄ m₄ m₄ = refl
∧₄-assoc t₄ m₄ a₄ = refl
∧₄-assoc t₄ m₄ t₄ = refl
∧₄-assoc t₄ m₄ b₄ = refl
∧₄-assoc t₄ a₄ m₄ = refl
∧₄-assoc t₄ a₄ a₄ = refl
∧₄-assoc t₄ a₄ t₄ = refl
∧₄-assoc t₄ a₄ b₄ = refl
∧₄-assoc t₄ t₄ m₄ = refl
∧₄-assoc t₄ t₄ a₄ = refl
∧₄-assoc t₄ t₄ t₄ = refl
∧₄-assoc t₄ t₄ b₄ = refl
∧₄-assoc t₄ b₄ m₄ = refl
∧₄-assoc t₄ b₄ a₄ = refl
∧₄-assoc t₄ b₄ t₄ = refl
∧₄-assoc t₄ b₄ b₄ = refl
∧₄-assoc b₄ m₄ m₄ = refl
∧₄-assoc b₄ m₄ a₄ = refl
∧₄-assoc b₄ m₄ t₄ = refl
∧₄-assoc b₄ m₄ b₄ = refl
∧₄-assoc b₄ a₄ m₄ = refl
∧₄-assoc b₄ a₄ a₄ = refl
∧₄-assoc b₄ a₄ t₄ = refl
∧₄-assoc b₄ a₄ b₄ = refl
∧₄-assoc b₄ t₄ m₄ = refl
∧₄-assoc b₄ t₄ a₄ = refl
∧₄-assoc b₄ t₄ t₄ = refl
∧₄-assoc b₄ t₄ b₄ = refl
∧₄-assoc b₄ b₄ m₄ = refl
∧₄-assoc b₄ b₄ a₄ = refl
∧₄-assoc b₄ b₄ t₄ = refl
∧₄-assoc b₄ b₄ b₄ = refl

∨₄-comm : ∀ a b → a ∨₄ b ≡ b ∨₄ a
∨₄-comm m₄ m₄ = refl
∨₄-comm m₄ a₄ = refl
∨₄-comm m₄ t₄ = refl
∨₄-comm m₄ b₄ = refl
∨₄-comm a₄ m₄ = refl
∨₄-comm a₄ a₄ = refl
∨₄-comm a₄ t₄ = refl
∨₄-comm a₄ b₄ = refl
∨₄-comm t₄ m₄ = refl
∨₄-comm t₄ a₄ = refl
∨₄-comm t₄ t₄ = refl
∨₄-comm t₄ b₄ = refl
∨₄-comm b₄ m₄ = refl
∨₄-comm b₄ a₄ = refl
∨₄-comm b₄ t₄ = refl
∨₄-comm b₄ b₄ = refl

∨₄-assoc : ∀ a b c → (a ∨₄ b) ∨₄ c ≡ a ∨₄ (b ∨₄ c)
∨₄-assoc m₄ m₄ m₄ = refl
∨₄-assoc m₄ m₄ a₄ = refl
∨₄-assoc m₄ m₄ t₄ = refl
∨₄-assoc m₄ m₄ b₄ = refl
∨₄-assoc m₄ a₄ m₄ = refl
∨₄-assoc m₄ a₄ a₄ = refl
∨₄-assoc m₄ a₄ t₄ = refl
∨₄-assoc m₄ a₄ b₄ = refl
∨₄-assoc m₄ t₄ m₄ = refl
∨₄-assoc m₄ t₄ a₄ = refl
∨₄-assoc m₄ t₄ t₄ = refl
∨₄-assoc m₄ t₄ b₄ = refl
∨₄-assoc m₄ b₄ m₄ = refl
∨₄-assoc m₄ b₄ a₄ = refl
∨₄-assoc m₄ b₄ t₄ = refl
∨₄-assoc m₄ b₄ b₄ = refl
∨₄-assoc a₄ m₄ m₄ = refl
∨₄-assoc a₄ m₄ a₄ = refl
∨₄-assoc a₄ m₄ t₄ = refl
∨₄-assoc a₄ m₄ b₄ = refl
∨₄-assoc a₄ a₄ m₄ = refl
∨₄-assoc a₄ a₄ a₄ = refl
∨₄-assoc a₄ a₄ t₄ = refl
∨₄-assoc a₄ a₄ b₄ = refl
∨₄-assoc a₄ t₄ m₄ = refl
∨₄-assoc a₄ t₄ a₄ = refl
∨₄-assoc a₄ t₄ t₄ = refl
∨₄-assoc a₄ t₄ b₄ = refl
∨₄-assoc a₄ b₄ m₄ = refl
∨₄-assoc a₄ b₄ a₄ = refl
∨₄-assoc a₄ b₄ t₄ = refl
∨₄-assoc a₄ b₄ b₄ = refl
∨₄-assoc t₄ m₄ m₄ = refl
∨₄-assoc t₄ m₄ a₄ = refl
∨₄-assoc t₄ m₄ t₄ = refl
∨₄-assoc t₄ m₄ b₄ = refl
∨₄-assoc t₄ a₄ m₄ = refl
∨₄-assoc t₄ a₄ a₄ = refl
∨₄-assoc t₄ a₄ t₄ = refl
∨₄-assoc t₄ a₄ b₄ = refl
∨₄-assoc t₄ t₄ m₄ = refl
∨₄-assoc t₄ t₄ a₄ = refl
∨₄-assoc t₄ t₄ t₄ = refl
∨₄-assoc t₄ t₄ b₄ = refl
∨₄-assoc t₄ b₄ m₄ = refl
∨₄-assoc t₄ b₄ a₄ = refl
∨₄-assoc t₄ b₄ t₄ = refl
∨₄-assoc t₄ b₄ b₄ = refl
∨₄-assoc b₄ m₄ m₄ = refl
∨₄-assoc b₄ m₄ a₄ = refl
∨₄-assoc b₄ m₄ t₄ = refl
∨₄-assoc b₄ m₄ b₄ = refl
∨₄-assoc b₄ a₄ m₄ = refl
∨₄-assoc b₄ a₄ a₄ = refl
∨₄-assoc b₄ a₄ t₄ = refl
∨₄-assoc b₄ a₄ b₄ = refl
∨₄-assoc b₄ t₄ m₄ = refl
∨₄-assoc b₄ t₄ a₄ = refl
∨₄-assoc b₄ t₄ t₄ = refl
∨₄-assoc b₄ t₄ b₄ = refl
∨₄-assoc b₄ b₄ m₄ = refl
∨₄-assoc b₄ b₄ a₄ = refl
∨₄-assoc b₄ b₄ t₄ = refl
∨₄-assoc b₄ b₄ b₄ = refl

absorb₄-∧∨ : ∀ a b → a ∧₄ (a ∨₄ b) ≡ a
absorb₄-∧∨ m₄ m₄ = refl
absorb₄-∧∨ m₄ a₄ = refl
absorb₄-∧∨ m₄ t₄ = refl
absorb₄-∧∨ m₄ b₄ = refl
absorb₄-∧∨ a₄ m₄ = refl
absorb₄-∧∨ a₄ a₄ = refl
absorb₄-∧∨ a₄ t₄ = refl
absorb₄-∧∨ a₄ b₄ = refl
absorb₄-∧∨ t₄ m₄ = refl
absorb₄-∧∨ t₄ a₄ = refl
absorb₄-∧∨ t₄ t₄ = refl
absorb₄-∧∨ t₄ b₄ = refl
absorb₄-∧∨ b₄ m₄ = refl
absorb₄-∧∨ b₄ a₄ = refl
absorb₄-∧∨ b₄ t₄ = refl
absorb₄-∧∨ b₄ b₄ = refl

absorb₄-∨∧ : ∀ a b → a ∨₄ (a ∧₄ b) ≡ a
absorb₄-∨∧ m₄ m₄ = refl
absorb₄-∨∧ m₄ a₄ = refl
absorb₄-∨∧ m₄ t₄ = refl
absorb₄-∨∧ m₄ b₄ = refl
absorb₄-∨∧ a₄ m₄ = refl
absorb₄-∨∧ a₄ a₄ = refl
absorb₄-∨∧ a₄ t₄ = refl
absorb₄-∨∧ a₄ b₄ = refl
absorb₄-∨∧ t₄ m₄ = refl
absorb₄-∨∧ t₄ a₄ = refl
absorb₄-∨∧ t₄ t₄ = refl
absorb₄-∨∧ t₄ b₄ = refl
absorb₄-∨∧ b₄ m₄ = refl
absorb₄-∨∧ b₄ a₄ = refl
absorb₄-∨∧ b₄ t₄ = refl
absorb₄-∨∧ b₄ b₄ = refl

∧₄-distrib-∨₄ : ∀ a b c → a ∧₄ (b ∨₄ c) ≡ (a ∧₄ b) ∨₄ (a ∧₄ c)
∧₄-distrib-∨₄ m₄ m₄ m₄ = refl
∧₄-distrib-∨₄ m₄ m₄ a₄ = refl
∧₄-distrib-∨₄ m₄ m₄ t₄ = refl
∧₄-distrib-∨₄ m₄ m₄ b₄ = refl
∧₄-distrib-∨₄ m₄ a₄ m₄ = refl
∧₄-distrib-∨₄ m₄ a₄ a₄ = refl
∧₄-distrib-∨₄ m₄ a₄ t₄ = refl
∧₄-distrib-∨₄ m₄ a₄ b₄ = refl
∧₄-distrib-∨₄ m₄ t₄ m₄ = refl
∧₄-distrib-∨₄ m₄ t₄ a₄ = refl
∧₄-distrib-∨₄ m₄ t₄ t₄ = refl
∧₄-distrib-∨₄ m₄ t₄ b₄ = refl
∧₄-distrib-∨₄ m₄ b₄ m₄ = refl
∧₄-distrib-∨₄ m₄ b₄ a₄ = refl
∧₄-distrib-∨₄ m₄ b₄ t₄ = refl
∧₄-distrib-∨₄ m₄ b₄ b₄ = refl
∧₄-distrib-∨₄ a₄ m₄ m₄ = refl
∧₄-distrib-∨₄ a₄ m₄ a₄ = refl
∧₄-distrib-∨₄ a₄ m₄ t₄ = refl
∧₄-distrib-∨₄ a₄ m₄ b₄ = refl
∧₄-distrib-∨₄ a₄ a₄ m₄ = refl
∧₄-distrib-∨₄ a₄ a₄ a₄ = refl
∧₄-distrib-∨₄ a₄ a₄ t₄ = refl
∧₄-distrib-∨₄ a₄ a₄ b₄ = refl
∧₄-distrib-∨₄ a₄ t₄ m₄ = refl
∧₄-distrib-∨₄ a₄ t₄ a₄ = refl
∧₄-distrib-∨₄ a₄ t₄ t₄ = refl
∧₄-distrib-∨₄ a₄ t₄ b₄ = refl
∧₄-distrib-∨₄ a₄ b₄ m₄ = refl
∧₄-distrib-∨₄ a₄ b₄ a₄ = refl
∧₄-distrib-∨₄ a₄ b₄ t₄ = refl
∧₄-distrib-∨₄ a₄ b₄ b₄ = refl
∧₄-distrib-∨₄ t₄ m₄ m₄ = refl
∧₄-distrib-∨₄ t₄ m₄ a₄ = refl
∧₄-distrib-∨₄ t₄ m₄ t₄ = refl
∧₄-distrib-∨₄ t₄ m₄ b₄ = refl
∧₄-distrib-∨₄ t₄ a₄ m₄ = refl
∧₄-distrib-∨₄ t₄ a₄ a₄ = refl
∧₄-distrib-∨₄ t₄ a₄ t₄ = refl
∧₄-distrib-∨₄ t₄ a₄ b₄ = refl
∧₄-distrib-∨₄ t₄ t₄ m₄ = refl
∧₄-distrib-∨₄ t₄ t₄ a₄ = refl
∧₄-distrib-∨₄ t₄ t₄ t₄ = refl
∧₄-distrib-∨₄ t₄ t₄ b₄ = refl
∧₄-distrib-∨₄ t₄ b₄ m₄ = refl
∧₄-distrib-∨₄ t₄ b₄ a₄ = refl
∧₄-distrib-∨₄ t₄ b₄ t₄ = refl
∧₄-distrib-∨₄ t₄ b₄ b₄ = refl
∧₄-distrib-∨₄ b₄ m₄ m₄ = refl
∧₄-distrib-∨₄ b₄ m₄ a₄ = refl
∧₄-distrib-∨₄ b₄ m₄ t₄ = refl
∧₄-distrib-∨₄ b₄ m₄ b₄ = refl
∧₄-distrib-∨₄ b₄ a₄ m₄ = refl
∧₄-distrib-∨₄ b₄ a₄ a₄ = refl
∧₄-distrib-∨₄ b₄ a₄ t₄ = refl
∧₄-distrib-∨₄ b₄ a₄ b₄ = refl
∧₄-distrib-∨₄ b₄ t₄ m₄ = refl
∧₄-distrib-∨₄ b₄ t₄ a₄ = refl
∧₄-distrib-∨₄ b₄ t₄ t₄ = refl
∧₄-distrib-∨₄ b₄ t₄ b₄ = refl
∧₄-distrib-∨₄ b₄ b₄ m₄ = refl
∧₄-distrib-∨₄ b₄ b₄ a₄ = refl
∧₄-distrib-∨₄ b₄ b₄ t₄ = refl
∧₄-distrib-∨₄ b₄ b₄ b₄ = refl

fourLattice : Lattice
fourLattice = record
  { Carrier   = Four
  ; _∙_       = _∧₄_
  ; _+_       = _∨₄_
  ; ∙-comm    = ∧₄-comm
  ; ∙-assoc   = ∧₄-assoc
  ; +-comm    = ∨₄-comm
  ; +-assoc   = ∨₄-assoc
  ; absorb-∙+ = absorb₄-∧∨
  ; absorb-+∙ = absorb₄-∨∧
  }

------------------------------------------------------------------------
-- The universal property of Four

module Free (L : Lattice) (x y : Lattice.Carrier L) where
  open Lattice L

  l1 : (x ∙ y) ∙ x ≡ x ∙ y
  l1 = trans (∙-comm (x ∙ y) x)
         (trans (sym (∙-assoc x x y)) (cong (_∙ y) (∙-idem x)))

  l2 : (x ∙ y) ∙ y ≡ x ∙ y
  l2 = trans (∙-assoc x y y) (cong (x ∙_) (∙-idem y))

  l3 : (x ∙ y) ∙ (x + y) ≡ x ∙ y
  l3 = trans (cong (_∙ (x + y)) (∙-comm x y))
         (trans (∙-assoc y x (x + y))
           (trans (cong (y ∙_) (absorb-∙+ x y)) (∙-comm y x)))

  l4 : x ∙ (x + y) ≡ x
  l4 = absorb-∙+ x y

  l5 : y ∙ (x + y) ≡ y
  l5 = trans (cong (y ∙_) (+-comm x y)) (absorb-∙+ y x)

  j1 : (x + y) + x ≡ x + y
  j1 = trans (+-comm (x + y) x)
         (trans (sym (+-assoc x x y)) (cong (_+ y) (+-idem x)))

  j2 : (x + y) + y ≡ x + y
  j2 = trans (+-assoc x y y) (cong (x +_) (+-idem y))

  j3 : (x + y) + (x ∙ y) ≡ x + y
  j3 = trans (cong (_+ (x ∙ y)) (+-comm x y))
         (trans (+-assoc y x (x ∙ y))
           (trans (cong (y +_) (absorb-+∙ x y)) (+-comm y x)))

  j4 : x + (x ∙ y) ≡ x
  j4 = absorb-+∙ x y

  j5 : y + (x ∙ y) ≡ y
  j5 = trans (cong (y +_) (∙-comm x y)) (absorb-+∙ y x)

  lift : Four → Carrier
  lift m₄ = x ∙ y
  lift a₄ = x
  lift t₄ = y
  lift b₄ = x + y

  lift-a : lift a₄ ≡ x
  lift-a = refl

  lift-t : lift t₄ ≡ y
  lift-t = refl

  lift-∧ : ∀ f g → lift (f ∧₄ g) ≡ lift f ∙ lift g
  lift-∧ m₄ m₄ = sym (∙-idem (x ∙ y))
  lift-∧ m₄ a₄ = sym l1
  lift-∧ m₄ t₄ = sym l2
  lift-∧ m₄ b₄ = sym l3
  lift-∧ a₄ m₄ = trans (sym l1) (∙-comm (x ∙ y) x)
  lift-∧ a₄ a₄ = sym (∙-idem x)
  lift-∧ a₄ t₄ = refl
  lift-∧ a₄ b₄ = sym l4
  lift-∧ t₄ m₄ = trans (sym l2) (∙-comm (x ∙ y) y)
  lift-∧ t₄ a₄ = ∙-comm x y
  lift-∧ t₄ t₄ = sym (∙-idem y)
  lift-∧ t₄ b₄ = sym l5
  lift-∧ b₄ m₄ = trans (sym l3) (∙-comm (x ∙ y) (x + y))
  lift-∧ b₄ a₄ = trans (sym l4) (∙-comm x (x + y))
  lift-∧ b₄ t₄ = trans (sym l5) (∙-comm y (x + y))
  lift-∧ b₄ b₄ = sym (∙-idem (x + y))

  lift-∨ : ∀ f g → lift (f ∨₄ g) ≡ lift f + lift g
  lift-∨ m₄ m₄ = sym (+-idem (x ∙ y))
  lift-∨ m₄ a₄ = trans (sym j4) (+-comm x (x ∙ y))
  lift-∨ m₄ t₄ = trans (sym j5) (+-comm y (x ∙ y))
  lift-∨ m₄ b₄ = trans (sym j3) (+-comm (x + y) (x ∙ y))
  lift-∨ a₄ m₄ = sym j4
  lift-∨ a₄ a₄ = sym (+-idem x)
  lift-∨ a₄ t₄ = refl
  lift-∨ a₄ b₄ = trans (sym j1) (+-comm (x + y) x)
  lift-∨ t₄ m₄ = sym j5
  lift-∨ t₄ a₄ = +-comm x y
  lift-∨ t₄ t₄ = sym (+-idem y)
  lift-∨ t₄ b₄ = trans (sym j2) (+-comm (x + y) y)
  lift-∨ b₄ m₄ = sym j3
  lift-∨ b₄ a₄ = sym j1
  lift-∨ b₄ t₄ = sym j2
  lift-∨ b₄ b₄ = sym (+-idem (x + y))

  -- Any map that preserves meet and join and agrees on the two
  -- generators is `lift`.
  unique : (G : Four → Carrier) →
           (∀ f g → G (f ∧₄ g) ≡ G f ∙ G g) →
           (∀ f g → G (f ∨₄ g) ≡ G f + G g) →
           G a₄ ≡ x → G t₄ ≡ y →
           ∀ f → G f ≡ lift f
  unique G G-∧ G-∨ ga gt m₄ = trans (G-∧ a₄ t₄) (cong₂ _∙_ ga gt)
  unique G G-∧ G-∨ ga gt a₄ = ga
  unique G G-∧ G-∨ ga gt t₄ = gt
  unique G G-∧ G-∨ ga gt b₄ = trans (G-∨ a₄ t₄) (cong₂ _+_ ga gt)

------------------------------------------------------------------------
-- Four inside Seven

ι : Four → Seven
ι m₄ = mixed
ι a₄ = argued₇
ι t₄ = tested₇
ι b₄ = both

ι-∧ : ∀ a b → ι (a ∧₄ b) ≡ ι a ∧ ι b
ι-∧ m₄ m₄ = refl
ι-∧ m₄ a₄ = refl
ι-∧ m₄ t₄ = refl
ι-∧ m₄ b₄ = refl
ι-∧ a₄ m₄ = refl
ι-∧ a₄ a₄ = refl
ι-∧ a₄ t₄ = refl
ι-∧ a₄ b₄ = refl
ι-∧ t₄ m₄ = refl
ι-∧ t₄ a₄ = refl
ι-∧ t₄ t₄ = refl
ι-∧ t₄ b₄ = refl
ι-∧ b₄ m₄ = refl
ι-∧ b₄ a₄ = refl
ι-∧ b₄ t₄ = refl
ι-∧ b₄ b₄ = refl

ι-∨ : ∀ a b → ι (a ∨₄ b) ≡ ι a ∨ ι b
ι-∨ m₄ m₄ = refl
ι-∨ m₄ a₄ = refl
ι-∨ m₄ t₄ = refl
ι-∨ m₄ b₄ = refl
ι-∨ a₄ m₄ = refl
ι-∨ a₄ a₄ = refl
ι-∨ a₄ t₄ = refl
ι-∨ a₄ b₄ = refl
ι-∨ t₄ m₄ = refl
ι-∨ t₄ a₄ = refl
ι-∨ t₄ t₄ = refl
ι-∨ t₄ b₄ = refl
ι-∨ b₄ m₄ = refl
ι-∨ b₄ a₄ = refl
ι-∨ b₄ t₄ = refl
ι-∨ b₄ b₄ = refl

ι-injective : ∀ a b → ι a ≡ ι b → a ≡ b
ι-injective m₄ m₄ _ = refl
ι-injective m₄ a₄ ()
ι-injective m₄ t₄ ()
ι-injective m₄ b₄ ()
ι-injective a₄ m₄ ()
ι-injective a₄ a₄ _ = refl
ι-injective a₄ t₄ ()
ι-injective a₄ b₄ ()
ι-injective t₄ m₄ ()
ι-injective t₄ a₄ ()
ι-injective t₄ t₄ _ = refl
ι-injective t₄ b₄ ()
ι-injective b₄ m₄ ()
ι-injective b₄ a₄ ()
ι-injective b₄ t₄ ()
ι-injective b₄ b₄ _ = refl

data Shape : Seven → Set where
  bottom : Shape open₇
  middle : ∀ f → Shape (ι f)
  top₁   : Shape postulated₇
  top₂   : Shape proven₇

shape : ∀ s → Shape s
shape open₇       = bottom
shape mixed       = middle m₄
shape argued₇     = middle a₄
shape tested₇     = middle t₄
shape both        = middle b₄
shape postulated₇ = top₁
shape proven₇     = top₂

bottom-below-middle : ∀ f → open₇ ∧ ι f ≡ open₇
bottom-below-middle f = ∧-zero (ι f)

middle-below-top : ∀ f → ι f ∧ postulated₇ ≡ ι f
middle-below-top m₄ = refl
middle-below-top a₄ = refl
middle-below-top t₄ = refl
middle-below-top b₄ = refl

top-chain : postulated₇ ∧ proven₇ ≡ postulated₇
top-chain = refl

------------------------------------------------------------------------
-- Seven is not the free bounded distributive lattice on two generators

record BHom (h : Seven → Seven) : Set where
  field
    pres-∧ : ∀ a b → h (a ∧ b) ≡ h a ∧ h b
    pres-∨ : ∀ a b → h (a ∨ b) ≡ h a ∨ h b
    pres-𝟘 : h open₇ ≡ open₇
    pres-𝟙 : h proven₇ ≡ proven₇
    gen-a  : h argued₇ ≡ argued₇
    gen-t  : h tested₇ ≡ tested₇

-- Merge the two members of the top chain.
collapse : Seven → Seven
collapse postulated₇ = proven₇
collapse open₇   = open₇
collapse mixed   = mixed
collapse argued₇ = argued₇
collapse tested₇ = tested₇
collapse both    = both
collapse proven₇ = proven₇

collapse-∧ : ∀ a b → collapse (a ∧ b) ≡ collapse a ∧ collapse b
collapse-∧ open₇ open₇ = refl
collapse-∧ open₇ mixed = refl
collapse-∧ open₇ argued₇ = refl
collapse-∧ open₇ tested₇ = refl
collapse-∧ open₇ both = refl
collapse-∧ open₇ postulated₇ = refl
collapse-∧ open₇ proven₇ = refl
collapse-∧ mixed open₇ = refl
collapse-∧ mixed mixed = refl
collapse-∧ mixed argued₇ = refl
collapse-∧ mixed tested₇ = refl
collapse-∧ mixed both = refl
collapse-∧ mixed postulated₇ = refl
collapse-∧ mixed proven₇ = refl
collapse-∧ argued₇ open₇ = refl
collapse-∧ argued₇ mixed = refl
collapse-∧ argued₇ argued₇ = refl
collapse-∧ argued₇ tested₇ = refl
collapse-∧ argued₇ both = refl
collapse-∧ argued₇ postulated₇ = refl
collapse-∧ argued₇ proven₇ = refl
collapse-∧ tested₇ open₇ = refl
collapse-∧ tested₇ mixed = refl
collapse-∧ tested₇ argued₇ = refl
collapse-∧ tested₇ tested₇ = refl
collapse-∧ tested₇ both = refl
collapse-∧ tested₇ postulated₇ = refl
collapse-∧ tested₇ proven₇ = refl
collapse-∧ both open₇ = refl
collapse-∧ both mixed = refl
collapse-∧ both argued₇ = refl
collapse-∧ both tested₇ = refl
collapse-∧ both both = refl
collapse-∧ both postulated₇ = refl
collapse-∧ both proven₇ = refl
collapse-∧ postulated₇ open₇ = refl
collapse-∧ postulated₇ mixed = refl
collapse-∧ postulated₇ argued₇ = refl
collapse-∧ postulated₇ tested₇ = refl
collapse-∧ postulated₇ both = refl
collapse-∧ postulated₇ postulated₇ = refl
collapse-∧ postulated₇ proven₇ = refl
collapse-∧ proven₇ open₇ = refl
collapse-∧ proven₇ mixed = refl
collapse-∧ proven₇ argued₇ = refl
collapse-∧ proven₇ tested₇ = refl
collapse-∧ proven₇ both = refl
collapse-∧ proven₇ postulated₇ = refl
collapse-∧ proven₇ proven₇ = refl

collapse-∨ : ∀ a b → collapse (a ∨ b) ≡ collapse a ∨ collapse b
collapse-∨ open₇ open₇ = refl
collapse-∨ open₇ mixed = refl
collapse-∨ open₇ argued₇ = refl
collapse-∨ open₇ tested₇ = refl
collapse-∨ open₇ both = refl
collapse-∨ open₇ postulated₇ = refl
collapse-∨ open₇ proven₇ = refl
collapse-∨ mixed open₇ = refl
collapse-∨ mixed mixed = refl
collapse-∨ mixed argued₇ = refl
collapse-∨ mixed tested₇ = refl
collapse-∨ mixed both = refl
collapse-∨ mixed postulated₇ = refl
collapse-∨ mixed proven₇ = refl
collapse-∨ argued₇ open₇ = refl
collapse-∨ argued₇ mixed = refl
collapse-∨ argued₇ argued₇ = refl
collapse-∨ argued₇ tested₇ = refl
collapse-∨ argued₇ both = refl
collapse-∨ argued₇ postulated₇ = refl
collapse-∨ argued₇ proven₇ = refl
collapse-∨ tested₇ open₇ = refl
collapse-∨ tested₇ mixed = refl
collapse-∨ tested₇ argued₇ = refl
collapse-∨ tested₇ tested₇ = refl
collapse-∨ tested₇ both = refl
collapse-∨ tested₇ postulated₇ = refl
collapse-∨ tested₇ proven₇ = refl
collapse-∨ both open₇ = refl
collapse-∨ both mixed = refl
collapse-∨ both argued₇ = refl
collapse-∨ both tested₇ = refl
collapse-∨ both both = refl
collapse-∨ both postulated₇ = refl
collapse-∨ both proven₇ = refl
collapse-∨ postulated₇ open₇ = refl
collapse-∨ postulated₇ mixed = refl
collapse-∨ postulated₇ argued₇ = refl
collapse-∨ postulated₇ tested₇ = refl
collapse-∨ postulated₇ both = refl
collapse-∨ postulated₇ postulated₇ = refl
collapse-∨ postulated₇ proven₇ = refl
collapse-∨ proven₇ open₇ = refl
collapse-∨ proven₇ mixed = refl
collapse-∨ proven₇ argued₇ = refl
collapse-∨ proven₇ tested₇ = refl
collapse-∨ proven₇ both = refl
collapse-∨ proven₇ postulated₇ = refl
collapse-∨ proven₇ proven₇ = refl

id-BHom : BHom (λ s → s)
id-BHom = record
  { pres-∧ = λ a b → refl ; pres-∨ = λ a b → refl
  ; pres-𝟘 = refl ; pres-𝟙 = refl ; gen-a = refl ; gen-t = refl }

collapse-BHom : BHom collapse
collapse-BHom = record
  { pres-∧ = collapse-∧ ; pres-∨ = collapse-∨
  ; pres-𝟘 = refl ; pres-𝟙 = refl ; gen-a = refl ; gen-t = refl }

postulated≢proven : postulated₇ ≡ proven₇ → ⊥
postulated≢proven ()

-- Two bound-preserving maps that fix both generators need not be equal.
not-unique : ((h k : Seven → Seven) → BHom h → BHom k → ∀ s → h s ≡ k s) → ⊥
not-unique u =
  postulated≢proven (u (λ s → s) collapse id-BHom collapse-BHom postulated₇)
