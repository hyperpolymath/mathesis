{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder A, rung A8: two subjects together
-- are one subject with the paired view. The residue of rung B4 is, under
-- the section 2.1 flags, the class of w for the paired view.
-- The import cone is Agda.Builtin and SameWorld.
module SameWorldJoint where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)
open import Agda.Builtin.List using (List)
open import SameWorld using (_×_; module World)

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

pair≡ : {A B : Set} {a a′ : A} {b b′ : B} →
        a ≡ a′ → b ≡ b′ → _≡_ {A = A × B} (a , b) (a′ , b′)
pair≡ refl refl = refl

module _ (In W : Set) (step : W → In → W)
         {P₁ P₂ : Set} (see₁ : W → P₁) (see₂ : W → P₂) where
  open World In W step
  open View see₁ using () renaming (beh to beh₁; _~_ to _~₁_)
  open View see₂ using () renaming (beh to beh₂; _~_ to _~₂_)
  open Two see₁ see₂ using (SameWorld)

  -- The paired view: one subject that sees what both see.
  see₁₂ : W → P₁ × P₂
  see₁₂ w = see₁ w , see₂ w

  open View see₁₂ using () renaming (_~_ to _~₁₂_)

  -- The paired subject cannot tell two states apart exactly when
  -- neither subject can.
  split : ∀ {w w′} → w ~₁₂ w′ → (w ~₁ w′) × (w ~₂ w′)
  split e = (λ is → cong fst (e is)) , (λ is → cong snd (e is))

  join : ∀ {w w′} → (w ~₁ w′) × (w ~₂ w′) → w ~₁₂ w′
  join (e₁ , e₂) is = pair≡ (e₁ is) (e₂ is)

  -- A witness that two experiences are of the same world as w is a state
  -- that the paired subject cannot tell apart from w, and conversely.
  to-class : ∀ {w} → SameWorld (beh₁ w) (beh₂ w) → Σ W (λ w′ → w′ ~₁₂ w)
  to-class (w′ , e) = w′ , join e

  from-class : ∀ {w} → Σ W (λ w′ → w′ ~₁₂ w) → SameWorld (beh₁ w) (beh₂ w)
  from-class (w′ , e) = w′ , split e
