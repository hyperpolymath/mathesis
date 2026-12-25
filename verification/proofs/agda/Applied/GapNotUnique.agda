{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-3, a refutation: `Laws` does not make the funding gap unique.
--
-- Applied.Cash calls `Laws` the laws of an ordered abelian group, but the
-- record has no antisymmetry of ≤ᵇ. This module gives a number structure
-- that satisfies `Laws` (`Flat`: the two-element group with every pair
-- related) and proves two things about it:
--
--   * `laws-without-antisymmetry`: antisymmetry fails in `Flat`, so no
--     proof from `Laws` alone can derive it;
--   * `gap-not-unique`: in `Flat`, whenever the gap is given, the two
--     distinct amounts `true` and `false` are both least elements of the
--     non-negative amounts that meet every floor.
--
-- So "the" least funding gap of APP-3 is unique only up to the
-- equivalence a ≤ b ≤ a. Uniqueness up to equality needs antisymmetry
-- added to `Laws`; the integer instance of the worked examples has it.

module Applied.GapNotUnique where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Applied.Cohort
open import Applied.Status using (T; tt; ⊥; _×_)
open import Applied.Missing using (All; All-map)
open import Applied.Cash using (Laws; module Proofs)
open import Applied.Gap using (module GapProofs)

------------------------------------------------------------------------
-- The countermodel: Z/2 with the order that relates every pair

bxor : Bool → Bool → Bool
bxor false b     = b
bxor true  false = true
bxor true  true  = false

band : Bool → Bool → Bool
band true  b = b
band false _ = false

Flat : Number
Flat = record
  { R       = Bool
  ; 0#      = false
  ; _+_     = bxor
  ; _-_     = bxor
  ; _*_     = band
  ; _≤ᵇ_    = λ _ _ → true
  ; fromNat = λ _ → false
  }

private
  assoc : ∀ a b c → bxor (bxor a b) c ≡ bxor a (bxor b c)
  assoc false b     c     = refl
  assoc true  false c     = refl
  assoc true  true  false = refl
  assoc true  true  true  = refl

  comm : ∀ a b → bxor a b ≡ bxor b a
  comm false false = refl
  comm false true  = refl
  comm true  false = refl
  comm true  true  = refl

  idʳ : ∀ a → bxor a false ≡ a
  idʳ false = refl
  idʳ true  = refl

  invʳ : ∀ a → bxor a a ≡ false
  invʳ false = refl
  invʳ true  = refl

Flat-laws : Laws Flat
Flat-laws = record
  { neg         = λ a → a
  ; +-assoc     = assoc
  ; +-comm      = comm
  ; +-identityʳ = idʳ
  ; +-inverseʳ  = invʳ
  ; -‿def       = λ _ _ → refl
  ; ≤-refl      = λ _ → tt
  ; ≤-trans     = λ _ _ _ _ _ → tt
  ; ≤-total     = λ _ _ _ → tt
  ; ≤-+         = λ _ _ _ _ → tt
  }

------------------------------------------------------------------------
-- Antisymmetry does not follow from `Laws`

Antisym : Number → Set
Antisym N = ∀ (a b : Number.R N) → T (Number._≤ᵇ_ N a b) → T (Number._≤ᵇ_ N b a) → a ≡ b

true≢false : true ≡ false → ⊥
true≢false ()

laws-without-antisymmetry : Antisym Flat → ⊥
laws-without-antisymmetry h = true≢false (h true false tt tt)

------------------------------------------------------------------------
-- The gap is not unique in the countermodel

module Flatland where
  open Number Flat
  open Model Flat
  open Proofs Flat Flat-laws
  open GapProofs Flat Flat-laws

  module _ (i : Inputs) where
    open Inputs i
    open Run i

    -- g is a least element of the non-negative amounts that meet every
    -- floor: the statement of `gap-is-least` (Applied.Gap), named.
    Least : Nat → Nat → Val R → R → Set
    Least t n p g =
      T (0# ≤ᵇ g)
      × (All (Met i) (rowsFrom t n (map (λ x → x + g) p))
      × (∀ g′ → T (0# ≤ᵇ g′) → All (Met i) (rowsFrom t n (map (λ x → x + g′) p)) → T (g ≤ᵇ g′)))

    -- The gap of the model is one such element.
    gap-least-here : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g → Least t n p g
    gap-least-here t n p eq = gap-is-least i t n p eq

    -- So is every other amount.
    every-amount-least : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g → ∀ g′ → Least t n p g′
    every-amount-least t n p {u} {g} eq g′ =
      tt ,
      (meets-floor i t n p g′
         (All-map {P = λ r → Bounded i g (Row.shortfall r)} {Q = λ r → Bounded i g′ (Row.shortfall r)}
            (λ { (s , d , e , _) → s , d , e , tt })
            (rowsFrom t n p) (worst-bounds i (rowsFrom t n p) eq)) ,
       (λ _ _ _ → tt))

    -- Two distinct amounts are both least.
    gap-not-unique : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g →
      Least t n p true × (Least t n p false × (true ≡ false → ⊥))
    gap-not-unique t n p eq =
      every-amount-least t n p eq true , (every-amount-least t n p eq false , true≢false)
