{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B11: the known world is an
-- effective quotient. Two states have one class in W / ~ exactly when the
-- subject cannot tell them apart, and the two statements are one TYPE.
-- The rung number B11 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical,
-- SameWorldCoPath and SameWorldUnivalence.
module SameWorldEffective where

open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (_≃_)
open import Agda.Builtin.Sigma using (_,_)
open import Agda.Builtin.List using (List)
open import SameWorldCubical
  using (sym; _∙_; isSet; [_]; eq/; squash/; module World; module Seen)
open import SameWorldCoPath using (module IsoToEquiv)
open import SameWorldUnivalence using (ua)

module _ (In W : Set) (step : W → In → W)
         {P : Set} (Pset : isSet P) (see : W → P) where
  open World In W step
  open View see
  open Seen In W step Pset see

  -- From equal classes to "cannot tell apart": read the experience.
  back : ∀ a b → _≡_ {A = Known} [ a ] [ b ] → a ~ b
  back a b p is = sym (same a is) ∙ (λ k → KV.beh (p k) is) ∙ same b is

  -- "Cannot tell apart" is a proposition, because P is a set.
  ~-prop : ∀ a b (e f : a ~ b) → e ≡ f
  ~-prop a b e f k is = Pset (beh a is) (beh b is) (e is) (f is) k

  effective≃ : ∀ a b → (_≡_ {A = Known} [ a ] [ b ]) ≃ (a ~ b)
  effective≃ a b =
    back a b ,
    IsoToEquiv.isoToIsEquiv (back a b) (eq/ a b)
      (λ e → ~-prop a b (back a b (eq/ a b e)) e)
      (λ p → squash/ [ a ] [ b ] (eq/ a b (back a b p)) p)

  -- B11. Equal classes and "cannot tell apart" are one type.
  effective : ∀ a b → (_≡_ {A = Known} [ a ] [ b ]) ≡ (a ~ b)
  effective a b = ua (effective≃ a b)
