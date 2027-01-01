{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- WRONG ON PURPOSE. The outside form has nowhere to put a secret.
module controls.BadCrossing (Text Name Secret : Set) where
open import StrippedLinks
open Boundary Text Name Secret
leak : Home → Outside
leak (plain t) = plain t
leak (secret n s) = plain s
