{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder A, rung A9: the common world under
-- the section 2.1 flags. It is the form without quotient types of one
-- reading of rung B6 (the reading is this author's; the B6 design is not
-- in the repository). Two states are the same in the common world when a
-- chain of "subject 1 cannot tell apart" and "subject 2 cannot tell apart"
-- joins them. The import cone is Agda.Builtin and SameWorld.
module SameWorldCommon where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Unit using (⊤; tt)
open import SameWorld using (⊥; trans; subst; module World; module Gaslight)

module Common (In W : Set) (step : W → In → W)
              {P₁ P₂ : Set} (see₁ : W → P₁) (see₂ : W → P₂) where
  open World In W step
  open View see₁ using () renaming (_~_ to _~₁_; ~-sym to sym₁)
  open View see₂ using () renaming (_~_ to _~₂_; ~-sym to sym₂)

  -- A chain of steps. Each step is one subject who cannot tell apart.
  data _≈_ : W → W → Set where
    done : ∀ {w} → w ≈ w
    via₁ : ∀ {a b c} → a ~₁ b → b ≈ c → a ≈ c
    via₂ : ∀ {a b c} → a ~₂ b → b ≈ c → a ≈ c

  in₁ : ∀ {a b} → a ~₁ b → a ≈ b
  in₁ e = via₁ e done

  in₂ : ∀ {a b} → a ~₂ b → a ≈ b
  in₂ e = via₂ e done

  ≈-trans : ∀ {a b c} → a ≈ b → b ≈ c → a ≈ c
  ≈-trans done       s = s
  ≈-trans (via₁ e r) s = via₁ e (≈-trans r s)
  ≈-trans (via₂ e r) s = via₂ e (≈-trans r s)

  ≈-sym : ∀ {a b} → a ≈ b → b ≈ a
  ≈-sym done       = done
  ≈-sym (via₁ e r) = ≈-trans (≈-sym r) (in₁ (sym₁ e))
  ≈-sym (via₂ e r) = ≈-trans (≈-sym r) (in₂ (sym₂ e))

  -- The common world is a world again: a step respects the chains.
  ≈-step : ∀ {a b} → a ≈ b → ∀ i → step a i ≈ step b i
  ≈-step done       i = done
  ≈-step (via₁ e r) i = via₁ (λ is → e (i ∷ is)) (≈-step r i)
  ≈-step (via₂ e r) i = via₂ (λ is → e (i ∷ is)) (≈-step r i)

  -- It is the least such relation: every reflexive and transitive
  -- relation that holds both "cannot tell apart" relations holds it.
  least : (R : W → W → Set) →
          (∀ {w} → R w w) → (∀ {a b c} → R a b → R b c → R a c) →
          (∀ {a b} → a ~₁ b → R a b) → (∀ {a b} → a ~₂ b → R a b) →
          ∀ {a b} → a ≈ b → R a b
  least R r t f₁ f₂ done       = r
  least R r t f₁ f₂ (via₁ e s) = t (f₁ e) (least R r t f₁ f₂ s)
  least R r t f₁ f₂ (via₂ e s) = t (f₂ e) (least R r t f₁ f₂ s)

  -- The pushout property without quotient types: a function that both
  -- subjects' relations respect is a function on the common world.
  common : {X : Set} (f : W → X) →
           (∀ {a b} → a ~₁ b → f a ≡ f b) →
           (∀ {a b} → a ~₂ b → f a ≡ f b) →
           ∀ {a b} → a ≈ b → f a ≡ f b
  common f g₁ g₂ done       = refl
  common f g₁ g₂ (via₁ e s) = trans (g₁ e) (common f g₁ g₂ s)
  common f g₁ g₂ (via₂ e s) = trans (g₂ e) (common f g₁ g₂ s)

------------------------------------------------------------------------
-- A refutation. The view of subject 1 is not a function on the common
-- world. The world is one bit that never changes. Subject 1 sees the
-- bit. Subject 2 sees nothing.

module NoView where

  open Gaslight using (still; T)
  open Common ⊤ Bool still (λ b → b) (λ _ → tt)

  merged : true ≈ false
  merged = in₂ (λ _ → refl)

  no-view : (∀ {a b} → a ≈ b → a ≡ b) → ⊥
  no-view v = subst T (v merged) tt
