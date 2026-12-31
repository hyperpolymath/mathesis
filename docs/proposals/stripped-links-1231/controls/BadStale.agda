{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- WRONG ON PURPOSE. A good warrant from yesterday does not settle today.
module controls.BadStale where
open import DatedWarrants
bad : Early 1
bad = Warrant.was good-warrant
