{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-3, the missing rung: the funding gap is itself non-negative.
--
-- Applied.Cash proves that the gap is sound (`gap-sound`) and that it is
-- below every non-negative amount that is sound (`gap-least`). "Least" in
-- the obligation needs one more fact: the gap belongs to the set that it
-- bounds from below, so it is itself non-negative (`gap-nonneg`).
-- `gap-is-least` then states the three facts as one: the gap is a least
-- element of the non-negative amounts that meet every floor.
--
-- Not proved here, and not provable from `Laws`: that the least element is
-- unique. `Laws` has no antisymmetry of ≤ᵇ, so it is a preordered abelian
-- group, and two amounts each below the other need not be equal.

module Applied.Gap where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Applied.Cohort
open import Applied.Status using (T; tt; _×_; sym; cong; subst; covers; zipWith-given)
open import Applied.Missing using (All)
open import Applied.Cash using (Laws; trans; cong₂; module Proofs)

module GapProofs (N : Number) (L : Laws N) where
  open Number N
  open Laws L
  open Model N
  open Proofs N L

  private
    valueOr : R → Val R → R
    valueOr d missing     = d
    valueOr _ (given _ x) = x

  module _ (i : Inputs) where
    open Inputs i
    open Run i

    -- The worst shortfall of any list of rows is non-negative: the fold
    -- starts at zero and only takes maxima.
    worst-nonneg : ∀ rs {u g} → worst rs ≡ given u g → T (0# ≤ᵇ g)
    worst-nonneg []       eq = subst (λ y → T (0# ≤ᵇ y)) (cong (valueOr 0#) eq) (≤-refl 0#)
    worst-nonneg (r ∷ rs) {u} {g} eq with zipWith-given {f = max} {x = Row.shortfall r} {y = worst rs} eq
    ... | covers s d eqd _ , covers w m eqm _ =
      ≤-trans 0# m g (worst-nonneg rs eqm) (subst (λ y → T (m ≤ᵇ y)) gval (max-right d m))
      where
      gval : max d m ≡ g
      gval = trans (cong (valueOr 0#) (sym (cong₂ (zipWith max) eqd eqm))) (cong (valueOr 0#) eq)

    -- APP-3, non-negative: the gap is itself a non-negative amount.
    gap-nonneg : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g → T (0# ≤ᵇ g)
    gap-nonneg t n p eq = worst-nonneg (rowsFrom t n p) eq

    -- APP-3 as one statement: the gap is non-negative, adding it meets
    -- every floor, and it is below every non-negative amount that does.
    gap-is-least : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g →
      T (0# ≤ᵇ g)
      × (All (Met i) (rowsFrom t n (map (λ x → x + g) p))
      × (∀ g′ → T (0# ≤ᵇ g′) → All (Met i) (rowsFrom t n (map (λ x → x + g′) p)) → T (g ≤ᵇ g′)))
    gap-is-least t n p eq =
      gap-nonneg t n p eq ,
      (gap-sound i t n p eq ,
       (λ g′ z ok → gap-least i t n p g′ eq z ok))
