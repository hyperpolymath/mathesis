{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B7: rungs B2 and B3 meet.
-- The known world W / ~ sits inside the final coalgebra of experiences:
-- its unfold map is injective. So the known world has no state beyond
-- the experiences that can occur (a minimal realisation).
-- The rung number B7 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical and
-- SameWorldCollapse.
module SameWorldMinimal where

open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.List using (List; []; _∷_)
open import SameWorldCubical
  using (refl; sym; cong; _∙_; isSet; Beh; [_];
         module World; module Final; module Seen)
open import SameWorldCollapse using (module SeenAll)
open Beh

-- Read an experience along an input word.
read : {In P : Set} → Beh In P → List In → P
read b []       = head b
read b (i ∷ is) = read (tail b i) is

-- Reading the unfolded experience of a state gives its word experience.
module _ (In W : Set) (step : W → In → W) {P : Set} (see : W → P) where
  open World In W step
  open View see
  open Final In W step see

  read-unfold : ∀ w is → read (unfold w) is ≡ beh w is
  read-unfold w []       = refl
  read-unfold w (i ∷ is) = read-unfold (step w i) is

module _ (In W : Set) (step : W → In → W)
         {P : Set} (Pset : isSet P) (see : W → P) where
  open Seen In W step Pset see
  open SeenAll In W step Pset see
  open Final In Known step/ see/ renaming (unfold to unfold/)

  -- B7. Two points of the known world with one experience are equal.
  unfold-injective : ∀ x y → unfold/ x ≡ unfold/ y → x ≡ y
  unfold-injective x y p =
    beh-injective x y
      (λ k is → (sym (read-unfold In Known step/ see/ x is)
                 ∙ cong (λ b → read b is) p
                 ∙ read-unfold In Known step/ see/ y is) k)
