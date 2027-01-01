{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
--
-- Continues LostInTranslation.agda. Same limits: PROVEN about the model;
-- that the model fits a real conversation is ASSUMED; no novelty claimed.
--
--   L9   Two scripts: each side holds a part. The parts fit exactly when
--        they agree on what is shared, and the joint script is then unique.
--   L10  Fitting together is weaker than having the same script.
--   L11  Chinese whispers: what one honest hop merges, no later hop restores.
--   L12  A round trip is blind to additions. A second check, cover, sees them.
--        (Mathesis reports the same statement, F-2, from autoformal-fidelity.)
--   L13  A relayed report can never be typed as first-hand.
--
-- "Same meaning as a path" is, here, plain equality. A real homotopy reading
-- needs scripts with more than one way of being the same: DESIGNED, not done.
module WhispersAndScripts where

open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.List
open import Agda.Builtin.Sigma
open import LostInTranslation using (⊥; ¬_; sym; trans; cong; true≢false; no-decoder)

_×_ : Set → Set → Set
A × B = Σ A λ _ → B

------------------------------------------------------------------------
-- L9  A script has a part private to each side and a shared part.

module Scripts (Mine Shared Yours : Set) where
  record Script : Set where
    constructor script
    field mine : Mine
          shared : Shared
          yours : Yours
  open Script

  viewA : Script → Mine × Shared
  viewA g = mine g , shared g
  viewB : Script → Shared × Yours
  viewB g = shared g , yours g

  -- One joint script explains both parts.
  Fits : Mine × Shared → Shared × Yours → Set
  Fits a b = Σ Script λ g → (viewA g ≡ a) × (viewB g ≡ b)

  agree→fits : ∀ a b → snd a ≡ fst b → Fits a b
  agree→fits (m , s) (.s , y) refl = script m s y , refl , refl

  fits→agree : ∀ a b → Fits a b → snd a ≡ fst b
  fits→agree _ _ (g , refl , refl) = refl

  -- A clash on the shared part cannot be patched by any joint script.
  clash : ∀ a b → ¬ (snd a ≡ fst b) → ¬ (Fits a b)
  clash a b n f = n (fits→agree a b f)

  unique : ∀ g h → viewA g ≡ viewA h → viewB g ≡ viewB h → g ≡ h
  unique (script m s y) (script m′ s′ y′) p q = go (cong fst p) (cong snd p) (cong snd q)
    where
      go : m ≡ m′ → s ≡ s′ → y ≡ y′ → script m s y ≡ script m′ s′ y′
      go refl refl refl = refl

-- L10  Two different scripts whose parts still fit.
module Weaker where
  open Scripts Bool Bool Bool
  g h : Script
  g = script true true true
  h = script false true false

  different : ¬ (g ≡ h)
  different p = true≢false (cong Script.mine p)

  still-fit : Fits (viewA g) (viewB h)
  still-fit = agree→fits (viewA g) (viewB h) refl

------------------------------------------------------------------------
-- L11  Chinese whispers. Nobody lies; each hop is just some function.

module Whispers {Message : Set} where
  pass : List (Message → Message) → Message → Message
  pass []       m = m
  pass (h ∷ hs) m = pass hs (h m)

  merged-stays-merged : ∀ h hs {x y} → h x ≡ h y → pass (h ∷ hs) x ≡ pass (h ∷ hs) y
  merged-stays-merged h hs p = cong (pass hs) p

  no-recovery : ∀ h hs {x y} → h x ≡ h y → ¬ (x ≡ y) →
    ¬ (Σ (Message → Message) λ d → ∀ m → d (pass (h ∷ hs) m) ≡ m)
  no-recovery h hs p apart =
    no-decoder (pass (h ∷ hs)) (λ m → m) (merged-stays-merged h hs p) apart

  -- One relay who always says what it expected erases the source entirely.
  prior-wins : ∀ h hs → (∀ x y → h x ≡ h y) → ∀ x y → pass (h ∷ hs) x ≡ pass (h ∷ hs) y
  prior-wins h hs const x y = merged-stays-merged h hs (const x y)

------------------------------------------------------------------------
-- L12  A report carries the source and a flag: was anything added?

module Additions (Source : Set) where
  record Report : Set where
    constructor report
    field content : Source
          added   : Bool
  open Report

  plain embellished : Source → Report
  plain s       = report s false
  embellished s = report s true

  back : Report → Source
  back = content

  RoundTrip Covered : (Source → Report) → Set
  RoundTrip f = ∀ s → back (f s) ≡ s
  Covered f   = ∀ s → added (f s) ≡ false

  plain-round-trips : RoundTrip plain
  plain-round-trips _ = refl
  embellished-round-trips : RoundTrip embellished
  embellished-round-trips _ = refl

  -- No test on the round trip alone can tell the two apart.
  round-trip-blind : Source →
    ¬ (Σ (Source → Bool) λ test → ∀ r → test (back r) ≡ added r)
  round-trip-blind s = no-decoder back added {plain s} {embellished s} refl (λ ())

  cover-sees : Source → ¬ (Covered embellished)
  cover-sees s c = true≢false (c s)

  -- Both checks together pin the report down.
  faithful : ∀ f → RoundTrip f → Covered f → ∀ s → f s ≡ plain s
  faithful f rt cv s = go (f s) (rt s) (cv s)
    where
      go : ∀ r → content r ≡ s → added r ≡ false → r ≡ plain s
      go (report _ _) refl refl = refl

------------------------------------------------------------------------
-- L13  Depth: how many mouths the claim has been through.

module Hearsay (Fact : Set) where
  data Heard : Nat → Set where
    saw  : Fact → Heard zero
    told : ∀ {n} → Heard n → Heard (suc n)

  FirstHand : Nat → Set
  FirstHand n = n ≡ zero

  relayed-not-first-hand : ∀ {n} → Heard (suc n) → ¬ (FirstHand (suc n))
  relayed-not-first-hand _ ()

  origin : ∀ {n} → Heard n → Fact
  origin (saw f)  = f
  origin (told h) = origin h
