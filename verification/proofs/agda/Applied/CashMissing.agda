{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- APP-2, the missing clause made exact.
--
-- `cash-identity` (Applied.Cash) says that both sides of the cash
-- identity are missing together. This module says when: the closing cash
-- of the last period is missing if and only if the previous balance is
-- missing, or a receipt or a payment of some period is missing
-- (`closing-missing`, `missing-closing`). Nothing else can make it
-- missing, and none of these can be absorbed.

module Applied.CashMissing where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat)
open import Applied.Cohort
open import Applied.Status using (sym; cong; subst)
open import Applied.Missing using (Any; _⊎_; inj₁; inj₂)
open import Applied.Cash using (Laws; trans; module Proofs)

-- A combined value is missing only when one of its two parts is.
zip-split : ∀ {A B C : Set} {f : A → B → C} (x : Val A) (y : Val B) →
  zipWith f x y ≡ missing → (x ≡ missing) ⊎ (y ≡ missing)
zip-split missing     y           _  = inj₁ refl
zip-split (given s a) missing     _  = inj₂ refl
zip-split (given s a) (given t b) ()

zip-missingʳ : ∀ {A B C : Set} {f : A → B → C} (x : Val A) → zipWith f x (missing {B}) ≡ missing
zip-missingʳ missing     = refl
zip-missingʳ (given s a) = refl

module MissingProofs (N : Number) (L : Laws N) where
  open Number N
  open Model N
  open Proofs N L

  module _ (i : Inputs) where
    open Run i

    -- A row that lacks a receipt or a payment.
    Lacks : Row → Set
    Lacks r = (Row.receipts r ≡ missing) ⊎ (Row.payments r ≡ missing)

    net-missing : ∀ rs → netSum i rs ≡ missing → Any Lacks rs
    net-missing []       ()
    net-missing (r ∷ rs) eq with zip-split (zipWith _-_ (Row.receipts r) (Row.payments r)) (netSum i rs) eq
    ... | inj₁ e = inj₁ (zip-split (Row.receipts r) (Row.payments r) e)
    ... | inj₂ e = inj₂ (net-missing rs e)

    missing-net : ∀ rs → Any Lacks rs → netSum i rs ≡ missing
    missing-net []       ()
    missing-net (r ∷ rs) (inj₁ (inj₁ e)) =
      subst (λ v → zipWith _+_ (zipWith _-_ v (Row.payments r)) (netSum i rs) ≡ missing) (sym e) refl
    missing-net (r ∷ rs) (inj₁ (inj₂ e)) =
      subst (λ v → zipWith _+_ (zipWith _-_ (Row.receipts r) v) (netSum i rs) ≡ missing) (sym e)
        (cong (λ w → zipWith _+_ w (netSum i rs)) (zip-missingʳ (Row.receipts r)))
    missing-net (r ∷ rs) (inj₂ a) =
      trans (cong (zipWith _+_ (zipWith _-_ (Row.receipts r) (Row.payments r))) (missing-net rs a))
            (zip-missingʳ (zipWith _-_ (Row.receipts r) (Row.payments r)))

    -- APP-2, missing, only if: a missing last closing names its cause.
    closing-missing : ∀ t n p → lastClosing i p (rowsFrom t n p) ≡ missing →
      (p ≡ missing) ⊎ Any Lacks (rowsFrom t n p)
    closing-missing t n p eq
      with zip-split p (netSum i (rowsFrom t n p)) (trans (sym (cash-identity i t n p)) eq)
    ... | inj₁ e = inj₁ e
    ... | inj₂ e = inj₂ (net-missing (rowsFrom t n p) e)

    -- APP-2, missing, if: each cause makes the last closing missing.
    missing-closing : ∀ t n p → (p ≡ missing) ⊎ Any Lacks (rowsFrom t n p) →
      lastClosing i p (rowsFrom t n p) ≡ missing
    missing-closing t n p (inj₁ e) =
      trans (cash-identity i t n p)
            (subst (λ v → zipWith _+_ v (netSum i (rowsFrom t n p)) ≡ missing) (sym e) refl)
    missing-closing t n p (inj₂ a) =
      trans (cash-identity i t n p)
     (trans (cong (zipWith _+_ p) (missing-net (rowsFrom t n p) a))
            (zip-missingʳ p))
