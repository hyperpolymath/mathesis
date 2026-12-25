{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B6 (pushout).
-- The design of B6 is not in this repository. This file states and proves
-- ONE READING of it, chosen by the author of this file:
--
--   Two subjects have two known worlds, K₁ = W / ~₁ and K₂ = W / ~₂
--   (rung B3). The world they know in common is C = W / (~₁ or ~₂).
--   C is the pushout, in sets, of K₁ ← W → K₂.
--
-- The pushout is stated by its universal property for maps into sets.
-- A refutation follows: the view of a subject need not descend to C.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical and
-- SameWorldCollapse.
module SameWorldPushout where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primTransp to transp)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.List using (List)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Unit using (⊤; tt)
open import SameWorldCubical
  using (refl; sym; cong; _∙_; isSet; _/_; [_]; eq/; squash/; rec;
         module World)
open import SameWorldCollapse using (elimProp)

data ⊥ : Set where

data _⊎_ (A B : Set) : Set where
  inl : A → A ⊎ B
  inr : B → A ⊎ B

module Common (In W : Set) (step : W → In → W)
              {P₁ P₂ : Set} (see₁ : W → P₁) (see₂ : W → P₂) where
  open World In W step
  open View see₁ using () renaming (_~_ to _~₁_)
  open View see₂ using () renaming (_~_ to _~₂_)

  K₁ K₂ : Set
  K₁ = W / _~₁_
  K₂ = W / _~₂_

  -- One step of "some subject cannot tell apart". The set quotient
  -- closes it under chains.
  _~∨_ : W → W → Set
  a ~∨ b = (a ~₁ b) ⊎ (a ~₂ b)

  -- The world known in common.
  C : Set
  C = W / _~∨_

  i₁ : K₁ → C
  i₁ = rec squash/ [_] (λ a b e → eq/ a b (inl e))

  i₂ : K₂ → C
  i₂ = rec squash/ [_] (λ a b e → eq/ a b (inr e))

  -- The square commutes.
  square : ∀ w → i₁ [ w ] ≡ i₂ [ w ]
  square w = refl

  -- C is a world again: a step respects both relations.
  step∨ : C → In → C
  step∨ c i = rec squash/ (λ w → [ step w i ]) resp c
    where
    resp : ∀ a b → a ~∨ b → [ step a i ] ≡ [ step b i ]
    resp a b (inl e) = eq/ _ _ (inl (λ is → e (i ∷ is)))
      where open import Agda.Builtin.List using (_∷_)
    resp a b (inr e) = eq/ _ _ (inr (λ is → e (i ∷ is)))
      where open import Agda.Builtin.List using (_∷_)

  -- The universal property. X is a set, and f₁ and f₂ agree on states.
  module Universal {X : Set} (Xset : isSet X)
                   (f₁ : K₁ → X) (f₂ : K₂ → X)
                   (comm : ∀ w → f₁ [ w ] ≡ f₂ [ w ]) where

    glue : ∀ a b → a ~∨ b → f₁ [ a ] ≡ f₁ [ b ]
    glue a b (inl e) = cong f₁ (eq/ a b e)
    glue a b (inr e) = comm a ∙ cong f₂ (eq/ a b e) ∙ sym (comm b)

    -- The mediating map.
    h : C → X
    h = rec Xset (λ w → f₁ [ w ]) glue

    h-i₁ : ∀ x → h (i₁ x) ≡ f₁ x
    h-i₁ = elimProp {B = λ x → h (i₁ x) ≡ f₁ x}
                    (λ x → Xset (h (i₁ x)) (f₁ x)) (λ w → refl)

    h-i₂ : ∀ y → h (i₂ y) ≡ f₂ y
    h-i₂ = elimProp {B = λ y → h (i₂ y) ≡ f₂ y}
                    (λ y → Xset (h (i₂ y)) (f₂ y)) comm

    -- The mediating map is the only one.
    unique : (h′ : C → X) → (∀ x → h′ (i₁ x) ≡ f₁ x) → ∀ c → h′ c ≡ h c
    unique h′ p = elimProp {B = λ c → h′ c ≡ h c}
                           (λ c → Xset (h′ c) (h c)) (λ w → p [ w ])

------------------------------------------------------------------------
-- A refutation. The view of subject 1 need not descend to C.
-- The world is one bit that never changes. Subject 1 sees the bit.
-- Subject 2 sees nothing. In C the two states are one point.

module NoView where

  still : Bool → ⊤ → Bool
  still b _ = b

  open Common ⊤ Bool still (λ b → b) (λ _ → tt)

  merged : _≡_ {A = C} [ true ] [ false ]
  merged = eq/ true false (inr (λ is → refl))

  T : Bool → Set
  T true  = ⊤
  T false = ⊥

  apart : true ≡ false → ⊥
  apart p = transp (λ i → T (p i)) i0 tt

  -- No map on C gives back what subject 1 sees.
  no-view : (s : C → Bool) → (∀ w → s [ w ] ≡ w) → ⊥
  no-view s q = apart (sym (q true) ∙ cong s merged ∙ q false)
