{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
--
-- What this models: a person asks, a system reads and replies. It is a model
-- of the behaviour seen in one conversation (31 Dec 2026). That the real
-- system fits the model is ASSUMED. Everything stated below is PROVEN about
-- the model. No claim of novelty.
--
-- Ladder
--   L0  A map that merges two things has no decoder.
--   L1  An unseen thing gives silence; silence cannot deny existence.
--   L2  A report type in which a false denial cannot be written.
--   L3  Relaying "found / not found" without its scope loses the difference.
--   L4  Classic two generals: the last delivered message never matters.
--   L5  Misread generals: perfect delivery, and more talk never helps.
--   L6  Escape: one test that the reader reads differently is enough.
--   L7  "On it" confirms nothing; a faithful read-back exposes a misreading.
--   L8  Inverse problem: only one set of faults explains the observation.
module LostInTranslation where

open import Agda.Builtin.Equality
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.List
open import Agda.Builtin.Sigma

data ⊥ : Set where
data _⊎_ (A B : Set) : Set where
  inl : A → A ⊎ B
  inr : B → A ⊎ B

¬_ : Set → Set
¬ A = A → ⊥

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl
trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q
cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl
true≢false : ¬ (true ≡ false)
true≢false ()

_∧_ : Bool → Bool → Bool
true  ∧ b = b
false ∧ _ = false
_∨_ : Bool → Bool → Bool
true  ∨ _ = true
false ∨ b = b
not : Bool → Bool
not true  = false
not false = true

------------------------------------------------------------------------
-- L0  If f merges x and y, no d recovers a property g that separates them.

no-decoder : {A B G : Set} (f : A → B) (g : A → G) {x y : A} →
             f x ≡ f y → ¬ (g x ≡ g y) →
             ¬ (Σ (B → G) λ d → ∀ a → d (f a) ≡ g a)
no-decoder f g {x} {y} same apart (d , ok) =
  apart (trans (sym (ok x)) (trans (cong d same) (ok y)))

------------------------------------------------------------------------
-- L1  Search under a limited scope.

module Search (Chat : Set) where
  World Scope : Set
  World = Chat → Bool        -- which chats exist
  Scope = Chat → Bool        -- which chats the search can reach

  search : Scope → World → Chat → Bool
  search s w c = s c ∧ w c

  found-is-real : ∀ s w c → search s w c ≡ true → w c ≡ true
  found-is-real s w c p with s c
  found-is-real s w c p  | true = p
  found-is-real s w c () | false

  silent-when-blind : ∀ s w c → s c ≡ false → search s w c ≡ false
  silent-when-blind s w c p = cong (λ b → b ∧ w c) p

  -- No rule, however clever, turns the result into the truth.
  silence-cannot-deny : ∀ s c → s c ≡ false →
    ¬ (Σ (Bool → Bool) λ d → ∀ w → d (search s w c) ≡ w c)
  silence-cannot-deny s c blind =
    no-decoder (λ w → search s w c) (λ w → w c) {λ _ → true} {λ _ → false}
      (trans (silent-when-blind s (λ _ → true) c blind)
             (sym (silent-when-blind s (λ _ → false) c blind)))
      true≢false

  -- L2  "absent" demands proof that the search could have seen it.
  data Report (s : Scope) (w : World) (c : Chat) : Set where
    found        : w c ≡ true  → Report s w c
    absent       : s c ≡ true  → w c ≡ false → Report s w c
    cannot-reach : s c ≡ false → Report s w c

  private
    look : ∀ s w c (a b : Bool) → s c ≡ a → w c ≡ b → Report s w c
    look s w c false _     p _ = cannot-reach p
    look s w c true  true  _ q = found q
    look s w c true  false p q = absent p q

  honest : ∀ s w c → Report s w c        -- an honest report always exists
  honest s w c = look s w c (s c) (w c) refl refl

  denies : ∀ {s w c} → Report s w c → Bool
  denies (found _)        = false
  denies (absent _ _)     = true
  denies (cannot-reach _) = false

  no-false-denial : ∀ {s w c} (r : Report s w c) → w c ≡ true → denies r ≡ false
  no-false-denial (found _)        _ = refl
  no-false-denial (absent _ no)    yes with trans (sym yes) no
  ... | ()
  no-false-denial (cannot-reach _) _ = refl

------------------------------------------------------------------------
-- L3  Relay between two parts of the system.

data Verdict : Set where
  Found Absent CannotReach : Verdict

relay : Verdict → Bool                   -- passes on only "found?"
relay Found       = true
relay Absent      = false
relay CannotReach = false

relay-loses-scope : ¬ (Σ (Bool → Verdict) λ d → ∀ v → d (relay v) ≡ v)
relay-loses-scope = no-decoder relay (λ v → v) {Absent} {CannotReach} refl (λ ())

------------------------------------------------------------------------
-- L4  Classic two generals. k messages arrive, alternating, first to B.
-- Each general's view is the number of messages received.

viewA viewB : Nat → Nat
viewA zero    = zero
viewA (suc k) = viewB k
viewB zero    = zero
viewB (suc k) = suc (viewA k)

one-general-unaware : ∀ k → (viewA (suc k) ≡ viewA k) ⊎ (viewB (suc k) ≡ viewB k)
one-general-unaware zero = inl refl
one-general-unaware (suc k) with one-general-unaware k
... | inl p = inr (cong suc p)
... | inr p = inl p

module Classic (decA decB : Nat → Bool)
               (agree : ∀ k → decA (viewA k) ≡ decB (viewB k)) where
  step : ∀ k → decA (viewA (suc k)) ≡ decA (viewA k)
  step k with one-general-unaware k
  ... | inl p = cong decA p
  ... | inr p = trans (agree (suc k)) (trans (cong decB p) (sym (agree k)))

  as-if-nothing-arrived : ∀ k → decA (viewA k) ≡ decA (viewA zero)
  as-if-nothing-arrived zero    = refl
  as-if-nothing-arrived (suc k) = trans (step k) (as-if-nothing-arrived k)

------------------------------------------------------------------------
-- L5  Misread generals. Every message arrives, in order, unaltered.
-- `read` is how the reader takes an utterance; it may merge meanings.
-- The speaker may adapt each utterance to all the replies so far.

module Misread {Intent Utterance Reading Reply : Set}
               (read  : Utterance → Reading)
               (say   : Intent → List Reply → Utterance)
               (reply : List Reading → Reply) where

  replies : List Reading → List Reply
  replies []       = []
  replies (r ∷ rs) = reply (r ∷ rs) ∷ replies rs

  heard : Intent → Nat → List Reading
  heard i zero    = []
  heard i (suc n) = read (say i (replies (heard i n))) ∷ heard i n

  Merged : Intent → Intent → Set
  Merged i j = ∀ h → read (say i h) ≡ read (say j h)

  talk-never-helps : ∀ {i j} → Merged i j → ∀ n → heard i n ≡ heard j n
  talk-never-helps m zero = refl
  talk-never-helps {i} {j} m (suc n) =
    trans (cong (λ hs → read (say i (replies hs)) ∷ hs) (talk-never-helps m n))
          (cong (λ r → r ∷ heard j n) (m (replies (heard j n))))

  no-act-serves-both : ∀ {i j} → Merged i j → ¬ (i ≡ j) → ∀ n →
    ¬ (Σ (List Reading → Intent) λ act → ∀ k → act (heard k n) ≡ k)
  no-act-serves-both m i≢j n =
    no-decoder (λ k → heard k n) (λ k → k) (talk-never-helps m n) i≢j

------------------------------------------------------------------------
-- L6, L7 need equality tests.

data Dec (A : Set) : Set where
  yes : A → Dec A
  no  : ¬ A → Dec A

holds : {A : Set} → Dec A → Bool
holds (yes _) = true
holds (no _)  = false

holds-yes : {A : Set} (d : Dec A) → A → holds d ≡ true
holds-yes (yes _) _ = refl
holds-yes (no n)  a with n a
... | ()
holds-no : {A : Set} (d : Dec A) → ¬ A → holds d ≡ false
holds-no (no _)  _ = refl
holds-no (yes a) n with n a
... | ()
holds-true : {A : Set} (d : Dec A) → holds d ≡ true → A
holds-true (yes a) _  = a
holds-true (no _)  ()

-- L6  Two intents, one shared test (a worked example, a run, a picture).
escape : {Reading : Set} (_≟_ : (x y : Reading) → Dec (x ≡ y)) →
         (test : Bool → Reading) → ¬ (test true ≡ test false) →
         Σ (Reading → Bool) λ act → ∀ i → act (test i) ≡ i
escape _≟_ test apart = act , ok
  where
    act = λ r → holds (r ≟ test true)
    ok : ∀ i → act (test i) ≡ i
    ok true  = holds-yes (test true ≟ test true) refl
    ok false = holds-no (test false ≟ test true) (λ p → apart (sym p))

-- L7  Acknowledgements.
module Ack {Reading Reply : Set} (ack : Reading → Reply) where

  empty-ack-hides : (∀ r r′ → ack r ≡ ack r′) → ∀ right wrong →
    ¬ (Σ (Reply → Bool) λ chk → Σ (chk (ack right) ≡ true) λ _ → chk (ack wrong) ≡ false)
  empty-ack-hides const right wrong (chk , good , bad) =
    true≢false (trans (sym good) (trans (cong chk (const right wrong)) bad))

  -- If distinct readings give distinct replies, a passed check is proof.
  read-back-works : (_≟_ : (x y : Reply) → Dec (x ≡ y)) →
    (∀ {r r′} → ack r ≡ ack r′ → r ≡ r′) → ∀ right →
    Σ (Reply → Bool) λ chk →
      Σ (chk (ack right) ≡ true) λ _ → ∀ r → chk (ack r) ≡ true → r ≡ right
  read-back-works _≟_ inj right =
    (λ a → holds (a ≟ ack right)) ,
    (holds-yes (ack right ≟ ack right) refl) ,
    (λ r p → inj (holds-true (ack r ≟ ack right) p))

------------------------------------------------------------------------
-- L8  Inverse problem: from what was observed back to the faults.

record Faults : Set where
  constructor faults
  field lost merged empty-ack : Bool
open Faults

record Observation : Set where
  constructor observed
  field arrived acknowledged understood speaker-warned : Bool

-- A lost message gets no reply, so the speaker is warned by the silence.
-- A misreading warns the speaker only if the reply shows the reading.
outcome : Faults → Observation
outcome f = observed
  (not (lost f))
  (not (lost f))
  (not (lost f) ∧ not (merged f))
  (lost f ∨ (merged f ∧ not (empty-ack f)))

today : Observation
today = observed true true false false

explains-today : outcome (faults false true true) ≡ today
explains-today = refl

only-explanation : ∀ f → outcome f ≡ today → f ≡ faults false true true
only-explanation (faults true  _     _    ) ()
only-explanation (faults false false _    ) ()
only-explanation (faults false true  false) ()
only-explanation (faults false true  true ) _ = refl

not-the-classic-problem : ∀ f → merged f ≡ false → ¬ (outcome f ≡ today)
not-the-classic-problem f p q with trans (sym p) (cong merged (only-explanation f q))
... | ()
