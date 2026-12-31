{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadHearsay where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Sigma
open import WhispersAndScripts
-- A relayed claim must not be typed as first-hand.
open Hearsay Bool
bad : Heard zero
bad = told (saw true)
