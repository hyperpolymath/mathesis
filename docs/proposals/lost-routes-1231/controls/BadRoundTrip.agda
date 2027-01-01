{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadRoundTrip where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Sigma
open import WhispersAndScripts
-- A passed round trip must not count as proof that nothing was added.
module A = Additions Bool
bad : ∀ (f : Bool → A.Report) → A.RoundTrip f → A.Covered f
bad f rt s = refl
