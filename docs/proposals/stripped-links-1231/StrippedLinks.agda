{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell <j.d.a.jewell@open.ac.uk>
--
-- SKETCH, not a registered result. What does a record give away once the link
-- to its owner has been stripped? Statements are about pure functions on sets.
-- Nothing here is about timing, encryption or any real system.
module StrippedLinks where

open import Data.Bool.Base using (Bool; true; false; not)
open import Data.Empty using (⊥; ⊥-elim)
open import Data.List.Base using (List; []; _∷_; map)
open import Data.List.Membership.Propositional using (_∈_)
open import Data.List.Relation.Unary.Any using (here; there)
open import Data.Maybe.Base using (Maybe; just; nothing)
open import Data.Nat.Base using (ℕ; zero; suc)
open import Data.Product.Base using (Σ; _×_; _,_; proj₁; proj₂)
open import Relation.Binary.PropositionalEquality
open import Relation.Nullary using (¬_; Dec; yes; no)

-- S1. Every trace could have come from someone else.
Ambiguous : {A R : Set} → (A → R) → Set
Ambiguous {A} f = (x : A) → Σ A λ y → ¬ (x ≡ y) × (f x ≡ f y)

-- S2. Then no reader of the trace is right about both people it fits.
no-reader : {A R : Set} (f : A → R) → Ambiguous f → (read : R → A) (x : A) →
  Σ A λ y → (f x ≡ f y) × ¬ ((read (f x) ≡ x) × (read (f y) ≡ y))
no-reader f amb read x with amb x
... | y , x≢y , same =
  y , same , λ { (p , q) → x≢y (trans (sym p) (trans (cong read same) q)) }

-- S3. Working on the trace afterwards cannot undo this.
stays-ambiguous : {A R S : Set} (f : A → R) (g : R → S) →
  Ambiguous f → Ambiguous (λ x → g (f x))
stays-ambiguous f g amb x with amb x
... | y , x≢y , same = y , x≢y , cong g same

-- S4. Two releases can each be ambiguous and together point to one person.
Person : Set
Person = Bool × Bool

flip-differs : (b : Bool) → ¬ (b ≡ not b)
flip-differs true ()
flip-differs false ()

first-ambiguous : Ambiguous {Person} proj₁
first-ambiguous (a , b) = (a , not b) , (λ p → flip-differs b (cong proj₂ p)) , refl

second-ambiguous : Ambiguous {Person} proj₂
second-ambiguous (a , b) = (not a , b) , (λ p → flip-differs a (cong proj₁ p)) , refl

both : Person → Bool × Bool
both p = proj₁ p , proj₂ p

together-not-ambiguous : ¬ Ambiguous both
together-not-ambiguous amb with amb (true , true)
... | _ , differ , same = differ same

-- S5. Counting every candidate is not enough. The likely ones are what matter.
AmbiguousAmong : {A R : Set} → (A → Set) → (A → R) → Set
AmbiguousAmong {A} Likely f = (x : A) → Likely x →
  Σ A λ y → Likely y × ¬ (x ≡ y) × (f x ≡ f y)

same-trace : ℕ → Bool
same-trace _ = true

everyone-fits : Ambiguous same-trace
everyone-fits zero = 1 , (λ ()) , refl
everyone-fits (suc n) = 0 , (λ ()) , refl

only-one-is-likely : ¬ AmbiguousAmong (λ n → n ≡ 0) same-trace
only-one-is-likely amb with amb 0 refl
... | _ , y≡0 , differ , _ = differ (sym y≡0)

-- S6. A hash left behind can be guessed. If the secret is on the guesser's
--     list, and the hash separates that list, the guesser finds it.
module Guessing {S H : Set} (hash : S → H) (_≟_ : (a b : H) → Dec (a ≡ b)) where

  guess : List S → H → Maybe S
  guess [] h = nothing
  guess (c ∷ cs) h with hash c ≟ h
  ... | yes _ = just c
  ... | no _ = guess cs h

  guessed : (cs : List S) (s : S) → s ∈ cs →
    ((c : S) → c ∈ cs → hash c ≡ hash s → c ≡ s) →
    guess cs (hash s) ≡ just s
  guessed (c ∷ cs) s i apart with hash c ≟ hash s
  ... | yes p = cong just (apart c (here refl) p)
  guessed (c ∷ cs) .c (here refl) apart | no ¬p = ⊥-elim (¬p refl)
  guessed (c ∷ cs) s (there i) apart | no _ =
    guessed cs s i (λ d j → apart d (there j))

-- S7. A boundary that only lets the stripped form through.
--     At home a document may hold secrets. Outside, only their names can appear:
--     `Outside` has no place to put one.
module Boundary (Text Name Secret : Set) where

  data Home : Set where
    plain  : Text → Home
    secret : Name → Secret → Home

  data Outside : Set where
    plain : Text → Outside
    named : Name → Outside

  strip : Home → Outside
  strip (plain t) = plain t
  strip (secret n _) = named n

  fill : (Name → Secret) → Outside → Home
  fill _ (plain t) = plain t
  fill store (named n) = secret n (store n)

  strip-fill : (store : Name → Secret) (d : List Outside) →
    map strip (map (fill store) d) ≡ d
  strip-fill store [] = refl
  strip-fill store (plain t ∷ d) = cong (plain t ∷_) (strip-fill store d)
  strip-fill store (named n ∷ d) = cong (named n ∷_) (strip-fill store d)

  -- What crosses is the same whatever the secrets are.
  crosses-blind : (s₁ s₂ : Name → Secret) (d : List Outside) →
    map strip (map (fill s₁) d) ≡ map strip (map (fill s₂) d)
  crosses-blind s₁ s₂ d = trans (strip-fill s₁ d) (sym (strip-fill s₂ d))

  -- At home, where the store is, nothing is lost.
  comes-home : (store : Name → Secret) (d : List Outside) →
    map (fill store) (map strip (map (fill store) d)) ≡ map (fill store) d
  comes-home store d = cong (map (fill store)) (strip-fill store d)
