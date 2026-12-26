{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B12: rung B8 for two
-- subjects. The world that two subjects know together, W / ~₁₂, is the
-- type of joint experiences that some state has. A joint experience is a
-- function from input words to pairs of percepts.
-- The rung number B12 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical,
-- SameWorldImage and SameWorldJointKnown.
module SameWorldJointImage where

open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Sigma using (_,_; fst; snd)
open import Agda.Builtin.List using (List)
open import SameWorldCubical using (_×_; isSet)
open import SameWorldImage using (module Image)
open import SameWorldJointKnown using (see₁₂; K₁₂)

-- A product of two sets is a set.
×-set : {A B : Set} → isSet A → isSet B → isSet (A × B)
×-set sA sB x y p q j k =
  sA (fst x) (fst y) (λ k → fst (p k)) (λ k → fst (q k)) j k ,
  sB (snd x) (snd y) (λ k → snd (p k)) (λ k → snd (q k)) j k

module _ (In W : Set) (step : W → In → W)
         {P₁ P₂ : Set} (S₁ : isSet P₁) (S₂ : isSet P₂)
         (see₁ : W → P₁) (see₂ : W → P₂) where

  open Image In W step (×-set S₁ S₂) (see₁₂ In W step S₁ S₂ see₁ see₂)
    using (Im; Known≡Im)

  -- B12. The jointly known world of rung B10 is the image of the joint
  -- experience.
  K₁₂≡Im : K₁₂ In W step S₁ S₂ see₁ see₂ ≡ Im
  K₁₂≡Im = Known≡Im
