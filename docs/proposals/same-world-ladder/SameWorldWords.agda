{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B9: the two forms of an
-- experience are one type. Rung A2 uses a function on input words. Rung A4
-- uses the coinductive type Beh. Reading along a word is an equivalence.
-- The rung number B9 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical,
-- SameWorldMinimal, SameWorldCoPath and SameWorldUnivalence.
module SameWorldWords where

open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (_≃_)
open import Agda.Builtin.Sigma using (_,_)
open import Agda.Builtin.List using (List; []; _∷_)
open import SameWorldCubical using (refl; Beh)
open import SameWorldMinimal using (read)
open import SameWorldCoPath using (module IsoToEquiv)
open import SameWorldUnivalence using (ua)
open Beh

module _ {In P : Set} where

  -- Build the coinductive experience from the word experience.
  tab : (List In → P) → Beh In P
  head (tab b)   = b []
  tail (tab b) i = tab (λ is → b (i ∷ is))

  read-tab : ∀ b is → read (tab b) is ≡ b is
  read-tab b []       = refl
  read-tab b (i ∷ is) = read-tab (λ is → b (i ∷ is)) is

  tab-read : ∀ b → tab (read b) ≡ b
  head (tab-read b k)   = head b
  tail (tab-read b k) i = tab-read (tail b i) k

  Beh≃Words : Beh In P ≃ (List In → P)
  Beh≃Words = read , IsoToEquiv.isoToIsEquiv read tab
                       (λ b k is → read-tab b is k) tab-read

  -- B9. The coinductive experience and the word experience are one type.
  Beh≡Words : Beh In P ≡ (List In → P)
  Beh≡Words = ua Beh≃Words
