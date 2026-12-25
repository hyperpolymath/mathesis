{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-3, uniqueness for the integer instance: the integer order of the
-- worked examples is antisymmetric, so `gap-unique` (Applied.GapUnique)
-- applies and the funding gap of an integer run is the only least element.

module Applied.IntUnique where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Int using (Int; pos; negsuc)
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Applied.Cohort using (Val; given; module Model)
open import Applied.IntNumber using (intNumber; _≤ℤ_)
open import Applied.IntLaws using (leq; intLaws)
open import Applied.Status using (T; tt; cong)
open import Applied.GapUnique using (module UniqueProofs)

leq-antisym : ∀ a b → T (leq a b) → T (leq b a) → a ≡ b
leq-antisym zero    zero    _ _  = refl
leq-antisym zero    (suc b) _ ()
leq-antisym (suc a) zero    () _
leq-antisym (suc a) (suc b) p q  = cong suc (leq-antisym a b p q)

≤ℤ-antisym : ∀ i j → T (i ≤ℤ j) → T (j ≤ℤ i) → i ≡ j
≤ℤ-antisym (pos m)    (pos n)    p q  = cong pos (leq-antisym m n p q)
≤ℤ-antisym (pos m)    (negsuc n) () _
≤ℤ-antisym (negsuc m) (pos n)    _ ()
≤ℤ-antisym (negsuc m) (negsuc n) p q  = cong negsuc (leq-antisym m n q p)

open Model intNumber
open UniqueProofs intNumber intLaws

int-antisymmetric : Antisymmetric
int-antisymmetric = ≤ℤ-antisym

module _ (i : Inputs) where
  open Run i

  -- APP-3, unique, for integer runs: every least element is the gap.
  gap-unique-int : ∀ t n p {u g} g′ → worst (rowsFrom t n p) ≡ given u g →
    Least i t n p g′ → g ≡ g′
  gap-unique-int = gap-unique i int-antisymmetric
