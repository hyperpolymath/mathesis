{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- WRONG ON PURPOSE. Two ambiguous releases are not ambiguous together.
module controls.BadTogether where
open import Data.Bool.Base using (not)
open import Data.Product.Base using (_,_)
open import Relation.Binary.PropositionalEquality using (refl)
open import StrippedLinks
bad : Ambiguous both
bad (a , b) = (a , not b) , (λ ()) , refl
