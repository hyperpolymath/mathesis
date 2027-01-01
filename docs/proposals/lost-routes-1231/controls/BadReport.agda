{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadReport where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import LostInTranslation
open Search Bool
-- Claiming absence for a chat outside the scope must not typecheck.
bad : Report (λ _ → false) (λ _ → true) true
bad = absent refl refl
