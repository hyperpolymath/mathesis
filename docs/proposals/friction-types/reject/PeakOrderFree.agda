{-# OPTIONS --safe --without-K --cubical-compatible --exact-split --no-sized-types --no-guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Negative control: MUST FAIL.  Peak is not order-free.
module reject.PeakOrderFree where
open import ResourceAlgebra.Prelude
open import ResourceAlgebra.Instances.HWM
open import FrictionSlice using (release2; hold3)
bad : peak (release2 ⊗h hold3) ≡ peak (hold3 ⊗h release2)
bad = refl
