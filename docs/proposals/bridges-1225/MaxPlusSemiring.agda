{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt.
--
-- Bridge candidate choreographic-maxplus-tropical
-- (docs/atlas/claims/bridges.jsonl).
--
-- Standard fact proved here: the max-plus algebra on the naturals with a
-- bottom element, in the shape the claims registry gives for MaxPlus
-- (resource-algebra M-1: ⊕ = max, ⊗ = +, 𝟘 = bot, 𝟙 = val 0), satisfies
-- the commutative semiring laws, is idempotent, and has 𝟘 ≢ 𝟙.
--
-- It does NOT prove the bridge. The MaxPlus rows of choreographic-types
-- and the Lean `instance : CommSemiring Tropical` of tropical-types are
-- not in this checkout; the carrier and operations below are restated
-- from the registry's one-line statement, not from either endpoint. The
-- law list is the usual commutative semiring signature, written out; it
-- is not copied from the Lean class.

module MaxPlusSemiring where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)

data ⊥ : Set where

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : {A B C : Set} (f : A → B → C) {x x′ : A} {y y′ : B}
      → x ≡ x′ → y ≡ y′ → f x y ≡ f x′ y′
cong₂ f refl refl = refl

-- Naturals.

max : Nat → Nat → Nat
max zero    n       = n
max (suc m) zero    = suc m
max (suc m) (suc n) = suc (max m n)

max-comm : (m n : Nat) → max m n ≡ max n m
max-comm zero    zero    = refl
max-comm zero    (suc n) = refl
max-comm (suc m) zero    = refl
max-comm (suc m) (suc n) = cong suc (max-comm m n)

max-assoc : (a b c : Nat) → max (max a b) c ≡ max a (max b c)
max-assoc zero    b       c       = refl
max-assoc (suc a) zero    c       = refl
max-assoc (suc a) (suc b) zero    = refl
max-assoc (suc a) (suc b) (suc c) = cong suc (max-assoc a b c)

max-idem : (a : Nat) → max a a ≡ a
max-idem zero    = refl
max-idem (suc a) = cong suc (max-idem a)

+-zero : (m : Nat) → m + zero ≡ m
+-zero zero    = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : (m n : Nat) → m + suc n ≡ suc (m + n)
+-suc zero    n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-comm : (m n : Nat) → m + n ≡ n + m
+-comm zero    n = sym (+-zero n)
+-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

+-assoc : (a b c : Nat) → (a + b) + c ≡ a + (b + c)
+-assoc zero    b c = refl
+-assoc (suc a) b c = cong suc (+-assoc a b c)

+-distrib-max : (a b c : Nat) → a + max b c ≡ max (a + b) (a + c)
+-distrib-max zero    b c = refl
+-distrib-max (suc a) b c = cong suc (+-distrib-max a b c)

-- The carrier and the four operations.

data MaxPlus : Set where
  bot : MaxPlus
  val : Nat → MaxPlus

infixl 6 _⊕_
infixl 7 _⊗_

_⊕_ : MaxPlus → MaxPlus → MaxPlus
bot   ⊕ y     = y
val m ⊕ bot   = val m
val m ⊕ val n = val (max m n)

_⊗_ : MaxPlus → MaxPlus → MaxPlus
bot   ⊗ _     = bot
val m ⊗ bot   = bot
val m ⊗ val n = val (m + n)

𝟘 : MaxPlus
𝟘 = bot

𝟙 : MaxPlus
𝟙 = val 0

-- Additive commutative monoid, idempotent.

⊕-assoc : (x y z : MaxPlus) → (x ⊕ y) ⊕ z ≡ x ⊕ (y ⊕ z)
⊕-assoc bot     y       z       = refl
⊕-assoc (val m) bot     z       = refl
⊕-assoc (val m) (val n) bot     = refl
⊕-assoc (val m) (val n) (val k) = cong val (max-assoc m n k)

⊕-comm : (x y : MaxPlus) → x ⊕ y ≡ y ⊕ x
⊕-comm bot     bot     = refl
⊕-comm bot     (val n) = refl
⊕-comm (val m) bot     = refl
⊕-comm (val m) (val n) = cong val (max-comm m n)

⊕-identityˡ : (x : MaxPlus) → 𝟘 ⊕ x ≡ x
⊕-identityˡ x = refl

⊕-identityʳ : (x : MaxPlus) → x ⊕ 𝟘 ≡ x
⊕-identityʳ bot     = refl
⊕-identityʳ (val m) = refl

⊕-idem : (x : MaxPlus) → x ⊕ x ≡ x
⊕-idem bot     = refl
⊕-idem (val m) = cong val (max-idem m)

-- Multiplicative commutative monoid.

⊗-assoc : (x y z : MaxPlus) → (x ⊗ y) ⊗ z ≡ x ⊗ (y ⊗ z)
⊗-assoc bot     y       z       = refl
⊗-assoc (val m) bot     z       = refl
⊗-assoc (val m) (val n) bot     = refl
⊗-assoc (val m) (val n) (val k) = cong val (+-assoc m n k)

⊗-comm : (x y : MaxPlus) → x ⊗ y ≡ y ⊗ x
⊗-comm bot     bot     = refl
⊗-comm bot     (val n) = refl
⊗-comm (val m) bot     = refl
⊗-comm (val m) (val n) = cong val (+-comm m n)

⊗-identityˡ : (x : MaxPlus) → 𝟙 ⊗ x ≡ x
⊗-identityˡ bot     = refl
⊗-identityˡ (val n) = refl

⊗-identityʳ : (x : MaxPlus) → x ⊗ 𝟙 ≡ x
⊗-identityʳ bot     = refl
⊗-identityʳ (val m) = cong val (+-zero m)

-- 𝟘 annihilates.

⊗-zeroˡ : (x : MaxPlus) → 𝟘 ⊗ x ≡ 𝟘
⊗-zeroˡ x = refl

⊗-zeroʳ : (x : MaxPlus) → x ⊗ 𝟘 ≡ 𝟘
⊗-zeroʳ bot     = refl
⊗-zeroʳ (val m) = refl

-- ⊗ distributes over ⊕ on both sides.

⊗-distribˡ : (a b c : MaxPlus) → a ⊗ (b ⊕ c) ≡ (a ⊗ b) ⊕ (a ⊗ c)
⊗-distribˡ bot     b       c       = refl
⊗-distribˡ (val m) bot     c       = refl
⊗-distribˡ (val m) (val n) bot     = refl
⊗-distribˡ (val m) (val n) (val k) = cong val (+-distrib-max m n k)

⊗-distribʳ : (a b c : MaxPlus) → (b ⊕ c) ⊗ a ≡ (b ⊗ a) ⊕ (c ⊗ a)
⊗-distribʳ a b c =
  trans (⊗-comm (b ⊕ c) a)
        (trans (⊗-distribˡ a b c)
               (cong₂ _⊕_ (⊗-comm a b) (⊗-comm a c)))

-- Not the one-point semiring.

𝟘≢𝟙 : 𝟘 ≡ 𝟙 → ⊥
𝟘≢𝟙 ()

-- The laws as one statement, and its inhabitant.

record IsCommSemiring {A : Set} (_+′_ _*′_ : A → A → A) (z o : A) : Set where
  field
    +-assoc′     : (x y w : A) → ((x +′ y) +′ w) ≡ (x +′ (y +′ w))
    +-comm′      : (x y : A) → (x +′ y) ≡ (y +′ x)
    +-identityˡ′ : (x : A) → (z +′ x) ≡ x
    *-assoc′     : (x y w : A) → ((x *′ y) *′ w) ≡ (x *′ (y *′ w))
    *-comm′      : (x y : A) → (x *′ y) ≡ (y *′ x)
    *-identityˡ′ : (x : A) → (o *′ x) ≡ x
    zeroˡ′       : (x : A) → (z *′ x) ≡ z
    distribˡ′    : (a b c : A) → (a *′ (b +′ c)) ≡ ((a *′ b) +′ (a *′ c))

MaxPlus-commSemiring : IsCommSemiring _⊕_ _⊗_ 𝟘 𝟙
MaxPlus-commSemiring = record
  { +-assoc′     = ⊕-assoc
  ; +-comm′      = ⊕-comm
  ; +-identityˡ′ = ⊕-identityˡ
  ; *-assoc′     = ⊗-assoc
  ; *-comm′      = ⊗-comm
  ; *-identityˡ′ = ⊗-identityˡ
  ; zeroˡ′       = ⊗-zeroˡ
  ; distribˡ′    = ⊗-distribˡ
  }
