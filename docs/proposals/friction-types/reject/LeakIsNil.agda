{-# OPTIONS --safe --without-K --cubical-compatible --exact-split --no-sized-types --no-guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Negative control: MUST FAIL.  A route with 1 leaking step is not nil.
module reject.LeakIsNil where
open import ResourceAlgebra.Prelude
open import FrictionSlice
bad : entry-drift (step 0 1 leak []) ≡ 0
bad = refl
