{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder A, rung A7: a refutation.
-- "Cannot tell apart" does not give "equal state" in the world itself.
-- So `collapse` (rung B3) is a fact about the quotient W / ~, and it is
-- false for W. The import cone is Agda.Builtin and SameWorld.
module SameWorldBlind where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Unit using (⊤; tt)
open import SameWorld using (⊥; subst; module World; module Gaslight)

module Blind where

  -- The world is one bit that never changes. The subject sees nothing.
  open Gaslight using (still; T)
  open World ⊤ Bool still
  open View (λ _ → tt)

  -- The subject cannot tell true from false.
  blind : true ~ false
  blind _ = refl

  -- The two states are not equal.
  apart : true ≡ false → ⊥
  apart e = subst T e tt

  -- So the claim "w ~ w′ gives w ≡ w′" is false in this world.
  no-collapse : (∀ w w′ → w ~ w′ → w ≡ w′) → ⊥
  no-collapse c = apart (c true false blind)
