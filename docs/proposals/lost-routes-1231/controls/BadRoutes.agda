{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
module controls.BadRoutes where
open import Agda.Builtin.Equality
open import Routes
-- Same number must not mean same route.
bad : six-more ≡ doubled
bad = refl
