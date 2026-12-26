{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B2 at the level of types:
-- "bisimilar" and "equal" are one TYPE for experiences. The two maps of
-- rung B2 are inverse up to a path only, so this needs the general lemma
-- that an isomorphism is an equivalence.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical and
-- SameWorldUnivalence.
module SameWorldCoPath where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primINeg to ~_; primIMin to _∧_; primHComp to hcomp)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (isEquiv; equiv-proof; _≃_)
open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)
open import SameWorldCubical
  using (Beh; _≋_; path; bisim; path-bisim; bisim-path)
open import SameWorldUnivalence using (ua)

------------------------------------------------------------------------
-- An isomorphism is an equivalence.

module IsoToEquiv {A B : Set} (f : A → B) (g : B → A)
                  (s : ∀ y → f (g y) ≡ y) (t : ∀ x → g (f x) ≡ x) where

  module _ (y : B) (x0 x1 : A) (p0 : f x0 ≡ y) (p1 : f x1 ≡ y) where

    fill0 : I → I → A
    fill0 i j = hcomp (λ k → λ { (i = i1) → t x0 (j ∧ k)
                               ; (i = i0) → g y
                               ; (j = i0) → g (p0 (~ i)) })
                      (g (p0 (~ i)))

    fill1 : I → I → A
    fill1 i j = hcomp (λ k → λ { (i = i1) → t x1 (j ∧ k)
                               ; (i = i0) → g y
                               ; (j = i0) → g (p1 (~ i)) })
                      (g (p1 (~ i)))

    fill2 : I → I → A
    fill2 i j = hcomp (λ k → λ { (i = i1) → fill1 (j ∧ k) i1
                               ; (i = i0) → fill0 (j ∧ k) i1
                               ; (j = i0) → g y })
                      (g y)

    p : x0 ≡ x1
    p i = fill2 i i1

    sq : I → I → A
    sq i j = hcomp (λ k → λ { (i = i1) → fill1 j (~ k)
                            ; (i = i0) → fill0 j (~ k)
                            ; (j = i1) → t (fill2 i i1) (~ k)
                            ; (j = i0) → g y })
                   (fill2 i j)

    sq1 : I → I → B
    sq1 i j = hcomp (λ k → λ { (i = i1) → s (p1 (~ j)) k
                             ; (i = i0) → s (p0 (~ j)) k
                             ; (j = i1) → s (f (p i)) k
                             ; (j = i0) → s y k })
                    (f (sq i j))

    lemIso : _≡_ {A = Σ A (λ x → f x ≡ y)} (x0 , p0) (x1 , p1)
    lemIso i = p i , (λ j → sq1 i (~ j))

  isoToIsEquiv : isEquiv f
  equiv-proof isoToIsEquiv y =
    (g y , s y) , (λ z → lemIso y (g y) (fst z) (s y) (snd z))

------------------------------------------------------------------------
-- B2 at the level of types.

module _ {In P : Set} {b b′ : Beh In P} where

  ≋≃≡ : (b ≋ b′) ≃ (b ≡ b′)
  ≋≃≡ = path , IsoToEquiv.isoToIsEquiv path bisim path-bisim bisim-path

  -- Bisimilar experiences and equal experiences are one type.
  ≋≡≡ : (b ≋ b′) ≡ (b ≡ b′)
  ≋≡≡ = ua ≋≃≡
