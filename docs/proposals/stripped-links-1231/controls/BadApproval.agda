{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- WRONG ON PURPOSE. Matching headings do not make two contracts the same.
module controls.BadApproval where
open import Relation.Binary.PropositionalEquality using (_≡_; refl)
open import Approval
bad : before ≡ after
bad = refl
