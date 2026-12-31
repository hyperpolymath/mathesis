{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell <j.d.a.jewell@open.ac.uk>
--
-- SKETCH, not a registered result. What does an approval cover after an edit?
module Approval where

open import Data.Bool.Base using (Bool; true; false)
open import Data.List.Base using (List; []; _∷_; map)
open import Data.Product.Base using (Σ; _×_; _,_; proj₁; proj₂)
open import Relation.Binary.PropositionalEquality
open import Relation.Nullary using (¬_)

-- A clause is a heading and a body.
Clause : Set → Set → Set
Clause Heading Body = Heading × Body

headings : {H B : Set} → List (Clause H B) → List H
headings = map proj₁

-- A1. A checklist of headings can pass although a body has changed.
before after : List (Clause Bool Bool)
before = (true , true) ∷ []
after  = (true , false) ∷ []

checklist-passes : headings before ≡ headings after
checklist-passes = refl

yet-changed : ¬ (before ≡ after)
yet-changed ()

-- A2. So a rule that carries approval over whenever the headings match
--     approves a text that nobody approved.
CarriesByHeading : Set₁
CarriesByHeading = (Approved : List (Clause Bool Bool) → Set) →
  ∀ {c d} → headings c ≡ headings d → Approved c → Approved d

heading-rule-fails : ¬ CarriesByHeading
heading-rule-fails carry = yet-changed (sym (carry (λ d → d ≡ before)
  {before} {after} checklist-passes refl))

-- A3. Approval of the exact text carries to that text and is always safe.
carries-by-text : {C : Set} (Approved : C → Set) {c d : C} →
  c ≡ d → Approved c → Approved d
carries-by-text Approved = subst Approved

-- A4. A fingerprint may stand in for the text only if no two texts share it.
carries-by-print : {C P : Set} (print : C → P) →
  (∀ {c d} → print c ≡ print d → c ≡ d) →
  (Approved : C → Set) {c d : C} → print c ≡ print d → Approved c → Approved d
carries-by-print print apart Approved same = subst Approved (apart same)
