{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell <j.d.a.jewell@open.ac.uk>
--
-- SKETCH, not a registered result. Two things a bare verdict leaves out: when it
-- was true, and what it rests on.
module DatedWarrants where

open import Data.Bool.Base using (Bool; true; false)
open import Data.Empty using (⊥)
open import Data.Nat.Base using (ℕ; zero; suc; _≤_; z≤n; s≤s)
open import Data.Product.Base using (Σ; _×_; _,_)
open import Data.Unit.Base using (⊤; tt)
open import Relation.Binary.PropositionalEquality
open import Relation.Nullary using (¬_)

-- W1. A warrant from a perfect source, for the day it was issued.
record Warrant (Holds : ℕ → Set) : Set where
  constructor issued
  field
    day : ℕ
    was : Holds day

-- W2. It does not say that the claim still holds.
Early : ℕ → Set
Early zero = ⊤
Early (suc _) = ⊥

good-warrant : Warrant Early
good-warrant = issued 0 tt

stale : ¬ ((Holds : ℕ → Set) → Warrant Holds → (now : ℕ) → Holds now)
stale still = still Early good-warrant 1

-- W3. It does if claims of that kind last.
Lasting : (ℕ → Set) → Set
Lasting Holds = ∀ {m n} → m ≤ n → Holds m → Holds n

still-good : {Holds : ℕ → Set} → Lasting Holds → (w : Warrant Holds) →
  (now : ℕ) → Warrant.day w ≤ now → Holds now
still-good lasts w now later = lasts later (Warrant.was w)

-- W4. Conclusions reached from what was given, with some accepted bridges.
data Reached {F : Set} (Given : F → Set) (Bridge : F → F → Set) : F → Set where
  given : ∀ {a} → Given a → Reached Given Bridge a
  by    : ∀ {a b} → Bridge a b → Reached Given Bridge a → Reached Given Bridge b

RestsOn : ∀ {F Given Bridge} → (F → F → Set) → {b : F} →
  Reached Given Bridge b → Set
RestsOn Kept (given _) = ⊤
RestsOn Kept (by {a} {b} _ r) = Kept a b × RestsOn Kept r

-- W5. Withdraw some bridges. A conclusion survives if the ones it used are kept.
survives : ∀ {F Given Bridge Kept} {b : F} (r : Reached Given Bridge b) →
  RestsOn Kept r → Reached Given Kept b
survives (given g) _ = given g
survives (by _ r) (k , ks) = by k (survives r ks)

-- W6. "Reached" as a bare label does not say whether a bridge was used.
used-one : ∀ {F Given Bridge} {b : F} → Reached {F} Given Bridge b → Bool
used-one (given _) = false
used-one (by _ _) = true

Any : Bool → Set
Any _ = ⊤
Link : Bool → Bool → Set
Link _ _ = ⊤

label-hides-it : ¬ Σ (⊤ → Bool) λ read →
  (r : Reached Any Link true) → read tt ≡ used-one r
label-hides-it (read , right)
  with trans (sym (right (given tt))) (right (by {a = false} tt (given tt)))
... | ()
