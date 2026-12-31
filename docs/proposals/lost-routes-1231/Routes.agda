{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
--
-- Continues WhispersAndScripts.agda. PROVEN about the model only.
--
--   R0  Agree the scale first. Whole numbers go into signed numbers one way;
--       no way back fits every signed number.
--   R1  Two routes to 10 are different, though the number is the same.
--   R2  Forget the route and the difference is gone for good.
--   R3  "Because" has a direction. "Means the same as" does not. No relation
--       that can always be reversed can stand for "because".
--
-- Note: R1 needs no homotopy. The routes are points of the fibre over 10
-- (the Echo of echo-types), not paths inside the numbers. Homotopy would be
-- needed only to compare one way of rewriting a route with another: OPEN.
module Routes where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List
open import Agda.Builtin.Sigma
open import LostInTranslation using (⊥; ¬_; sym; trans; cong; no-decoder)

-- R0 --------------------------------------------------------------------
data Signed : Set where
  whole : Nat → Signed          -- 0, 1, 2 ...
  below : Nat → Signed          -- -1, -2 ...

embed-keeps : ∀ {m n} → whole m ≡ whole n → m ≡ n
embed-keeps = cong size
  where
    size : Signed → Nat
    size (whole n) = n
    size (below _) = zero

out-of-reach : ¬ (Σ Nat λ n → whole n ≡ below zero)
out-of-reach (_ , ())

no-return : ¬ (Σ (Signed → Nat) λ back → ∀ s → whole (back s) ≡ s)
no-return (back , ok) = out-of-reach (back (below zero) , ok (below zero))

-- R1 --------------------------------------------------------------------
-- Addition only: a route is a start and the steps added to it.
record Route : Set where
  constructor from_by_
  field start : Nat
        steps : List Nat

total : List Nat → Nat
total []       = zero
total (x ∷ xs) = x + total xs

arrive : Route → Nat
arrive (from s by xs) = s + total xs

Echo : Nat → Set                -- the fibre: every route that lands on n
Echo n = Σ Route λ r → arrive r ≡ n

six-more doubled : Echo 10
six-more = (from 4 by (6 ∷ [])) , refl
doubled  = (from 5 by (5 ∷ [])) , refl

same-number : arrive (fst six-more) ≡ arrive (fst doubled)
same-number = refl

different-routes : ¬ (six-more ≡ doubled)
different-routes p with cong (λ e → Route.start (fst e)) p
... | ()

-- R2 --------------------------------------------------------------------
number-forgets-route : ¬ (Σ (Nat → Route) λ recall → ∀ r → recall (arrive r) ≡ r)
number-forgets-route =
  no-decoder arrive (λ r → r) {fst six-more} {fst doubled} refl (λ ())

-- R3 --------------------------------------------------------------------
data Claim : Set where evidence conclusion : Claim

data Because : Claim → Claim → Set where
  supports : Because evidence conclusion

one-way : ¬ (Because conclusion evidence)
one-way ()

reversible-cannot-be-because : (R : Claim → Claim → Set) →
  (∀ {a b} → R a b → R b a) →
  (∀ {a b} → Because a b → R a b) →
  ¬ (∀ {a b} → R a b → Because a b)
reversible-cannot-be-because R flip into back = one-way (back (flip (into supports)))
