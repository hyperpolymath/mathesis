{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadDenial where
open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import LostInTranslation
module S = Search Bool
-- "I could not reach it, so it does not exist" must not typecheck.
bad : ∀ (s : S.Scope) (w : S.World) (c : Bool) → s c ≡ false → w c ≡ false
bad s w c p = refl
