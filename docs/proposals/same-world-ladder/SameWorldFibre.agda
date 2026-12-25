{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B4 completed: the fibre
-- of the joint view over what w shows and the residue Hidden w are one
-- TYPE. Rung B4 gave the two maps `to` and `from`, inverse by computation.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical and
-- SameWorldUnivalence.
module SameWorldFibre where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primINeg to ~_; primIMax to _∨_)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (isEquiv; equiv-proof; _≃_)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import SameWorldCubical using (module World; module Two)
open import SameWorldUnivalence using (ua)

module _ (In W : Set) (step : W → In → W)
         {P₁ P₂ : Set} (see₁ : W → P₁) (see₂ : W → P₂) where
  open World In W step
  open View see₁ using () renaming (beh to beh₁)
  open View see₂ using () renaming (beh to beh₂)
  open Two In W step see₁ see₂

  to-isEquiv : ∀ {w} → isEquiv (to {w})
  equiv-proof (to-isEquiv {w}) h = (from h , (λ _ → h)) , contr
    where
    contr : (z : Σ (SameWorld (beh₁ w) (beh₂ w)) (λ s → to s ≡ h)) →
            (from h , (λ _ → h)) ≡ z
    contr (s , q) j = from (q (~ j)) , (λ k → q (k ∨ ~ j))

  residue≃ : ∀ w → SameWorld (beh₁ w) (beh₂ w) ≃ Hidden w
  residue≃ w = to , to-isEquiv

  -- B4, completed. "Of the same world as w" is the residue of w.
  residue : ∀ w → SameWorld (beh₁ w) (beh₂ w) ≡ Hidden w
  residue w = ua (residue≃ w)
