{-# OPTIONS --cubical --safe #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B5, the computation rule:
-- transport along `ua e` is the map of e. So the path of types of rung B5
-- carries an equality of experiences to the pointwise statement, and no
-- other map. The import cone is Agda.Primitive, Agda.Builtin and
-- SameWorldUnivalence.
module SameWorldTransport where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primTransp to transp)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (_≃_)
open import Agda.Builtin.Sigma using (fst)
open import Agda.Builtin.List using (List)
open import SameWorldUnivalence

transport : {A B : Set} → A ≡ B → A → B
transport p a = transp (λ i → p i) i0 a

-- The computation rule of univalence.
uaβ : {A B : Set} (e : A ≃ B) (x : A) → transport (ua e) x ≡ fst e x
uaβ {B = B} e x i = transp (λ _ → B) i (fst e x)

module _ (In W : Set) (step : W → In → W) {P : Set} (see : W → P) where
  open World In W step
  open View see

  -- Transport along the path of rung B5 is the map ≡→~ of rung B1.
  ≡≡~-computes : ∀ {w w′} (p : beh w ≡ beh w′) →
                 transport ≡≡~ p ≡ (λ is k → p k is)
  ≡≡~-computes p = uaβ ≡≃~ p
