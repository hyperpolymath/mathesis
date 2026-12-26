{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-1 meets APP-3: the cash verdict and the funding gap agree.
--
-- The model reports a cash verdict (APP-1) and a funding gap (APP-3) as
-- two separate outputs. This module proves that they cannot disagree:
--
--   * `cash-yes-gap`: when the gap is given, the cash verdict is "yes"
--     if and only if the gap is at most zero;
--   * `cash-yes-given`: a "yes" cash verdict shows that the gap is given
--     and at most zero.
--
-- With `gap-nonneg` (Applied.Gap) the gap is then both at most zero and
-- at least zero, and equal to zero when the order is antisymmetric
-- (Applied.GapUnique).

module Applied.GapVerdict where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Applied.Cohort
open import Applied.Status using (T; tt; _×_; sym; cong; subst)
open import Applied.Missing using (All; All-map)
import Applied.Missing as Mis
open import Applied.Cash using (Laws; trans; cong₂; module Proofs)
open import Applied.Gap using (module GapProofs)
open import Applied.GapExact using (module ExactProofs)

module VerdictProofs (N : Number) (L : Laws N) where
  open Number N
  open Laws L
  open Model N
  open Proofs N L
  open GapProofs N L
  open ExactProofs N L
  private module M = Mis.Proofs N

  -- Adding zero changes nothing.
  map-zero : ∀ (p : Val R) → map (λ x → x + 0#) p ≡ p
  map-zero missing     = refl
  map-zero (given s a) = cong (given s) (+-identityʳ a)

  module _ (i : Inputs) where
    open Inputs i
    open Run i

    -- The cash verdict over a list of rows is a known "yes".
    CashYes : List Row → Set
    CashYes rs = Σ Status (λ s → verdict Row.cashOk rs ≡ given s true)

    met-verdict : ∀ rs → All (Met i) rs → CashYes rs
    met-verdict []       _                 = definitional , refl
    met-verdict (r ∷ rs) ((s , eq) , rest) with met-verdict rs rest
    ... | s′ , eq′ = s ⊓ s′ , cong₂ _∧ᵏ_ eq eq′

    verdict-met : ∀ rs → CashYes rs → All (Met i) rs
    verdict-met rs (u , eq) =
      All-map {P = λ r → M.Yes u (Row.cashOk r)} {Q = Met i}
        (λ { (s , e , _) → s , e }) rs (M.verdict-yes i Row.cashOk rs eq)

    private
      yes→le : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g → CashYes (rowsFrom t n p) → T (g ≤ᵇ 0#)
      yes→le t n p eq y =
        gap-least i t n p 0# eq (≤-refl 0#)
          (subst (λ q → All (Met i) (rowsFrom t n q)) (sym (map-zero p)) (verdict-met (rowsFrom t n p) y))

    -- When the gap is given, the cash verdict is "yes" if and only if
    -- the gap is at most zero.
    cash-yes-gap : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g →
      (CashYes (rowsFrom t n p) → T (g ≤ᵇ 0#)) × (T (g ≤ᵇ 0#) → CashYes (rowsFrom t n p))
    cash-yes-gap t n p eq =
      yes→le t n p eq ,
      (λ le → met-verdict (rowsFrom t n p)
                (subst (λ q → All (Met i) (rowsFrom t n q)) (map-zero p) (gap-upward i t n p 0# eq le)))

    -- A "yes" cash verdict shows that the gap is given and at most zero.
    cash-yes-given : ∀ t n p → CashYes (rowsFrom t n p) →
      Σ Status (λ u → Σ R (λ g → (worst (rowsFrom t n p) ≡ given u g) × T (g ≤ᵇ 0#)))
    cash-yes-given t n p y
      with met-gives-gap i t n p 0#
             (subst (λ q → All (Met i) (rowsFrom t n q)) (sym (map-zero p)) (verdict-met (rowsFrom t n p) y))
    ... | u , g , eq = u , g , eq , yes→le t n p eq y
