{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadFit where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Sigma
open import WhispersAndScripts
-- Parts that clash on what is shared must not fit.
open Scripts Bool Bool Bool
bad : Fits (true , true) (false , true)
bad = agree→fits _ _ refl
