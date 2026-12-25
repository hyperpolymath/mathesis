{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Research programme, Line 1, ladder row 12:
-- the status fold over attempts does not depend on order or on repetition.
-- The import cone is Agda.Builtin and PositiveMonotone (this folder).
module StatusFold where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import PositiveMonotone using (⊥; ¬_; Token; t-open; t-argued; t-tested; t-pwp; t-proven; _⊔_)

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

infixr 5 _++_
_++_ : List Token → List Token → List Token
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

------------------------------------------------------------------------
-- 1. The join laws on the five tokens, each by exhaustion.

⊔-idem : ∀ a → a ⊔ a ≡ a
⊔-idem t-open = refl
⊔-idem t-argued = refl
⊔-idem t-tested = refl
⊔-idem t-pwp = refl
⊔-idem t-proven = refl

⊔-open : ∀ a → t-open ⊔ a ≡ a
⊔-open t-open = refl
⊔-open t-argued = refl
⊔-open t-tested = refl
⊔-open t-pwp = refl
⊔-open t-proven = refl

⊔-comm : ∀ a b → a ⊔ b ≡ b ⊔ a
⊔-comm t-open t-open = refl
⊔-comm t-open t-argued = refl
⊔-comm t-open t-tested = refl
⊔-comm t-open t-pwp = refl
⊔-comm t-open t-proven = refl
⊔-comm t-argued t-open = refl
⊔-comm t-argued t-argued = refl
⊔-comm t-argued t-tested = refl
⊔-comm t-argued t-pwp = refl
⊔-comm t-argued t-proven = refl
⊔-comm t-tested t-open = refl
⊔-comm t-tested t-argued = refl
⊔-comm t-tested t-tested = refl
⊔-comm t-tested t-pwp = refl
⊔-comm t-tested t-proven = refl
⊔-comm t-pwp t-open = refl
⊔-comm t-pwp t-argued = refl
⊔-comm t-pwp t-tested = refl
⊔-comm t-pwp t-pwp = refl
⊔-comm t-pwp t-proven = refl
⊔-comm t-proven t-open = refl
⊔-comm t-proven t-argued = refl
⊔-comm t-proven t-tested = refl
⊔-comm t-proven t-pwp = refl
⊔-comm t-proven t-proven = refl

⊔-assoc : ∀ a b c → (a ⊔ b) ⊔ c ≡ a ⊔ (b ⊔ c)
⊔-assoc t-open t-open t-open = refl
⊔-assoc t-open t-open t-argued = refl
⊔-assoc t-open t-open t-tested = refl
⊔-assoc t-open t-open t-pwp = refl
⊔-assoc t-open t-open t-proven = refl
⊔-assoc t-open t-argued t-open = refl
⊔-assoc t-open t-argued t-argued = refl
⊔-assoc t-open t-argued t-tested = refl
⊔-assoc t-open t-argued t-pwp = refl
⊔-assoc t-open t-argued t-proven = refl
⊔-assoc t-open t-tested t-open = refl
⊔-assoc t-open t-tested t-argued = refl
⊔-assoc t-open t-tested t-tested = refl
⊔-assoc t-open t-tested t-pwp = refl
⊔-assoc t-open t-tested t-proven = refl
⊔-assoc t-open t-pwp t-open = refl
⊔-assoc t-open t-pwp t-argued = refl
⊔-assoc t-open t-pwp t-tested = refl
⊔-assoc t-open t-pwp t-pwp = refl
⊔-assoc t-open t-pwp t-proven = refl
⊔-assoc t-open t-proven t-open = refl
⊔-assoc t-open t-proven t-argued = refl
⊔-assoc t-open t-proven t-tested = refl
⊔-assoc t-open t-proven t-pwp = refl
⊔-assoc t-open t-proven t-proven = refl
⊔-assoc t-argued t-open t-open = refl
⊔-assoc t-argued t-open t-argued = refl
⊔-assoc t-argued t-open t-tested = refl
⊔-assoc t-argued t-open t-pwp = refl
⊔-assoc t-argued t-open t-proven = refl
⊔-assoc t-argued t-argued t-open = refl
⊔-assoc t-argued t-argued t-argued = refl
⊔-assoc t-argued t-argued t-tested = refl
⊔-assoc t-argued t-argued t-pwp = refl
⊔-assoc t-argued t-argued t-proven = refl
⊔-assoc t-argued t-tested t-open = refl
⊔-assoc t-argued t-tested t-argued = refl
⊔-assoc t-argued t-tested t-tested = refl
⊔-assoc t-argued t-tested t-pwp = refl
⊔-assoc t-argued t-tested t-proven = refl
⊔-assoc t-argued t-pwp t-open = refl
⊔-assoc t-argued t-pwp t-argued = refl
⊔-assoc t-argued t-pwp t-tested = refl
⊔-assoc t-argued t-pwp t-pwp = refl
⊔-assoc t-argued t-pwp t-proven = refl
⊔-assoc t-argued t-proven t-open = refl
⊔-assoc t-argued t-proven t-argued = refl
⊔-assoc t-argued t-proven t-tested = refl
⊔-assoc t-argued t-proven t-pwp = refl
⊔-assoc t-argued t-proven t-proven = refl
⊔-assoc t-tested t-open t-open = refl
⊔-assoc t-tested t-open t-argued = refl
⊔-assoc t-tested t-open t-tested = refl
⊔-assoc t-tested t-open t-pwp = refl
⊔-assoc t-tested t-open t-proven = refl
⊔-assoc t-tested t-argued t-open = refl
⊔-assoc t-tested t-argued t-argued = refl
⊔-assoc t-tested t-argued t-tested = refl
⊔-assoc t-tested t-argued t-pwp = refl
⊔-assoc t-tested t-argued t-proven = refl
⊔-assoc t-tested t-tested t-open = refl
⊔-assoc t-tested t-tested t-argued = refl
⊔-assoc t-tested t-tested t-tested = refl
⊔-assoc t-tested t-tested t-pwp = refl
⊔-assoc t-tested t-tested t-proven = refl
⊔-assoc t-tested t-pwp t-open = refl
⊔-assoc t-tested t-pwp t-argued = refl
⊔-assoc t-tested t-pwp t-tested = refl
⊔-assoc t-tested t-pwp t-pwp = refl
⊔-assoc t-tested t-pwp t-proven = refl
⊔-assoc t-tested t-proven t-open = refl
⊔-assoc t-tested t-proven t-argued = refl
⊔-assoc t-tested t-proven t-tested = refl
⊔-assoc t-tested t-proven t-pwp = refl
⊔-assoc t-tested t-proven t-proven = refl
⊔-assoc t-pwp t-open t-open = refl
⊔-assoc t-pwp t-open t-argued = refl
⊔-assoc t-pwp t-open t-tested = refl
⊔-assoc t-pwp t-open t-pwp = refl
⊔-assoc t-pwp t-open t-proven = refl
⊔-assoc t-pwp t-argued t-open = refl
⊔-assoc t-pwp t-argued t-argued = refl
⊔-assoc t-pwp t-argued t-tested = refl
⊔-assoc t-pwp t-argued t-pwp = refl
⊔-assoc t-pwp t-argued t-proven = refl
⊔-assoc t-pwp t-tested t-open = refl
⊔-assoc t-pwp t-tested t-argued = refl
⊔-assoc t-pwp t-tested t-tested = refl
⊔-assoc t-pwp t-tested t-pwp = refl
⊔-assoc t-pwp t-tested t-proven = refl
⊔-assoc t-pwp t-pwp t-open = refl
⊔-assoc t-pwp t-pwp t-argued = refl
⊔-assoc t-pwp t-pwp t-tested = refl
⊔-assoc t-pwp t-pwp t-pwp = refl
⊔-assoc t-pwp t-pwp t-proven = refl
⊔-assoc t-pwp t-proven t-open = refl
⊔-assoc t-pwp t-proven t-argued = refl
⊔-assoc t-pwp t-proven t-tested = refl
⊔-assoc t-pwp t-proven t-pwp = refl
⊔-assoc t-pwp t-proven t-proven = refl
⊔-assoc t-proven t-open t-open = refl
⊔-assoc t-proven t-open t-argued = refl
⊔-assoc t-proven t-open t-tested = refl
⊔-assoc t-proven t-open t-pwp = refl
⊔-assoc t-proven t-open t-proven = refl
⊔-assoc t-proven t-argued t-open = refl
⊔-assoc t-proven t-argued t-argued = refl
⊔-assoc t-proven t-argued t-tested = refl
⊔-assoc t-proven t-argued t-pwp = refl
⊔-assoc t-proven t-argued t-proven = refl
⊔-assoc t-proven t-tested t-open = refl
⊔-assoc t-proven t-tested t-argued = refl
⊔-assoc t-proven t-tested t-tested = refl
⊔-assoc t-proven t-tested t-pwp = refl
⊔-assoc t-proven t-tested t-proven = refl
⊔-assoc t-proven t-pwp t-open = refl
⊔-assoc t-proven t-pwp t-argued = refl
⊔-assoc t-proven t-pwp t-tested = refl
⊔-assoc t-proven t-pwp t-pwp = refl
⊔-assoc t-proven t-pwp t-proven = refl
⊔-assoc t-proven t-proven t-open = refl
⊔-assoc t-proven t-proven t-argued = refl
⊔-assoc t-proven t-proven t-tested = refl
⊔-assoc t-proven t-proven t-pwp = refl
⊔-assoc t-proven t-proven t-proven = refl

------------------------------------------------------------------------
-- 2. Row 12. The fold of a list of attempts under one operation,
-- starting from open.

module Fold (_∙_ : Token → Token → Token) where

  fold : List Token → Token
  fold []       = t-open
  fold (a ∷ as) = a ∙ fold as

open Fold _⊔_ renaming (fold to status)

-- Rearrangement, generated by adjacent swaps.
infix 3 _↭_
data _↭_ : List Token → List Token → Set where
  done : ∀ {xs} → xs ↭ xs
  keep : ∀ a {xs ys} → xs ↭ ys → (a ∷ xs) ↭ (a ∷ ys)
  swap : ∀ a b {xs} → (a ∷ b ∷ xs) ↭ (b ∷ a ∷ xs)
  then : ∀ {xs ys zs} → xs ↭ ys → ys ↭ zs → xs ↭ zs

swap-head : ∀ a b xs → status (a ∷ b ∷ xs) ≡ status (b ∷ a ∷ xs)
swap-head a b xs =
  trans (sym (⊔-assoc a b (status xs)))
        (trans (cong (λ t → t ⊔ status xs) (⊔-comm a b))
               (⊔-assoc b a (status xs)))

-- The fold does not depend on order.
status-order : ∀ {xs ys} → xs ↭ ys → status xs ≡ status ys
status-order done            = refl
status-order (keep a p)      = cong (λ t → a ⊔ t) (status-order p)
status-order (swap a b {xs}) = swap-head a b xs
status-order (then p q)      = trans (status-order p) (status-order q)

-- The fold does not depend on repetition.
status-repeat : ∀ a xs → status (a ∷ a ∷ xs) ≡ status (a ∷ xs)
status-repeat a xs =
  trans (sym (⊔-assoc a a (status xs)))
        (cong (λ t → t ⊔ status xs) (⊔-idem a))

-- Two ledgers fold to the join of their folds.
status-++ : ∀ xs ys → status (xs ++ ys) ≡ status xs ⊔ status ys
status-++ []       ys = sym (⊔-open (status ys))
status-++ (a ∷ xs) ys =
  trans (cong (λ t → a ⊔ t) (status-++ xs ys))
        (sym (⊔-assoc a (status xs) (status ys)))

-- An instance: three attempts in two orders, one of them repeated.
example-order : status (t-argued ∷ t-pwp ∷ t-tested ∷ [])
              ≡ status (t-tested ∷ t-argued ∷ t-pwp ∷ t-argued ∷ [])
example-order = refl

example-value : status (t-argued ∷ t-pwp ∷ t-tested ∷ []) ≡ t-pwp
example-value = refl

------------------------------------------------------------------------
-- 3. A refutation. The row 12 falsifier fires for a fold that is not a
-- join: "the latest attempt wins" gives two statuses for two orders.

latest : Token → Token → Token
latest a b = a

module Latest = Fold latest

proven≢open : ¬ (t-proven ≡ t-open)
proven≢open ()

latest-depends-on-order :
  ¬ (∀ a b xs → Latest.fold (a ∷ b ∷ xs) ≡ Latest.fold (b ∷ a ∷ xs))
latest-depends-on-order h = proven≢open (h t-proven t-open [])
