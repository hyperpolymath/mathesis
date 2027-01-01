{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
--
-- A small linear logic (tensor, lollipop, of-course) read by counting tokens.
-- PROVEN: from one a you cannot derive !a, nor two a's.
-- This is textbook linear logic, not new. It is NOT the two generals theorem:
-- nothing here can lose a message.
module LinearCopy where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List
open import Agda.Builtin.Sigma
open import LostInTranslation using (⊥; ¬_; sym; trans; cong)

_×_ : Set → Set → Set
A × B = Σ A λ _ → B

data Form : Set where
  a        : Form
  _⊗_ _⊸_  : Form → Form → Form
  !_       : Form → Form

Ctx : Set
Ctx = List Form

data Bang : Ctx → Set where
  []  : Bang []
  _∷_ : ∀ A {Γ} → Bang Γ → Bang ((! A) ∷ Γ)

-- Split Γ Δ₁ Δ₂: Γ is an interleaving of Δ₁ and Δ₂ (this gives exchange).
data Split : Ctx → Ctx → Ctx → Set where
  []    : Split [] [] []
  left  : ∀ {A Γ Δ Θ} → Split Γ Δ Θ → Split (A ∷ Γ) (A ∷ Δ) Θ
  right : ∀ {A Γ Δ Θ} → Split Γ Δ Θ → Split (A ∷ Γ) Δ (A ∷ Θ)

infix 3 _⊢_
data _⊢_ : Ctx → Form → Set where
  ax    : ∀ {A} → (A ∷ []) ⊢ A
  cut   : ∀ {Γ Δ Θ A C} → Split Γ Δ Θ → Δ ⊢ A → (A ∷ Θ) ⊢ C → Γ ⊢ C
  ⊗R    : ∀ {Γ Δ Θ A B} → Split Γ Δ Θ → Δ ⊢ A → Θ ⊢ B → Γ ⊢ (A ⊗ B)
  ⊗L    : ∀ {Γ A B C} → (A ∷ B ∷ Γ) ⊢ C → ((A ⊗ B) ∷ Γ) ⊢ C
  ⊸R    : ∀ {Γ A B} → (A ∷ Γ) ⊢ B → Γ ⊢ (A ⊸ B)
  ⊸L    : ∀ {Γ Δ Θ A B C} → Split Γ Δ Θ → Δ ⊢ A → (B ∷ Θ) ⊢ C → ((A ⊸ B) ∷ Γ) ⊢ C
  !R    : ∀ {Γ A} → Bang Γ → Γ ⊢ A → Γ ⊢ (! A)
  derel : ∀ {Γ A C} → (A ∷ Γ) ⊢ C → ((! A) ∷ Γ) ⊢ C
  weak  : ∀ {Γ A C} → Γ ⊢ C → ((! A) ∷ Γ) ⊢ C
  contr : ∀ {Γ A C} → ((! A) ∷ (! A) ∷ Γ) ⊢ C → ((! A) ∷ Γ) ⊢ C

-- arithmetic
+0 : ∀ n → n + 0 ≡ n
+0 zero = refl
+0 (suc n) = cong suc (+0 n)
+s : ∀ m n → m + suc n ≡ suc (m + n)
+s zero n = refl
+s (suc m) n = cong suc (+s m n)
comm : ∀ m n → m + n ≡ n + m
comm zero n = sym (+0 n)
comm (suc m) n = trans (cong suc (comm m n)) (sym (+s n m))
assoc : ∀ m n k → (m + n) + k ≡ m + (n + k)
assoc zero n k = refl
assoc (suc m) n k = cong suc (assoc m n k)
swap : ∀ m n k → m + (n + k) ≡ n + (m + k)
swap m n k = trans (sym (assoc m n k)) (trans (cong (_+ k) (comm m n)) (assoc n m k))

subst : {P : Nat → Set} {x y : Nat} → x ≡ y → P x → P y
subst refl p = p

-- n ⊩ A: exactly n tokens make an A. An ! needs none at all.
_⊩_ : Nat → Form → Set
n ⊩ a       = n ≡ 1
n ⊩ (A ⊗ B) = Σ Nat λ i → Σ Nat λ j → (n ≡ i + j) × ((i ⊩ A) × (j ⊩ B))
n ⊩ (A ⊸ B) = ∀ m → m ⊩ A → (m + n) ⊩ B
n ⊩ (! A)   = (n ≡ 0) × (0 ⊩ A)

_⊩*_ : Nat → Ctx → Set
n ⊩* []      = n ≡ 0
n ⊩* (A ∷ Γ) = Σ Nat λ i → Σ Nat λ j → (n ≡ i + j) × ((i ⊩ A) × (j ⊩* Γ))

split : ∀ {Γ Δ Θ} → Split Γ Δ Θ → ∀ {n} → n ⊩* Γ →
        Σ Nat λ i → Σ Nat λ j → (n ≡ i + j) × ((i ⊩* Δ) × (j ⊩* Θ))
split [] refl = 0 , 0 , refl , refl , refl
split (left s) (i , j , refl , p , q) with split s q
... | k , l , refl , u , v = i + k , l , sym (assoc i k l) , (i , k , refl , p , u) , v
split (right s) (i , j , refl , p , q) with split s q
... | k , l , refl , u , v = k , i + l , swap i k l , u , (i , l , refl , p , v)

bang0 : ∀ {Γ} → Bang Γ → ∀ {n} → n ⊩* Γ → n ≡ 0
bang0 [] p = p
bang0 (A ∷ b) (i , j , refl , (refl , _) , q) = bang0 b q

sound : ∀ {Γ C} → Γ ⊢ C → ∀ {n} → n ⊩* Γ → n ⊩ C
sound {C = C} ax (i , j , refl , p , refl) = subst {λ x → x ⊩ C} (sym (+0 i)) p
sound (cut s d e) g with split s g
... | i , j , refl , p , q = sound e (i , j , refl , sound d p , q)
sound (⊗R s d e) g with split s g
... | i , j , refl , p , q = i , j , refl , sound d p , sound e q
sound (⊗L d) (_ , k , refl , (i , j , refl , p , q) , g) =
  sound d (i , j + k , assoc i j k , p , (j , k , refl , q , g))
sound (⊸R d) {n} g m p = sound d (m , n , refl , p , g)
sound {C = C} (⊸L s d e) (f , _ , refl , h , g) with split s g
... | i , j , refl , p , q =
  sound e (i + f , j , trans (swap f i j) (sym (assoc i f j)) , h i (sound d p) , q)
sound {C = ! A} (!R b d) {n} g with bang0 b g
... | refl = refl , sound d g
sound (derel d) (_ , j , refl , (refl , p) , g) = sound d (0 , j , refl , p , g)
sound (weak d) (_ , j , refl , (refl , p) , g) = sound d g
sound (contr d) (_ , j , refl , (refl , p) , g) =
  sound d (0 , j , refl , (refl , p) , (0 , j , refl , (refl , p) , g))

one : 1 ⊩* (a ∷ [])
one = 1 , 0 , refl , refl , refl

no-of-course : ¬ ((a ∷ []) ⊢ (! a))
no-of-course d with sound d one
... | () , _

no-copy : ¬ ((a ∷ []) ⊢ (a ⊗ a))
no-copy d with sound d one
... | _ , _ , () , refl , refl

-- Control: with the ! granted up front, copying is derivable.
granted : ((! a) ∷ []) ⊢ (a ⊗ a)
granted = contr (⊗R (left (right [])) (derel ax) (derel ax))
