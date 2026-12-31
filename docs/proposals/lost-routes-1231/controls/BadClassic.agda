{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadClassic where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import LostInTranslation
-- A lost messenger must not explain today.
bad : outcome (faults true false true) ≡ today
bad = refl
