{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-3, uniqueness: with antisymmetry, the funding gap is the only least
-- element.
--
-- Applied.GapNotUnique shows that `Laws` alone does not make the gap
-- unique. This module adds the one law that is missing, as a hypothesis
-- and not as a change to `Laws`: when ≤ᵇ is antisymmetric, any amount
-- that is non-negative, meets every floor and is below every such amount
-- equals the gap.

module Applied.GapUnique where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Applied.Cohort
open import Applied.Status using (T; tt; _×_)
open import Applied.Missing using (All)
open import Applied.Cash using (Laws; module Proofs)
open import Applied.Gap using (module GapProofs)

module UniqueProofs (N : Number) (L : Laws N) where
  open Number N
  open Laws L
  open Model N
  open Proofs N L
  open GapProofs N L

  Antisymmetric : Set
  Antisymmetric = ∀ a b → T (a ≤ᵇ b) → T (b ≤ᵇ a) → a ≡ b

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

    gap-least-element : ∀ t n p {u g} → worst (rowsFrom t n p) ≡ given u g → Least t n p g
    gap-least-element t n p eq = gap-is-least i t n p eq

    -- APP-3, unique: under antisymmetry, every least element is the gap.
    gap-unique : Antisymmetric → ∀ t n p {u g} g′ → worst (rowsFrom t n p) ≡ given u g →
      Least t n p g′ → g ≡ g′
    gap-unique anti t n p {u} {g} g′ eq (z′ , (ok′ , least′)) =
      anti g g′
        (gap-least i t n p g′ eq z′ ok′)
        (least′ g (gap-nonneg i t n p eq) (gap-sound i t n p eq))

    -- APP-3, unique up to the order: with no antisymmetry at all, every
    -- least element is equivalent to the gap, each at or below the other.
    -- This is all that `Laws` alone gives (Applied.GapNotUnique).
    gap-unique-up-to-order : ∀ t n p {u g} g′ → worst (rowsFrom t n p) ≡ given u g →
      Least t n p g′ → T (g ≤ᵇ g′) × T (g′ ≤ᵇ g)
    gap-unique-up-to-order t n p {u} {g} g′ eq (z′ , (ok′ , least′)) =
      gap-least i t n p g′ eq z′ ok′ ,
      least′ g (gap-nonneg i t n p eq) (gap-sound i t n p eq)
