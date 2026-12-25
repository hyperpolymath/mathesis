{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-3, the exact form: which amounts meet every floor.
--
-- Applied.Cash proves that the gap meets every floor and is below every
-- non-negative amount that does. This module closes the statement in
-- both directions and for both cases of the gap:
--
--   * `gap-upward`: every amount at or above the gap meets every floor,
--     so with `gap-least` the non-negative amounts that meet every floor
--     are exactly those at or above the gap (`gap-exact`);
--   * `gap-missing`: when the gap is missing, no amount meets every
--     floor, so some amount meets every floor exactly when the gap is
--     given (`met-gives-gap`, with `gap-sound` for the converse).
--
-- A missing gap is therefore never a hidden "no funding needed": it says
-- that no addition to the opening cash can be shown to meet the floors.

module Applied.GapExact where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc) renaming (_-_ to _∸_)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Applied.Cohort
open import Applied.Status using (T; tt; ⊥; _×_; subst)
open import Applied.Missing using (All; All-map)
open import Applied.Cash using (Laws; module Proofs)

data _⊎_ (A B : Set) : Set where
  inl : A → A ⊎ B
  inr : B → A ⊎ B

-- A combined value is missing only when one of its two parts is.
zip-missing : ∀ {A B C : Set} {f : A → B → C} (x : Val A) (y : Val B) →
  zipWith f x y ≡ missing → (x ≡ missing) ⊎ (y ≡ missing)
zip-missing missing     y           _  = inl refl
zip-missing (given s a) missing     _  = inr refl
zip-missing (given s a) (given t b) ()

-- A value is missing or given.
given-or-missing : ∀ {A : Set} (v : Val A) → (v ≡ missing → ⊥) → Σ Status (λ u → Σ A (λ a → v ≡ given u a))
given-or-missing missing     no = ⊥-elim (no refl)
  where
  ⊥-elim : ∀ {X : Set} → ⊥ → X
  ⊥-elim ()
given-or-missing (given u a) _  = u , a , refl

module ExactProofs (N : Number) (L : Laws N) where
  open Number N
  open Laws L
  open Model N
  open Proofs N L

  private
    -- A missing shortfall leaves the floor test missing, whatever is added.
    short-missing : ∀ (F C : Val R) g {s′} → zipWith _-_ F C ≡ missing →
      zipWith _≤ᵇ_ F (map (λ x → x + g) C) ≡ given s′ true → ⊥
    short-missing missing      C            g _  ()
    short-missing (given sf f) missing      g _  ()
    short-missing (given sf f) (given sc c) g () _

  module _ (i : Inputs) where
    open Inputs i
    open Run i

    -- APP-3, upward: every amount at or above the gap meets every floor.
    gap-upward : ∀ t n p {u g} g′ → worst (rowsFrom t n p) ≡ given u g → T (g ≤ᵇ g′) →
      All (Met i) (rowsFrom t n (map (λ x → x + g′) p))
    gap-upward t n p {u} {g} g′ eq le =
      meets-floor i t n p g′
        (All-map {P = λ r → Bounded i g (Row.shortfall r)} {Q = λ r → Bounded i g′ (Row.shortfall r)}
           (λ { (s , d , e , b) → s , d , e , ≤-trans d g g′ b le })
           (rowsFrom t n p) (worst-bounds i (rowsFrom t n p) eq))

    -- APP-3, exact: a non-negative amount meets every floor if and only
    -- if it is at or above the gap.
    gap-exact : ∀ t n p {u g} g′ → worst (rowsFrom t n p) ≡ given u g → T (0# ≤ᵇ g′) →
      (All (Met i) (rowsFrom t n (map (λ x → x + g′) p)) → T (g ≤ᵇ g′))
      × (T (g ≤ᵇ g′) → All (Met i) (rowsFrom t n (map (λ x → x + g′) p)))
    gap-exact t n p g′ eq z =
      (λ ok → gap-least i t n p g′ eq z ok) , (λ le → gap-upward t n p g′ eq le)

    -- APP-3, missing: when the gap is missing, no amount meets every floor.
    gap-missing : ∀ t n p g′ → worst (rowsFrom t n p) ≡ missing →
      All (Met i) (rowsFrom t n (map (λ x → x + g′) p)) → ⊥
    gap-missing t zero    p g′ () _
    gap-missing t (suc n) p g′ eq ((s′ , ok) , rest)
      with zip-missing (Row.shortfall (rowAt t p)) (worst (rowsFrom (suc t) n (Row.closing (rowAt t p)))) eq
    ... | inl e = short-missing (scaled (at (t ∸ 1) floor)) (Row.closing (rowAt t p)) g′ e
                    (subst (λ c → zipWith _≤ᵇ_ (scaled (at (t ∸ 1) floor)) c ≡ given s′ true) (shifted-closing i t p g′) ok)
    ... | inr e = gap-missing (suc t) n (Row.closing (rowAt t p)) g′ e
                    (subst (λ q → All (Met i) (rowsFrom (suc t) n q)) (shifted-closing i t p g′) rest)

    -- So an amount that meets every floor shows that the gap is given.
    met-gives-gap : ∀ t n p g′ → All (Met i) (rowsFrom t n (map (λ x → x + g′) p)) →
      Σ Status (λ u → Σ R (λ g → worst (rowsFrom t n p) ≡ given u g))
    met-gives-gap t n p g′ ok =
      given-or-missing (worst (rowsFrom t n p)) (λ e → gap-missing t n p g′ e ok)
