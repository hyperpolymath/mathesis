{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- The token lattice: the five status tokens of PROOF-POLICY §5 as a chain,
-- with the weakest-step meet and the fold join.  This is statement S-1 of
-- docs/proposals/mathesis-research-programme.adoc, and the theory of rows
-- 2 and 12 of the ECHIDNA proof-route ladder (ruling D-10).
--
-- Order, weakest first: open′ (`open`), argued, tested (`tested-only`), postulated
-- (`proven-with-postulates`), proven.  The order is provisional on
-- experiment X-PF1; this module proves the laws for the chain as ruled on
-- 2026-11-10 and says nothing about whether the chain is the right order.
--
-- What is proved.
--   Row 2:  the meet (sequence, weakest step) and the join (alternatives)
--           are lawful: each is commutative, associative and idempotent,
--           they absorb each other, the meet distributes over the join
--           (the dioid law), `proven` is the unit of the meet, `open` is
--           the unit of the join and annihilates the meet, and the meet is
--           monotone.  The falsifier `meet proven argued ≡ proven` is
--           refuted (`falsifier-row2`).
--   Row 12: the status fold over a list of attempts is the join; it is a
--           homomorphism from append, and it gives the same status for
--           any permutation and any repetition of the attempts.
--   Row 7 (one direction only): a weakest step never raises a level
--           (`meet-lower`).
--   S-1:    the map `grade` into a LOCAL copy of the MinMax carrier
--           (`fin n | inf`, alternatives = minimum, sequence = maximum) is
--           injective and strict: it preserves both operations and both
--           units.
--
-- What is NOT proved here.  The kernel's own `ResourceAlgebra`, `Hom` and
-- `MinMax` live in another repository and are not imported: this module
-- restates the MinMax carrier and operations.  That the restatement
-- matches the kernel's definitions is not checked by this file.
--
-- The import cone is this file and Agda.Builtin.Nat.

module TokenLattice where

open import Agda.Builtin.Nat using (Nat; zero; suc)

infix 4 _≡_
data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

data ⊥ : Set where

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

data Token : Set where
  open′ argued tested postulated proven : Token

infixl 7 _⊓_
infixl 6 _⊔_

-- Sequence: the weakest step.
_⊓_ : Token → Token → Token
open′ ⊓ open′ = open′
open′ ⊓ argued = open′
open′ ⊓ tested = open′
open′ ⊓ postulated = open′
open′ ⊓ proven = open′
argued ⊓ open′ = open′
argued ⊓ argued = argued
argued ⊓ tested = argued
argued ⊓ postulated = argued
argued ⊓ proven = argued
tested ⊓ open′ = open′
tested ⊓ argued = argued
tested ⊓ tested = tested
tested ⊓ postulated = tested
tested ⊓ proven = tested
postulated ⊓ open′ = open′
postulated ⊓ argued = argued
postulated ⊓ tested = tested
postulated ⊓ postulated = postulated
postulated ⊓ proven = postulated
proven ⊓ open′ = open′
proven ⊓ argued = argued
proven ⊓ tested = tested
proven ⊓ postulated = postulated
proven ⊓ proven = proven

-- Alternatives: the best attempt.
_⊔_ : Token → Token → Token
open′ ⊔ open′ = open′
open′ ⊔ argued = argued
open′ ⊔ tested = tested
open′ ⊔ postulated = postulated
open′ ⊔ proven = proven
argued ⊔ open′ = argued
argued ⊔ argued = argued
argued ⊔ tested = tested
argued ⊔ postulated = postulated
argued ⊔ proven = proven
tested ⊔ open′ = tested
tested ⊔ argued = tested
tested ⊔ tested = tested
tested ⊔ postulated = postulated
tested ⊔ proven = proven
postulated ⊔ open′ = postulated
postulated ⊔ argued = postulated
postulated ⊔ tested = postulated
postulated ⊔ postulated = postulated
postulated ⊔ proven = proven
proven ⊔ open′ = proven
proven ⊔ argued = proven
proven ⊔ tested = proven
proven ⊔ postulated = proven
proven ⊔ proven = proven

------------------------------------------------------------------------
-- Row 2: the meet and the join are lawful

⊓-comm : ∀ a b → a ⊓ b ≡ b ⊓ a
⊓-comm open′ open′ = refl
⊓-comm open′ argued = refl
⊓-comm open′ tested = refl
⊓-comm open′ postulated = refl
⊓-comm open′ proven = refl
⊓-comm argued open′ = refl
⊓-comm argued argued = refl
⊓-comm argued tested = refl
⊓-comm argued postulated = refl
⊓-comm argued proven = refl
⊓-comm tested open′ = refl
⊓-comm tested argued = refl
⊓-comm tested tested = refl
⊓-comm tested postulated = refl
⊓-comm tested proven = refl
⊓-comm postulated open′ = refl
⊓-comm postulated argued = refl
⊓-comm postulated tested = refl
⊓-comm postulated postulated = refl
⊓-comm postulated proven = refl
⊓-comm proven open′ = refl
⊓-comm proven argued = refl
⊓-comm proven tested = refl
⊓-comm proven postulated = refl
⊓-comm proven proven = refl

⊓-assoc : ∀ a b c → (a ⊓ b) ⊓ c ≡ a ⊓ (b ⊓ c)
⊓-assoc open′ open′ open′ = refl
⊓-assoc open′ open′ argued = refl
⊓-assoc open′ open′ tested = refl
⊓-assoc open′ open′ postulated = refl
⊓-assoc open′ open′ proven = refl
⊓-assoc open′ argued open′ = refl
⊓-assoc open′ argued argued = refl
⊓-assoc open′ argued tested = refl
⊓-assoc open′ argued postulated = refl
⊓-assoc open′ argued proven = refl
⊓-assoc open′ tested open′ = refl
⊓-assoc open′ tested argued = refl
⊓-assoc open′ tested tested = refl
⊓-assoc open′ tested postulated = refl
⊓-assoc open′ tested proven = refl
⊓-assoc open′ postulated open′ = refl
⊓-assoc open′ postulated argued = refl
⊓-assoc open′ postulated tested = refl
⊓-assoc open′ postulated postulated = refl
⊓-assoc open′ postulated proven = refl
⊓-assoc open′ proven open′ = refl
⊓-assoc open′ proven argued = refl
⊓-assoc open′ proven tested = refl
⊓-assoc open′ proven postulated = refl
⊓-assoc open′ proven proven = refl
⊓-assoc argued open′ open′ = refl
⊓-assoc argued open′ argued = refl
⊓-assoc argued open′ tested = refl
⊓-assoc argued open′ postulated = refl
⊓-assoc argued open′ proven = refl
⊓-assoc argued argued open′ = refl
⊓-assoc argued argued argued = refl
⊓-assoc argued argued tested = refl
⊓-assoc argued argued postulated = refl
⊓-assoc argued argued proven = refl
⊓-assoc argued tested open′ = refl
⊓-assoc argued tested argued = refl
⊓-assoc argued tested tested = refl
⊓-assoc argued tested postulated = refl
⊓-assoc argued tested proven = refl
⊓-assoc argued postulated open′ = refl
⊓-assoc argued postulated argued = refl
⊓-assoc argued postulated tested = refl
⊓-assoc argued postulated postulated = refl
⊓-assoc argued postulated proven = refl
⊓-assoc argued proven open′ = refl
⊓-assoc argued proven argued = refl
⊓-assoc argued proven tested = refl
⊓-assoc argued proven postulated = refl
⊓-assoc argued proven proven = refl
⊓-assoc tested open′ open′ = refl
⊓-assoc tested open′ argued = refl
⊓-assoc tested open′ tested = refl
⊓-assoc tested open′ postulated = refl
⊓-assoc tested open′ proven = refl
⊓-assoc tested argued open′ = refl
⊓-assoc tested argued argued = refl
⊓-assoc tested argued tested = refl
⊓-assoc tested argued postulated = refl
⊓-assoc tested argued proven = refl
⊓-assoc tested tested open′ = refl
⊓-assoc tested tested argued = refl
⊓-assoc tested tested tested = refl
⊓-assoc tested tested postulated = refl
⊓-assoc tested tested proven = refl
⊓-assoc tested postulated open′ = refl
⊓-assoc tested postulated argued = refl
⊓-assoc tested postulated tested = refl
⊓-assoc tested postulated postulated = refl
⊓-assoc tested postulated proven = refl
⊓-assoc tested proven open′ = refl
⊓-assoc tested proven argued = refl
⊓-assoc tested proven tested = refl
⊓-assoc tested proven postulated = refl
⊓-assoc tested proven proven = refl
⊓-assoc postulated open′ open′ = refl
⊓-assoc postulated open′ argued = refl
⊓-assoc postulated open′ tested = refl
⊓-assoc postulated open′ postulated = refl
⊓-assoc postulated open′ proven = refl
⊓-assoc postulated argued open′ = refl
⊓-assoc postulated argued argued = refl
⊓-assoc postulated argued tested = refl
⊓-assoc postulated argued postulated = refl
⊓-assoc postulated argued proven = refl
⊓-assoc postulated tested open′ = refl
⊓-assoc postulated tested argued = refl
⊓-assoc postulated tested tested = refl
⊓-assoc postulated tested postulated = refl
⊓-assoc postulated tested proven = refl
⊓-assoc postulated postulated open′ = refl
⊓-assoc postulated postulated argued = refl
⊓-assoc postulated postulated tested = refl
⊓-assoc postulated postulated postulated = refl
⊓-assoc postulated postulated proven = refl
⊓-assoc postulated proven open′ = refl
⊓-assoc postulated proven argued = refl
⊓-assoc postulated proven tested = refl
⊓-assoc postulated proven postulated = refl
⊓-assoc postulated proven proven = refl
⊓-assoc proven open′ open′ = refl
⊓-assoc proven open′ argued = refl
⊓-assoc proven open′ tested = refl
⊓-assoc proven open′ postulated = refl
⊓-assoc proven open′ proven = refl
⊓-assoc proven argued open′ = refl
⊓-assoc proven argued argued = refl
⊓-assoc proven argued tested = refl
⊓-assoc proven argued postulated = refl
⊓-assoc proven argued proven = refl
⊓-assoc proven tested open′ = refl
⊓-assoc proven tested argued = refl
⊓-assoc proven tested tested = refl
⊓-assoc proven tested postulated = refl
⊓-assoc proven tested proven = refl
⊓-assoc proven postulated open′ = refl
⊓-assoc proven postulated argued = refl
⊓-assoc proven postulated tested = refl
⊓-assoc proven postulated postulated = refl
⊓-assoc proven postulated proven = refl
⊓-assoc proven proven open′ = refl
⊓-assoc proven proven argued = refl
⊓-assoc proven proven tested = refl
⊓-assoc proven proven postulated = refl
⊓-assoc proven proven proven = refl

⊓-idem : ∀ a → a ⊓ a ≡ a
⊓-idem open′ = refl
⊓-idem argued = refl
⊓-idem tested = refl
⊓-idem postulated = refl
⊓-idem proven = refl

⊓-unit : ∀ a → proven ⊓ a ≡ a
⊓-unit open′ = refl
⊓-unit argued = refl
⊓-unit tested = refl
⊓-unit postulated = refl
⊓-unit proven = refl

⊓-zero : ∀ a → open′ ⊓ a ≡ open′
⊓-zero open′ = refl
⊓-zero argued = refl
⊓-zero tested = refl
⊓-zero postulated = refl
⊓-zero proven = refl

⊔-comm : ∀ a b → a ⊔ b ≡ b ⊔ a
⊔-comm open′ open′ = refl
⊔-comm open′ argued = refl
⊔-comm open′ tested = refl
⊔-comm open′ postulated = refl
⊔-comm open′ proven = refl
⊔-comm argued open′ = refl
⊔-comm argued argued = refl
⊔-comm argued tested = refl
⊔-comm argued postulated = refl
⊔-comm argued proven = refl
⊔-comm tested open′ = refl
⊔-comm tested argued = refl
⊔-comm tested tested = refl
⊔-comm tested postulated = refl
⊔-comm tested proven = refl
⊔-comm postulated open′ = refl
⊔-comm postulated argued = refl
⊔-comm postulated tested = refl
⊔-comm postulated postulated = refl
⊔-comm postulated proven = refl
⊔-comm proven open′ = refl
⊔-comm proven argued = refl
⊔-comm proven tested = refl
⊔-comm proven postulated = refl
⊔-comm proven proven = refl

⊔-assoc : ∀ a b c → (a ⊔ b) ⊔ c ≡ a ⊔ (b ⊔ c)
⊔-assoc open′ open′ open′ = refl
⊔-assoc open′ open′ argued = refl
⊔-assoc open′ open′ tested = refl
⊔-assoc open′ open′ postulated = refl
⊔-assoc open′ open′ proven = refl
⊔-assoc open′ argued open′ = refl
⊔-assoc open′ argued argued = refl
⊔-assoc open′ argued tested = refl
⊔-assoc open′ argued postulated = refl
⊔-assoc open′ argued proven = refl
⊔-assoc open′ tested open′ = refl
⊔-assoc open′ tested argued = refl
⊔-assoc open′ tested tested = refl
⊔-assoc open′ tested postulated = refl
⊔-assoc open′ tested proven = refl
⊔-assoc open′ postulated open′ = refl
⊔-assoc open′ postulated argued = refl
⊔-assoc open′ postulated tested = refl
⊔-assoc open′ postulated postulated = refl
⊔-assoc open′ postulated proven = refl
⊔-assoc open′ proven open′ = refl
⊔-assoc open′ proven argued = refl
⊔-assoc open′ proven tested = refl
⊔-assoc open′ proven postulated = refl
⊔-assoc open′ proven proven = refl
⊔-assoc argued open′ open′ = refl
⊔-assoc argued open′ argued = refl
⊔-assoc argued open′ tested = refl
⊔-assoc argued open′ postulated = refl
⊔-assoc argued open′ proven = refl
⊔-assoc argued argued open′ = refl
⊔-assoc argued argued argued = refl
⊔-assoc argued argued tested = refl
⊔-assoc argued argued postulated = refl
⊔-assoc argued argued proven = refl
⊔-assoc argued tested open′ = refl
⊔-assoc argued tested argued = refl
⊔-assoc argued tested tested = refl
⊔-assoc argued tested postulated = refl
⊔-assoc argued tested proven = refl
⊔-assoc argued postulated open′ = refl
⊔-assoc argued postulated argued = refl
⊔-assoc argued postulated tested = refl
⊔-assoc argued postulated postulated = refl
⊔-assoc argued postulated proven = refl
⊔-assoc argued proven open′ = refl
⊔-assoc argued proven argued = refl
⊔-assoc argued proven tested = refl
⊔-assoc argued proven postulated = refl
⊔-assoc argued proven proven = refl
⊔-assoc tested open′ open′ = refl
⊔-assoc tested open′ argued = refl
⊔-assoc tested open′ tested = refl
⊔-assoc tested open′ postulated = refl
⊔-assoc tested open′ proven = refl
⊔-assoc tested argued open′ = refl
⊔-assoc tested argued argued = refl
⊔-assoc tested argued tested = refl
⊔-assoc tested argued postulated = refl
⊔-assoc tested argued proven = refl
⊔-assoc tested tested open′ = refl
⊔-assoc tested tested argued = refl
⊔-assoc tested tested tested = refl
⊔-assoc tested tested postulated = refl
⊔-assoc tested tested proven = refl
⊔-assoc tested postulated open′ = refl
⊔-assoc tested postulated argued = refl
⊔-assoc tested postulated tested = refl
⊔-assoc tested postulated postulated = refl
⊔-assoc tested postulated proven = refl
⊔-assoc tested proven open′ = refl
⊔-assoc tested proven argued = refl
⊔-assoc tested proven tested = refl
⊔-assoc tested proven postulated = refl
⊔-assoc tested proven proven = refl
⊔-assoc postulated open′ open′ = refl
⊔-assoc postulated open′ argued = refl
⊔-assoc postulated open′ tested = refl
⊔-assoc postulated open′ postulated = refl
⊔-assoc postulated open′ proven = refl
⊔-assoc postulated argued open′ = refl
⊔-assoc postulated argued argued = refl
⊔-assoc postulated argued tested = refl
⊔-assoc postulated argued postulated = refl
⊔-assoc postulated argued proven = refl
⊔-assoc postulated tested open′ = refl
⊔-assoc postulated tested argued = refl
⊔-assoc postulated tested tested = refl
⊔-assoc postulated tested postulated = refl
⊔-assoc postulated tested proven = refl
⊔-assoc postulated postulated open′ = refl
⊔-assoc postulated postulated argued = refl
⊔-assoc postulated postulated tested = refl
⊔-assoc postulated postulated postulated = refl
⊔-assoc postulated postulated proven = refl
⊔-assoc postulated proven open′ = refl
⊔-assoc postulated proven argued = refl
⊔-assoc postulated proven tested = refl
⊔-assoc postulated proven postulated = refl
⊔-assoc postulated proven proven = refl
⊔-assoc proven open′ open′ = refl
⊔-assoc proven open′ argued = refl
⊔-assoc proven open′ tested = refl
⊔-assoc proven open′ postulated = refl
⊔-assoc proven open′ proven = refl
⊔-assoc proven argued open′ = refl
⊔-assoc proven argued argued = refl
⊔-assoc proven argued tested = refl
⊔-assoc proven argued postulated = refl
⊔-assoc proven argued proven = refl
⊔-assoc proven tested open′ = refl
⊔-assoc proven tested argued = refl
⊔-assoc proven tested tested = refl
⊔-assoc proven tested postulated = refl
⊔-assoc proven tested proven = refl
⊔-assoc proven postulated open′ = refl
⊔-assoc proven postulated argued = refl
⊔-assoc proven postulated tested = refl
⊔-assoc proven postulated postulated = refl
⊔-assoc proven postulated proven = refl
⊔-assoc proven proven open′ = refl
⊔-assoc proven proven argued = refl
⊔-assoc proven proven tested = refl
⊔-assoc proven proven postulated = refl
⊔-assoc proven proven proven = refl

⊔-idem : ∀ a → a ⊔ a ≡ a
⊔-idem open′ = refl
⊔-idem argued = refl
⊔-idem tested = refl
⊔-idem postulated = refl
⊔-idem proven = refl

⊔-unit : ∀ a → open′ ⊔ a ≡ a
⊔-unit open′ = refl
⊔-unit argued = refl
⊔-unit tested = refl
⊔-unit postulated = refl
⊔-unit proven = refl

absorb-⊓⊔ : ∀ a b → a ⊓ (a ⊔ b) ≡ a
absorb-⊓⊔ open′ open′ = refl
absorb-⊓⊔ open′ argued = refl
absorb-⊓⊔ open′ tested = refl
absorb-⊓⊔ open′ postulated = refl
absorb-⊓⊔ open′ proven = refl
absorb-⊓⊔ argued open′ = refl
absorb-⊓⊔ argued argued = refl
absorb-⊓⊔ argued tested = refl
absorb-⊓⊔ argued postulated = refl
absorb-⊓⊔ argued proven = refl
absorb-⊓⊔ tested open′ = refl
absorb-⊓⊔ tested argued = refl
absorb-⊓⊔ tested tested = refl
absorb-⊓⊔ tested postulated = refl
absorb-⊓⊔ tested proven = refl
absorb-⊓⊔ postulated open′ = refl
absorb-⊓⊔ postulated argued = refl
absorb-⊓⊔ postulated tested = refl
absorb-⊓⊔ postulated postulated = refl
absorb-⊓⊔ postulated proven = refl
absorb-⊓⊔ proven open′ = refl
absorb-⊓⊔ proven argued = refl
absorb-⊓⊔ proven tested = refl
absorb-⊓⊔ proven postulated = refl
absorb-⊓⊔ proven proven = refl

absorb-⊔⊓ : ∀ a b → a ⊔ (a ⊓ b) ≡ a
absorb-⊔⊓ open′ open′ = refl
absorb-⊔⊓ open′ argued = refl
absorb-⊔⊓ open′ tested = refl
absorb-⊔⊓ open′ postulated = refl
absorb-⊔⊓ open′ proven = refl
absorb-⊔⊓ argued open′ = refl
absorb-⊔⊓ argued argued = refl
absorb-⊔⊓ argued tested = refl
absorb-⊔⊓ argued postulated = refl
absorb-⊔⊓ argued proven = refl
absorb-⊔⊓ tested open′ = refl
absorb-⊔⊓ tested argued = refl
absorb-⊔⊓ tested tested = refl
absorb-⊔⊓ tested postulated = refl
absorb-⊔⊓ tested proven = refl
absorb-⊔⊓ postulated open′ = refl
absorb-⊔⊓ postulated argued = refl
absorb-⊔⊓ postulated tested = refl
absorb-⊔⊓ postulated postulated = refl
absorb-⊔⊓ postulated proven = refl
absorb-⊔⊓ proven open′ = refl
absorb-⊔⊓ proven argued = refl
absorb-⊔⊓ proven tested = refl
absorb-⊔⊓ proven postulated = refl
absorb-⊔⊓ proven proven = refl

⊓-distrib-⊔ : ∀ a b c → a ⊓ (b ⊔ c) ≡ (a ⊓ b) ⊔ (a ⊓ c)
⊓-distrib-⊔ open′ open′ open′ = refl
⊓-distrib-⊔ open′ open′ argued = refl
⊓-distrib-⊔ open′ open′ tested = refl
⊓-distrib-⊔ open′ open′ postulated = refl
⊓-distrib-⊔ open′ open′ proven = refl
⊓-distrib-⊔ open′ argued open′ = refl
⊓-distrib-⊔ open′ argued argued = refl
⊓-distrib-⊔ open′ argued tested = refl
⊓-distrib-⊔ open′ argued postulated = refl
⊓-distrib-⊔ open′ argued proven = refl
⊓-distrib-⊔ open′ tested open′ = refl
⊓-distrib-⊔ open′ tested argued = refl
⊓-distrib-⊔ open′ tested tested = refl
⊓-distrib-⊔ open′ tested postulated = refl
⊓-distrib-⊔ open′ tested proven = refl
⊓-distrib-⊔ open′ postulated open′ = refl
⊓-distrib-⊔ open′ postulated argued = refl
⊓-distrib-⊔ open′ postulated tested = refl
⊓-distrib-⊔ open′ postulated postulated = refl
⊓-distrib-⊔ open′ postulated proven = refl
⊓-distrib-⊔ open′ proven open′ = refl
⊓-distrib-⊔ open′ proven argued = refl
⊓-distrib-⊔ open′ proven tested = refl
⊓-distrib-⊔ open′ proven postulated = refl
⊓-distrib-⊔ open′ proven proven = refl
⊓-distrib-⊔ argued open′ open′ = refl
⊓-distrib-⊔ argued open′ argued = refl
⊓-distrib-⊔ argued open′ tested = refl
⊓-distrib-⊔ argued open′ postulated = refl
⊓-distrib-⊔ argued open′ proven = refl
⊓-distrib-⊔ argued argued open′ = refl
⊓-distrib-⊔ argued argued argued = refl
⊓-distrib-⊔ argued argued tested = refl
⊓-distrib-⊔ argued argued postulated = refl
⊓-distrib-⊔ argued argued proven = refl
⊓-distrib-⊔ argued tested open′ = refl
⊓-distrib-⊔ argued tested argued = refl
⊓-distrib-⊔ argued tested tested = refl
⊓-distrib-⊔ argued tested postulated = refl
⊓-distrib-⊔ argued tested proven = refl
⊓-distrib-⊔ argued postulated open′ = refl
⊓-distrib-⊔ argued postulated argued = refl
⊓-distrib-⊔ argued postulated tested = refl
⊓-distrib-⊔ argued postulated postulated = refl
⊓-distrib-⊔ argued postulated proven = refl
⊓-distrib-⊔ argued proven open′ = refl
⊓-distrib-⊔ argued proven argued = refl
⊓-distrib-⊔ argued proven tested = refl
⊓-distrib-⊔ argued proven postulated = refl
⊓-distrib-⊔ argued proven proven = refl
⊓-distrib-⊔ tested open′ open′ = refl
⊓-distrib-⊔ tested open′ argued = refl
⊓-distrib-⊔ tested open′ tested = refl
⊓-distrib-⊔ tested open′ postulated = refl
⊓-distrib-⊔ tested open′ proven = refl
⊓-distrib-⊔ tested argued open′ = refl
⊓-distrib-⊔ tested argued argued = refl
⊓-distrib-⊔ tested argued tested = refl
⊓-distrib-⊔ tested argued postulated = refl
⊓-distrib-⊔ tested argued proven = refl
⊓-distrib-⊔ tested tested open′ = refl
⊓-distrib-⊔ tested tested argued = refl
⊓-distrib-⊔ tested tested tested = refl
⊓-distrib-⊔ tested tested postulated = refl
⊓-distrib-⊔ tested tested proven = refl
⊓-distrib-⊔ tested postulated open′ = refl
⊓-distrib-⊔ tested postulated argued = refl
⊓-distrib-⊔ tested postulated tested = refl
⊓-distrib-⊔ tested postulated postulated = refl
⊓-distrib-⊔ tested postulated proven = refl
⊓-distrib-⊔ tested proven open′ = refl
⊓-distrib-⊔ tested proven argued = refl
⊓-distrib-⊔ tested proven tested = refl
⊓-distrib-⊔ tested proven postulated = refl
⊓-distrib-⊔ tested proven proven = refl
⊓-distrib-⊔ postulated open′ open′ = refl
⊓-distrib-⊔ postulated open′ argued = refl
⊓-distrib-⊔ postulated open′ tested = refl
⊓-distrib-⊔ postulated open′ postulated = refl
⊓-distrib-⊔ postulated open′ proven = refl
⊓-distrib-⊔ postulated argued open′ = refl
⊓-distrib-⊔ postulated argued argued = refl
⊓-distrib-⊔ postulated argued tested = refl
⊓-distrib-⊔ postulated argued postulated = refl
⊓-distrib-⊔ postulated argued proven = refl
⊓-distrib-⊔ postulated tested open′ = refl
⊓-distrib-⊔ postulated tested argued = refl
⊓-distrib-⊔ postulated tested tested = refl
⊓-distrib-⊔ postulated tested postulated = refl
⊓-distrib-⊔ postulated tested proven = refl
⊓-distrib-⊔ postulated postulated open′ = refl
⊓-distrib-⊔ postulated postulated argued = refl
⊓-distrib-⊔ postulated postulated tested = refl
⊓-distrib-⊔ postulated postulated postulated = refl
⊓-distrib-⊔ postulated postulated proven = refl
⊓-distrib-⊔ postulated proven open′ = refl
⊓-distrib-⊔ postulated proven argued = refl
⊓-distrib-⊔ postulated proven tested = refl
⊓-distrib-⊔ postulated proven postulated = refl
⊓-distrib-⊔ postulated proven proven = refl
⊓-distrib-⊔ proven open′ open′ = refl
⊓-distrib-⊔ proven open′ argued = refl
⊓-distrib-⊔ proven open′ tested = refl
⊓-distrib-⊔ proven open′ postulated = refl
⊓-distrib-⊔ proven open′ proven = refl
⊓-distrib-⊔ proven argued open′ = refl
⊓-distrib-⊔ proven argued argued = refl
⊓-distrib-⊔ proven argued tested = refl
⊓-distrib-⊔ proven argued postulated = refl
⊓-distrib-⊔ proven argued proven = refl
⊓-distrib-⊔ proven tested open′ = refl
⊓-distrib-⊔ proven tested argued = refl
⊓-distrib-⊔ proven tested tested = refl
⊓-distrib-⊔ proven tested postulated = refl
⊓-distrib-⊔ proven tested proven = refl
⊓-distrib-⊔ proven postulated open′ = refl
⊓-distrib-⊔ proven postulated argued = refl
⊓-distrib-⊔ proven postulated tested = refl
⊓-distrib-⊔ proven postulated postulated = refl
⊓-distrib-⊔ proven postulated proven = refl
⊓-distrib-⊔ proven proven open′ = refl
⊓-distrib-⊔ proven proven argued = refl
⊓-distrib-⊔ proven proven tested = refl
⊓-distrib-⊔ proven proven postulated = refl
⊓-distrib-⊔ proven proven proven = refl

⊔-distrib-⊓ : ∀ a b c → a ⊔ (b ⊓ c) ≡ (a ⊔ b) ⊓ (a ⊔ c)
⊔-distrib-⊓ open′ open′ open′ = refl
⊔-distrib-⊓ open′ open′ argued = refl
⊔-distrib-⊓ open′ open′ tested = refl
⊔-distrib-⊓ open′ open′ postulated = refl
⊔-distrib-⊓ open′ open′ proven = refl
⊔-distrib-⊓ open′ argued open′ = refl
⊔-distrib-⊓ open′ argued argued = refl
⊔-distrib-⊓ open′ argued tested = refl
⊔-distrib-⊓ open′ argued postulated = refl
⊔-distrib-⊓ open′ argued proven = refl
⊔-distrib-⊓ open′ tested open′ = refl
⊔-distrib-⊓ open′ tested argued = refl
⊔-distrib-⊓ open′ tested tested = refl
⊔-distrib-⊓ open′ tested postulated = refl
⊔-distrib-⊓ open′ tested proven = refl
⊔-distrib-⊓ open′ postulated open′ = refl
⊔-distrib-⊓ open′ postulated argued = refl
⊔-distrib-⊓ open′ postulated tested = refl
⊔-distrib-⊓ open′ postulated postulated = refl
⊔-distrib-⊓ open′ postulated proven = refl
⊔-distrib-⊓ open′ proven open′ = refl
⊔-distrib-⊓ open′ proven argued = refl
⊔-distrib-⊓ open′ proven tested = refl
⊔-distrib-⊓ open′ proven postulated = refl
⊔-distrib-⊓ open′ proven proven = refl
⊔-distrib-⊓ argued open′ open′ = refl
⊔-distrib-⊓ argued open′ argued = refl
⊔-distrib-⊓ argued open′ tested = refl
⊔-distrib-⊓ argued open′ postulated = refl
⊔-distrib-⊓ argued open′ proven = refl
⊔-distrib-⊓ argued argued open′ = refl
⊔-distrib-⊓ argued argued argued = refl
⊔-distrib-⊓ argued argued tested = refl
⊔-distrib-⊓ argued argued postulated = refl
⊔-distrib-⊓ argued argued proven = refl
⊔-distrib-⊓ argued tested open′ = refl
⊔-distrib-⊓ argued tested argued = refl
⊔-distrib-⊓ argued tested tested = refl
⊔-distrib-⊓ argued tested postulated = refl
⊔-distrib-⊓ argued tested proven = refl
⊔-distrib-⊓ argued postulated open′ = refl
⊔-distrib-⊓ argued postulated argued = refl
⊔-distrib-⊓ argued postulated tested = refl
⊔-distrib-⊓ argued postulated postulated = refl
⊔-distrib-⊓ argued postulated proven = refl
⊔-distrib-⊓ argued proven open′ = refl
⊔-distrib-⊓ argued proven argued = refl
⊔-distrib-⊓ argued proven tested = refl
⊔-distrib-⊓ argued proven postulated = refl
⊔-distrib-⊓ argued proven proven = refl
⊔-distrib-⊓ tested open′ open′ = refl
⊔-distrib-⊓ tested open′ argued = refl
⊔-distrib-⊓ tested open′ tested = refl
⊔-distrib-⊓ tested open′ postulated = refl
⊔-distrib-⊓ tested open′ proven = refl
⊔-distrib-⊓ tested argued open′ = refl
⊔-distrib-⊓ tested argued argued = refl
⊔-distrib-⊓ tested argued tested = refl
⊔-distrib-⊓ tested argued postulated = refl
⊔-distrib-⊓ tested argued proven = refl
⊔-distrib-⊓ tested tested open′ = refl
⊔-distrib-⊓ tested tested argued = refl
⊔-distrib-⊓ tested tested tested = refl
⊔-distrib-⊓ tested tested postulated = refl
⊔-distrib-⊓ tested tested proven = refl
⊔-distrib-⊓ tested postulated open′ = refl
⊔-distrib-⊓ tested postulated argued = refl
⊔-distrib-⊓ tested postulated tested = refl
⊔-distrib-⊓ tested postulated postulated = refl
⊔-distrib-⊓ tested postulated proven = refl
⊔-distrib-⊓ tested proven open′ = refl
⊔-distrib-⊓ tested proven argued = refl
⊔-distrib-⊓ tested proven tested = refl
⊔-distrib-⊓ tested proven postulated = refl
⊔-distrib-⊓ tested proven proven = refl
⊔-distrib-⊓ postulated open′ open′ = refl
⊔-distrib-⊓ postulated open′ argued = refl
⊔-distrib-⊓ postulated open′ tested = refl
⊔-distrib-⊓ postulated open′ postulated = refl
⊔-distrib-⊓ postulated open′ proven = refl
⊔-distrib-⊓ postulated argued open′ = refl
⊔-distrib-⊓ postulated argued argued = refl
⊔-distrib-⊓ postulated argued tested = refl
⊔-distrib-⊓ postulated argued postulated = refl
⊔-distrib-⊓ postulated argued proven = refl
⊔-distrib-⊓ postulated tested open′ = refl
⊔-distrib-⊓ postulated tested argued = refl
⊔-distrib-⊓ postulated tested tested = refl
⊔-distrib-⊓ postulated tested postulated = refl
⊔-distrib-⊓ postulated tested proven = refl
⊔-distrib-⊓ postulated postulated open′ = refl
⊔-distrib-⊓ postulated postulated argued = refl
⊔-distrib-⊓ postulated postulated tested = refl
⊔-distrib-⊓ postulated postulated postulated = refl
⊔-distrib-⊓ postulated postulated proven = refl
⊔-distrib-⊓ postulated proven open′ = refl
⊔-distrib-⊓ postulated proven argued = refl
⊔-distrib-⊓ postulated proven tested = refl
⊔-distrib-⊓ postulated proven postulated = refl
⊔-distrib-⊓ postulated proven proven = refl
⊔-distrib-⊓ proven open′ open′ = refl
⊔-distrib-⊓ proven open′ argued = refl
⊔-distrib-⊓ proven open′ tested = refl
⊔-distrib-⊓ proven open′ postulated = refl
⊔-distrib-⊓ proven open′ proven = refl
⊔-distrib-⊓ proven argued open′ = refl
⊔-distrib-⊓ proven argued argued = refl
⊔-distrib-⊓ proven argued tested = refl
⊔-distrib-⊓ proven argued postulated = refl
⊔-distrib-⊓ proven argued proven = refl
⊔-distrib-⊓ proven tested open′ = refl
⊔-distrib-⊓ proven tested argued = refl
⊔-distrib-⊓ proven tested tested = refl
⊔-distrib-⊓ proven tested postulated = refl
⊔-distrib-⊓ proven tested proven = refl
⊔-distrib-⊓ proven postulated open′ = refl
⊔-distrib-⊓ proven postulated argued = refl
⊔-distrib-⊓ proven postulated tested = refl
⊔-distrib-⊓ proven postulated postulated = refl
⊔-distrib-⊓ proven postulated proven = refl
⊔-distrib-⊓ proven proven open′ = refl
⊔-distrib-⊓ proven proven argued = refl
⊔-distrib-⊓ proven proven tested = refl
⊔-distrib-⊓ proven proven postulated = refl
⊔-distrib-⊓ proven proven proven = refl

-- The order of the chain: a is at most b when the weakest of the two is a.
infix 4 _≤_
_≤_ : Token → Token → Set
a ≤ b = a ⊓ b ≡ a

-- The falsifier of row 2 is refuted: the meet of proven and argued is
-- argued, and argued is not proven.
meet-proven-argued : proven ⊓ argued ≡ argued
meet-proven-argued = refl

falsifier-row2 : proven ⊓ argued ≡ proven → ⊥
falsifier-row2 ()

-- Row 7, one direction: a weakest step never raises a level.
meet-lower : ∀ a b → a ⊓ b ≤ a
meet-lower open′ open′ = refl
meet-lower open′ argued = refl
meet-lower open′ tested = refl
meet-lower open′ postulated = refl
meet-lower open′ proven = refl
meet-lower argued open′ = refl
meet-lower argued argued = refl
meet-lower argued tested = refl
meet-lower argued postulated = refl
meet-lower argued proven = refl
meet-lower tested open′ = refl
meet-lower tested argued = refl
meet-lower tested tested = refl
meet-lower tested postulated = refl
meet-lower tested proven = refl
meet-lower postulated open′ = refl
meet-lower postulated argued = refl
meet-lower postulated tested = refl
meet-lower postulated postulated = refl
meet-lower postulated proven = refl
meet-lower proven open′ = refl
meet-lower proven argued = refl
meet-lower proven tested = refl
meet-lower proven postulated = refl
meet-lower proven proven = refl

-- The weakest step is monotone.
⊓-mono : ∀ a b c → a ≤ b → a ⊓ c ≤ b ⊓ c
⊓-mono open′ open′ open′ _ = refl
⊓-mono open′ open′ argued _ = refl
⊓-mono open′ open′ tested _ = refl
⊓-mono open′ open′ postulated _ = refl
⊓-mono open′ open′ proven _ = refl
⊓-mono open′ argued open′ _ = refl
⊓-mono open′ argued argued _ = refl
⊓-mono open′ argued tested _ = refl
⊓-mono open′ argued postulated _ = refl
⊓-mono open′ argued proven _ = refl
⊓-mono open′ tested open′ _ = refl
⊓-mono open′ tested argued _ = refl
⊓-mono open′ tested tested _ = refl
⊓-mono open′ tested postulated _ = refl
⊓-mono open′ tested proven _ = refl
⊓-mono open′ postulated open′ _ = refl
⊓-mono open′ postulated argued _ = refl
⊓-mono open′ postulated tested _ = refl
⊓-mono open′ postulated postulated _ = refl
⊓-mono open′ postulated proven _ = refl
⊓-mono open′ proven open′ _ = refl
⊓-mono open′ proven argued _ = refl
⊓-mono open′ proven tested _ = refl
⊓-mono open′ proven postulated _ = refl
⊓-mono open′ proven proven _ = refl
⊓-mono argued open′ open′ ()
⊓-mono argued open′ argued ()
⊓-mono argued open′ tested ()
⊓-mono argued open′ postulated ()
⊓-mono argued open′ proven ()
⊓-mono argued argued open′ _ = refl
⊓-mono argued argued argued _ = refl
⊓-mono argued argued tested _ = refl
⊓-mono argued argued postulated _ = refl
⊓-mono argued argued proven _ = refl
⊓-mono argued tested open′ _ = refl
⊓-mono argued tested argued _ = refl
⊓-mono argued tested tested _ = refl
⊓-mono argued tested postulated _ = refl
⊓-mono argued tested proven _ = refl
⊓-mono argued postulated open′ _ = refl
⊓-mono argued postulated argued _ = refl
⊓-mono argued postulated tested _ = refl
⊓-mono argued postulated postulated _ = refl
⊓-mono argued postulated proven _ = refl
⊓-mono argued proven open′ _ = refl
⊓-mono argued proven argued _ = refl
⊓-mono argued proven tested _ = refl
⊓-mono argued proven postulated _ = refl
⊓-mono argued proven proven _ = refl
⊓-mono tested open′ open′ ()
⊓-mono tested open′ argued ()
⊓-mono tested open′ tested ()
⊓-mono tested open′ postulated ()
⊓-mono tested open′ proven ()
⊓-mono tested argued open′ ()
⊓-mono tested argued argued ()
⊓-mono tested argued tested ()
⊓-mono tested argued postulated ()
⊓-mono tested argued proven ()
⊓-mono tested tested open′ _ = refl
⊓-mono tested tested argued _ = refl
⊓-mono tested tested tested _ = refl
⊓-mono tested tested postulated _ = refl
⊓-mono tested tested proven _ = refl
⊓-mono tested postulated open′ _ = refl
⊓-mono tested postulated argued _ = refl
⊓-mono tested postulated tested _ = refl
⊓-mono tested postulated postulated _ = refl
⊓-mono tested postulated proven _ = refl
⊓-mono tested proven open′ _ = refl
⊓-mono tested proven argued _ = refl
⊓-mono tested proven tested _ = refl
⊓-mono tested proven postulated _ = refl
⊓-mono tested proven proven _ = refl
⊓-mono postulated open′ open′ ()
⊓-mono postulated open′ argued ()
⊓-mono postulated open′ tested ()
⊓-mono postulated open′ postulated ()
⊓-mono postulated open′ proven ()
⊓-mono postulated argued open′ ()
⊓-mono postulated argued argued ()
⊓-mono postulated argued tested ()
⊓-mono postulated argued postulated ()
⊓-mono postulated argued proven ()
⊓-mono postulated tested open′ ()
⊓-mono postulated tested argued ()
⊓-mono postulated tested tested ()
⊓-mono postulated tested postulated ()
⊓-mono postulated tested proven ()
⊓-mono postulated postulated open′ _ = refl
⊓-mono postulated postulated argued _ = refl
⊓-mono postulated postulated tested _ = refl
⊓-mono postulated postulated postulated _ = refl
⊓-mono postulated postulated proven _ = refl
⊓-mono postulated proven open′ _ = refl
⊓-mono postulated proven argued _ = refl
⊓-mono postulated proven tested _ = refl
⊓-mono postulated proven postulated _ = refl
⊓-mono postulated proven proven _ = refl
⊓-mono proven open′ open′ ()
⊓-mono proven open′ argued ()
⊓-mono proven open′ tested ()
⊓-mono proven open′ postulated ()
⊓-mono proven open′ proven ()
⊓-mono proven argued open′ ()
⊓-mono proven argued argued ()
⊓-mono proven argued tested ()
⊓-mono proven argued postulated ()
⊓-mono proven argued proven ()
⊓-mono proven tested open′ ()
⊓-mono proven tested argued ()
⊓-mono proven tested tested ()
⊓-mono proven tested postulated ()
⊓-mono proven tested proven ()
⊓-mono proven postulated open′ ()
⊓-mono proven postulated argued ()
⊓-mono proven postulated tested ()
⊓-mono proven postulated postulated ()
⊓-mono proven postulated proven ()
⊓-mono proven proven open′ _ = refl
⊓-mono proven proven argued _ = refl
⊓-mono proven proven tested _ = refl
⊓-mono proven proven postulated _ = refl
⊓-mono proven proven proven _ = refl

------------------------------------------------------------------------
-- Row 12: the status fold over attempts is the join

infixr 5 _∷_ _++_
data List (A : Set) : Set where
  []  : List A
  _∷_ : A → List A → List A

_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

fold : List Token → Token
fold [] = open′
fold (x ∷ xs) = x ⊔ fold xs

fold-++ : ∀ xs ys → fold (xs ++ ys) ≡ fold xs ⊔ fold ys
fold-++ [] ys = sym (⊔-unit (fold ys))
fold-++ (x ∷ xs) ys =
  trans (cong (x ⊔_) (fold-++ xs ys)) (sym (⊔-assoc x (fold xs) (fold ys)))

fold-swap : ∀ x y xs → fold (x ∷ y ∷ xs) ≡ fold (y ∷ x ∷ xs)
fold-swap x y xs =
  trans (sym (⊔-assoc x y (fold xs)))
    (trans (cong (_⊔ fold xs) (⊔-comm x y)) (⊔-assoc y x (fold xs)))

fold-repeat : ∀ x xs → fold (x ∷ x ∷ xs) ≡ fold (x ∷ xs)
fold-repeat x xs =
  trans (sym (⊔-assoc x x (fold xs))) (cong (_⊔ fold xs) (⊔-idem x))

-- Permutations, generated by adjacent swaps.
data Perm : List Token → List Token → Set where
  p-refl  : ∀ {xs} → Perm xs xs
  p-prep  : ∀ {xs ys} x → Perm xs ys → Perm (x ∷ xs) (x ∷ ys)
  p-swap  : ∀ {xs} x y → Perm (x ∷ y ∷ xs) (y ∷ x ∷ xs)
  p-trans : ∀ {xs ys zs} → Perm xs ys → Perm ys zs → Perm xs zs

-- Two orders of one fold give one status: the falsifier of row 12 is
-- refuted.
fold-perm : ∀ {xs ys} → Perm xs ys → fold xs ≡ fold ys
fold-perm p-refl = refl
fold-perm (p-prep x p) = cong (x ⊔_) (fold-perm p)
fold-perm (p-swap {xs} x y) = fold-swap x y xs
fold-perm (p-trans p q) = trans (fold-perm p) (fold-perm q)

fold-++-comm : ∀ xs ys → fold (xs ++ ys) ≡ fold (ys ++ xs)
fold-++-comm xs ys =
  trans (fold-++ xs ys)
    (trans (⊔-comm (fold xs) (fold ys)) (sym (fold-++ ys xs)))

fold-++-idem : ∀ xs → fold (xs ++ xs) ≡ fold xs
fold-++-idem xs = trans (fold-++ xs xs) (⊔-idem (fold xs))

------------------------------------------------------------------------
-- S-1: an injective strict map into a local copy of MinMax

data Grade : Set where
  fin : Nat → Grade
  inf : Grade

min : Nat → Nat → Nat
min zero _ = zero
min (suc m) zero = zero
min (suc m) (suc n) = suc (min m n)

max : Nat → Nat → Nat
max zero n = n
max (suc m) zero = suc m
max (suc m) (suc n) = suc (max m n)

-- Alternatives in MinMax: the minimum ("the better path").
_⊕_ : Grade → Grade → Grade
fin m ⊕ fin n = fin (min m n)
fin m ⊕ inf = fin m
inf ⊕ g = g

-- Sequence in MinMax: the maximum ("the worst hop").
_⊗_ : Grade → Grade → Grade
fin m ⊗ fin n = fin (max m n)
fin m ⊗ inf = inf
inf ⊗ g = inf

grade : Token → Grade
grade proven = fin 0
grade postulated = fin 1
grade tested = fin 2
grade argued = fin 3
grade open′ = inf

grade-𝟘 : grade open′ ≡ inf
grade-𝟘 = refl

grade-𝟙 : grade proven ≡ fin 0
grade-𝟙 = refl

grade-⊔ : ∀ a b → grade (a ⊔ b) ≡ grade a ⊕ grade b
grade-⊔ open′ open′ = refl
grade-⊔ open′ argued = refl
grade-⊔ open′ tested = refl
grade-⊔ open′ postulated = refl
grade-⊔ open′ proven = refl
grade-⊔ argued open′ = refl
grade-⊔ argued argued = refl
grade-⊔ argued tested = refl
grade-⊔ argued postulated = refl
grade-⊔ argued proven = refl
grade-⊔ tested open′ = refl
grade-⊔ tested argued = refl
grade-⊔ tested tested = refl
grade-⊔ tested postulated = refl
grade-⊔ tested proven = refl
grade-⊔ postulated open′ = refl
grade-⊔ postulated argued = refl
grade-⊔ postulated tested = refl
grade-⊔ postulated postulated = refl
grade-⊔ postulated proven = refl
grade-⊔ proven open′ = refl
grade-⊔ proven argued = refl
grade-⊔ proven tested = refl
grade-⊔ proven postulated = refl
grade-⊔ proven proven = refl

grade-⊓ : ∀ a b → grade (a ⊓ b) ≡ grade a ⊗ grade b
grade-⊓ open′ open′ = refl
grade-⊓ open′ argued = refl
grade-⊓ open′ tested = refl
grade-⊓ open′ postulated = refl
grade-⊓ open′ proven = refl
grade-⊓ argued open′ = refl
grade-⊓ argued argued = refl
grade-⊓ argued tested = refl
grade-⊓ argued postulated = refl
grade-⊓ argued proven = refl
grade-⊓ tested open′ = refl
grade-⊓ tested argued = refl
grade-⊓ tested tested = refl
grade-⊓ tested postulated = refl
grade-⊓ tested proven = refl
grade-⊓ postulated open′ = refl
grade-⊓ postulated argued = refl
grade-⊓ postulated tested = refl
grade-⊓ postulated postulated = refl
grade-⊓ postulated proven = refl
grade-⊓ proven open′ = refl
grade-⊓ proven argued = refl
grade-⊓ proven tested = refl
grade-⊓ proven postulated = refl
grade-⊓ proven proven = refl

grade-injective : ∀ a b → grade a ≡ grade b → a ≡ b
grade-injective open′ open′ _ = refl
grade-injective open′ argued ()
grade-injective open′ tested ()
grade-injective open′ postulated ()
grade-injective open′ proven ()
grade-injective argued open′ ()
grade-injective argued argued _ = refl
grade-injective argued tested ()
grade-injective argued postulated ()
grade-injective argued proven ()
grade-injective tested open′ ()
grade-injective tested argued ()
grade-injective tested tested _ = refl
grade-injective tested postulated ()
grade-injective tested proven ()
grade-injective postulated open′ ()
grade-injective postulated argued ()
grade-injective postulated tested ()
grade-injective postulated postulated _ = refl
grade-injective postulated proven ()
grade-injective proven open′ ()
grade-injective proven argued ()
grade-injective proven tested ()
grade-injective proven postulated ()
grade-injective proven proven _ = refl
