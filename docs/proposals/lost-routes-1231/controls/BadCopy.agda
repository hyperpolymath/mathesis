{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
-- Must be REFUSED: derives a tensor a from one a by using ! rules without a !.
module controls.BadCopy where
open import Agda.Builtin.List
open import LinearCopy
bad : (a ∷ []) ⊢ (a ⊗ a)
bad = contr (⊗R (left (right [])) (derel ax) (derel ax))
