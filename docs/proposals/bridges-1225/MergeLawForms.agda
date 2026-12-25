{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt.
--
-- Bridge candidate squeakwell-r3-r9-merge-laws (docs/atlas/claims/bridges.jsonl).
-- The record's note reads the relation as a refinement: one side states
-- the merge laws pointwise, the other as function equalities under funext.
--
-- This file proves the encoding lemma for that reading, for ANY binary
-- operation m on ANY type:
--
--   * function-equality form  ->  pointwise form      (no axiom)
--   * pointwise form  ->  function-equality form      (from funext, taken
--     as an explicit hypothesis, never postulated)
--
-- It does NOT prove the bridge. Neither EchoPartialSection.agda nor
-- formal/Recovery.v is in this checkout, so the two definitions of merge
-- and of guarded fill are not compared here, and the function-equality
-- shapes below are this sketch's reading, not the Rocq text.

module MergeLawForms where

open import Agda.Primitive using (Level; _⊔_; lsuc)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Bool using (Bool; true; false)

private
  variable
    ℓ ℓ′ : Level

-- Equal functions agree at every argument. No axiom.
happly : {A : Set ℓ} {B : A → Set ℓ′} {f g : (x : A) → B x}
       → f ≡ g → (x : A) → f x ≡ g x
happly refl x = refl

-- Function extensionality as a statement (a hypothesis where used).
Funext : (ℓ ℓ′ : Level) → Set (lsuc (ℓ ⊔ ℓ′))
Funext ℓ ℓ′ = {A : Set ℓ} {B : A → Set ℓ′} {f g : (x : A) → B x}
            → ((x : A) → f x ≡ g x) → f ≡ g

module Laws {A : Set ℓ} (m : A → A → A) where

  -- Pointwise forms.
  Comm-pt : Set ℓ
  Comm-pt = (a b : A) → m a b ≡ m b a

  Assoc-pt : Set ℓ
  Assoc-pt = (a b c : A) → m (m a b) c ≡ m a (m b c)

  Idem-pt : Set ℓ
  Idem-pt = (a : A) → m a a ≡ a

  -- Function-equality forms.
  Comm-fn : Set ℓ
  Comm-fn = (λ a b → m a b) ≡ (λ a b → m b a)

  Assoc-fn : Set ℓ
  Assoc-fn = (λ a b c → m (m a b) c) ≡ (λ a b c → m a (m b c))

  Idem-fn : Set ℓ
  Idem-fn = (λ a → m a a) ≡ (λ a → a)

  -- Function-equality form gives the pointwise form, with no axiom.
  comm-fn→pt : Comm-fn → Comm-pt
  comm-fn→pt e a b = happly (happly e a) b

  assoc-fn→pt : Assoc-fn → Assoc-pt
  assoc-fn→pt e a b c = happly (happly (happly e a) b) c

  idem-fn→pt : Idem-fn → Idem-pt
  idem-fn→pt e a = happly e a

  -- Pointwise form gives the function-equality form, given funext.
  module FromFunext (fe : Funext ℓ ℓ) where

    comm-pt→fn : Comm-pt → Comm-fn
    comm-pt→fn p = fe (λ a → fe (λ b → p a b))

    assoc-pt→fn : Assoc-pt → Assoc-fn
    assoc-pt→fn p = fe (λ a → fe (λ b → fe (λ c → p a b c)))

    idem-pt→fn : Idem-pt → Idem-fn
    idem-pt→fn p = fe (λ a → p a)

-- Non-vacuity: the pointwise laws are inhabited (boolean join).
or : Bool → Bool → Bool
or true  _ = true
or false b = b

open Laws or

or-comm : Comm-pt
or-comm true  true  = refl
or-comm true  false = refl
or-comm false true  = refl
or-comm false false = refl

or-assoc : Assoc-pt
or-assoc true  _ _ = refl
or-assoc false _ _ = refl

or-idem : Idem-pt
or-idem true  = refl
or-idem false = refl
