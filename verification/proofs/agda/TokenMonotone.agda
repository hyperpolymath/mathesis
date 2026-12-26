{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
--
-- Positive evaluation is monotone: statement S-2 of
-- docs/proposals/mathesis-research-programme.adoc, and the status half of
-- row 7 of the ECHIDNA proof-route ladder.
--
-- What is proved.
--   `eval-mono`: for any carrier with an order and two operations that
--   are monotone in both arguments, the value of an expression built from
--   atoms with ⊕ and ⊗ only is monotone in the grades of the atoms.  No
--   other law of the order or of the operations is used.
--   `token-eval-mono`: the same for the five status tokens, with the join
--   as ⊕ and the weakest-step meet as ⊗.  The two monotonicity laws are
--   proved for the tokens by exhaustion.
--   `attempt-never-lowers`: a new attempt does not lower a folded status.
--   `retraction-never-raises`: withdrawing one attempt, at any position
--   in the list, never raises the folded status (row 7).
--   `falsifier-S-2`: there is no positive expression and pair of token
--   gradings, one below the other, with values strictly in the opposite
--   order.
--
-- What is NOT proved here.  `OrderedAlgebra` below is a local statement of
-- the two hypotheses the theorem needs; it is not the kernel's ordered
-- `ResourceAlgebra`, which is not imported.  Any structure whose ⊕ and ⊗
-- are monotone is an instance, but that the kernel's structure is one is
-- not checked by this file.
--
-- The import cone is this file, TokenLattice and Agda.Builtin.Nat.

module TokenMonotone where

open import TokenLattice hiding (_⊕_; _⊗_)

record OrderedAlgebra : Set₁ where
  infix 4 _≼_
  field
    Carrier : Set
    _≼_     : Carrier → Carrier → Set
    _⊕_     : Carrier → Carrier → Carrier
    _⊗_     : Carrier → Carrier → Carrier
    ⊕-mono  : ∀ {a b c d} → a ≼ b → c ≼ d → (a ⊕ c) ≼ (b ⊕ d)
    ⊗-mono  : ∀ {a b c d} → a ≼ b → c ≼ d → (a ⊗ c) ≼ (b ⊗ d)

-- Positive expressions: atoms, alternatives and sequence, nothing else.
data Expr (V : Set) : Set where
  atom : V → Expr V
  alt  : Expr V → Expr V → Expr V
  seq  : Expr V → Expr V → Expr V

module Positive (A : OrderedAlgebra) {V : Set} where
  open OrderedAlgebra A

  eval : (V → Carrier) → Expr V → Carrier
  eval ρ (atom v)  = ρ v
  eval ρ (alt e f) = eval ρ e ⊕ eval ρ f
  eval ρ (seq e f) = eval ρ e ⊗ eval ρ f

  eval-mono : ∀ (ρ σ : V → Carrier) → (∀ v → ρ v ≼ σ v) →
              ∀ e → eval ρ e ≼ eval σ e
  eval-mono ρ σ le (atom v)  = le v
  eval-mono ρ σ le (alt e f) = ⊕-mono (eval-mono ρ σ le e) (eval-mono ρ σ le f)
  eval-mono ρ σ le (seq e f) = ⊗-mono (eval-mono ρ σ le e) (eval-mono ρ σ le f)

------------------------------------------------------------------------
-- The tokens: both operations are monotone in both arguments

⊓-mono₂ : ∀ a b c d → a ≤ b → c ≤ d → a ⊓ c ≤ b ⊓ d
⊓-mono₂ open′ open′ open′ open′ _ _ = refl
⊓-mono₂ open′ open′ open′ argued _ _ = refl
⊓-mono₂ open′ open′ open′ tested _ _ = refl
⊓-mono₂ open′ open′ open′ postulated _ _ = refl
⊓-mono₂ open′ open′ open′ proven _ _ = refl
⊓-mono₂ open′ open′ argued open′ _ ()
⊓-mono₂ open′ open′ argued argued _ _ = refl
⊓-mono₂ open′ open′ argued tested _ _ = refl
⊓-mono₂ open′ open′ argued postulated _ _ = refl
⊓-mono₂ open′ open′ argued proven _ _ = refl
⊓-mono₂ open′ open′ tested open′ _ ()
⊓-mono₂ open′ open′ tested argued _ ()
⊓-mono₂ open′ open′ tested tested _ _ = refl
⊓-mono₂ open′ open′ tested postulated _ _ = refl
⊓-mono₂ open′ open′ tested proven _ _ = refl
⊓-mono₂ open′ open′ postulated open′ _ ()
⊓-mono₂ open′ open′ postulated argued _ ()
⊓-mono₂ open′ open′ postulated tested _ ()
⊓-mono₂ open′ open′ postulated postulated _ _ = refl
⊓-mono₂ open′ open′ postulated proven _ _ = refl
⊓-mono₂ open′ open′ proven open′ _ ()
⊓-mono₂ open′ open′ proven argued _ ()
⊓-mono₂ open′ open′ proven tested _ ()
⊓-mono₂ open′ open′ proven postulated _ ()
⊓-mono₂ open′ open′ proven proven _ _ = refl
⊓-mono₂ open′ argued open′ open′ _ _ = refl
⊓-mono₂ open′ argued open′ argued _ _ = refl
⊓-mono₂ open′ argued open′ tested _ _ = refl
⊓-mono₂ open′ argued open′ postulated _ _ = refl
⊓-mono₂ open′ argued open′ proven _ _ = refl
⊓-mono₂ open′ argued argued open′ _ ()
⊓-mono₂ open′ argued argued argued _ _ = refl
⊓-mono₂ open′ argued argued tested _ _ = refl
⊓-mono₂ open′ argued argued postulated _ _ = refl
⊓-mono₂ open′ argued argued proven _ _ = refl
⊓-mono₂ open′ argued tested open′ _ ()
⊓-mono₂ open′ argued tested argued _ ()
⊓-mono₂ open′ argued tested tested _ _ = refl
⊓-mono₂ open′ argued tested postulated _ _ = refl
⊓-mono₂ open′ argued tested proven _ _ = refl
⊓-mono₂ open′ argued postulated open′ _ ()
⊓-mono₂ open′ argued postulated argued _ ()
⊓-mono₂ open′ argued postulated tested _ ()
⊓-mono₂ open′ argued postulated postulated _ _ = refl
⊓-mono₂ open′ argued postulated proven _ _ = refl
⊓-mono₂ open′ argued proven open′ _ ()
⊓-mono₂ open′ argued proven argued _ ()
⊓-mono₂ open′ argued proven tested _ ()
⊓-mono₂ open′ argued proven postulated _ ()
⊓-mono₂ open′ argued proven proven _ _ = refl
⊓-mono₂ open′ tested open′ open′ _ _ = refl
⊓-mono₂ open′ tested open′ argued _ _ = refl
⊓-mono₂ open′ tested open′ tested _ _ = refl
⊓-mono₂ open′ tested open′ postulated _ _ = refl
⊓-mono₂ open′ tested open′ proven _ _ = refl
⊓-mono₂ open′ tested argued open′ _ ()
⊓-mono₂ open′ tested argued argued _ _ = refl
⊓-mono₂ open′ tested argued tested _ _ = refl
⊓-mono₂ open′ tested argued postulated _ _ = refl
⊓-mono₂ open′ tested argued proven _ _ = refl
⊓-mono₂ open′ tested tested open′ _ ()
⊓-mono₂ open′ tested tested argued _ ()
⊓-mono₂ open′ tested tested tested _ _ = refl
⊓-mono₂ open′ tested tested postulated _ _ = refl
⊓-mono₂ open′ tested tested proven _ _ = refl
⊓-mono₂ open′ tested postulated open′ _ ()
⊓-mono₂ open′ tested postulated argued _ ()
⊓-mono₂ open′ tested postulated tested _ ()
⊓-mono₂ open′ tested postulated postulated _ _ = refl
⊓-mono₂ open′ tested postulated proven _ _ = refl
⊓-mono₂ open′ tested proven open′ _ ()
⊓-mono₂ open′ tested proven argued _ ()
⊓-mono₂ open′ tested proven tested _ ()
⊓-mono₂ open′ tested proven postulated _ ()
⊓-mono₂ open′ tested proven proven _ _ = refl
⊓-mono₂ open′ postulated open′ open′ _ _ = refl
⊓-mono₂ open′ postulated open′ argued _ _ = refl
⊓-mono₂ open′ postulated open′ tested _ _ = refl
⊓-mono₂ open′ postulated open′ postulated _ _ = refl
⊓-mono₂ open′ postulated open′ proven _ _ = refl
⊓-mono₂ open′ postulated argued open′ _ ()
⊓-mono₂ open′ postulated argued argued _ _ = refl
⊓-mono₂ open′ postulated argued tested _ _ = refl
⊓-mono₂ open′ postulated argued postulated _ _ = refl
⊓-mono₂ open′ postulated argued proven _ _ = refl
⊓-mono₂ open′ postulated tested open′ _ ()
⊓-mono₂ open′ postulated tested argued _ ()
⊓-mono₂ open′ postulated tested tested _ _ = refl
⊓-mono₂ open′ postulated tested postulated _ _ = refl
⊓-mono₂ open′ postulated tested proven _ _ = refl
⊓-mono₂ open′ postulated postulated open′ _ ()
⊓-mono₂ open′ postulated postulated argued _ ()
⊓-mono₂ open′ postulated postulated tested _ ()
⊓-mono₂ open′ postulated postulated postulated _ _ = refl
⊓-mono₂ open′ postulated postulated proven _ _ = refl
⊓-mono₂ open′ postulated proven open′ _ ()
⊓-mono₂ open′ postulated proven argued _ ()
⊓-mono₂ open′ postulated proven tested _ ()
⊓-mono₂ open′ postulated proven postulated _ ()
⊓-mono₂ open′ postulated proven proven _ _ = refl
⊓-mono₂ open′ proven open′ open′ _ _ = refl
⊓-mono₂ open′ proven open′ argued _ _ = refl
⊓-mono₂ open′ proven open′ tested _ _ = refl
⊓-mono₂ open′ proven open′ postulated _ _ = refl
⊓-mono₂ open′ proven open′ proven _ _ = refl
⊓-mono₂ open′ proven argued open′ _ ()
⊓-mono₂ open′ proven argued argued _ _ = refl
⊓-mono₂ open′ proven argued tested _ _ = refl
⊓-mono₂ open′ proven argued postulated _ _ = refl
⊓-mono₂ open′ proven argued proven _ _ = refl
⊓-mono₂ open′ proven tested open′ _ ()
⊓-mono₂ open′ proven tested argued _ ()
⊓-mono₂ open′ proven tested tested _ _ = refl
⊓-mono₂ open′ proven tested postulated _ _ = refl
⊓-mono₂ open′ proven tested proven _ _ = refl
⊓-mono₂ open′ proven postulated open′ _ ()
⊓-mono₂ open′ proven postulated argued _ ()
⊓-mono₂ open′ proven postulated tested _ ()
⊓-mono₂ open′ proven postulated postulated _ _ = refl
⊓-mono₂ open′ proven postulated proven _ _ = refl
⊓-mono₂ open′ proven proven open′ _ ()
⊓-mono₂ open′ proven proven argued _ ()
⊓-mono₂ open′ proven proven tested _ ()
⊓-mono₂ open′ proven proven postulated _ ()
⊓-mono₂ open′ proven proven proven _ _ = refl
⊓-mono₂ argued open′ open′ open′ () _
⊓-mono₂ argued open′ open′ argued () _
⊓-mono₂ argued open′ open′ tested () _
⊓-mono₂ argued open′ open′ postulated () _
⊓-mono₂ argued open′ open′ proven () _
⊓-mono₂ argued open′ argued open′ () _
⊓-mono₂ argued open′ argued argued () _
⊓-mono₂ argued open′ argued tested () _
⊓-mono₂ argued open′ argued postulated () _
⊓-mono₂ argued open′ argued proven () _
⊓-mono₂ argued open′ tested open′ () _
⊓-mono₂ argued open′ tested argued () _
⊓-mono₂ argued open′ tested tested () _
⊓-mono₂ argued open′ tested postulated () _
⊓-mono₂ argued open′ tested proven () _
⊓-mono₂ argued open′ postulated open′ () _
⊓-mono₂ argued open′ postulated argued () _
⊓-mono₂ argued open′ postulated tested () _
⊓-mono₂ argued open′ postulated postulated () _
⊓-mono₂ argued open′ postulated proven () _
⊓-mono₂ argued open′ proven open′ () _
⊓-mono₂ argued open′ proven argued () _
⊓-mono₂ argued open′ proven tested () _
⊓-mono₂ argued open′ proven postulated () _
⊓-mono₂ argued open′ proven proven () _
⊓-mono₂ argued argued open′ open′ _ _ = refl
⊓-mono₂ argued argued open′ argued _ _ = refl
⊓-mono₂ argued argued open′ tested _ _ = refl
⊓-mono₂ argued argued open′ postulated _ _ = refl
⊓-mono₂ argued argued open′ proven _ _ = refl
⊓-mono₂ argued argued argued open′ _ ()
⊓-mono₂ argued argued argued argued _ _ = refl
⊓-mono₂ argued argued argued tested _ _ = refl
⊓-mono₂ argued argued argued postulated _ _ = refl
⊓-mono₂ argued argued argued proven _ _ = refl
⊓-mono₂ argued argued tested open′ _ ()
⊓-mono₂ argued argued tested argued _ ()
⊓-mono₂ argued argued tested tested _ _ = refl
⊓-mono₂ argued argued tested postulated _ _ = refl
⊓-mono₂ argued argued tested proven _ _ = refl
⊓-mono₂ argued argued postulated open′ _ ()
⊓-mono₂ argued argued postulated argued _ ()
⊓-mono₂ argued argued postulated tested _ ()
⊓-mono₂ argued argued postulated postulated _ _ = refl
⊓-mono₂ argued argued postulated proven _ _ = refl
⊓-mono₂ argued argued proven open′ _ ()
⊓-mono₂ argued argued proven argued _ ()
⊓-mono₂ argued argued proven tested _ ()
⊓-mono₂ argued argued proven postulated _ ()
⊓-mono₂ argued argued proven proven _ _ = refl
⊓-mono₂ argued tested open′ open′ _ _ = refl
⊓-mono₂ argued tested open′ argued _ _ = refl
⊓-mono₂ argued tested open′ tested _ _ = refl
⊓-mono₂ argued tested open′ postulated _ _ = refl
⊓-mono₂ argued tested open′ proven _ _ = refl
⊓-mono₂ argued tested argued open′ _ ()
⊓-mono₂ argued tested argued argued _ _ = refl
⊓-mono₂ argued tested argued tested _ _ = refl
⊓-mono₂ argued tested argued postulated _ _ = refl
⊓-mono₂ argued tested argued proven _ _ = refl
⊓-mono₂ argued tested tested open′ _ ()
⊓-mono₂ argued tested tested argued _ ()
⊓-mono₂ argued tested tested tested _ _ = refl
⊓-mono₂ argued tested tested postulated _ _ = refl
⊓-mono₂ argued tested tested proven _ _ = refl
⊓-mono₂ argued tested postulated open′ _ ()
⊓-mono₂ argued tested postulated argued _ ()
⊓-mono₂ argued tested postulated tested _ ()
⊓-mono₂ argued tested postulated postulated _ _ = refl
⊓-mono₂ argued tested postulated proven _ _ = refl
⊓-mono₂ argued tested proven open′ _ ()
⊓-mono₂ argued tested proven argued _ ()
⊓-mono₂ argued tested proven tested _ ()
⊓-mono₂ argued tested proven postulated _ ()
⊓-mono₂ argued tested proven proven _ _ = refl
⊓-mono₂ argued postulated open′ open′ _ _ = refl
⊓-mono₂ argued postulated open′ argued _ _ = refl
⊓-mono₂ argued postulated open′ tested _ _ = refl
⊓-mono₂ argued postulated open′ postulated _ _ = refl
⊓-mono₂ argued postulated open′ proven _ _ = refl
⊓-mono₂ argued postulated argued open′ _ ()
⊓-mono₂ argued postulated argued argued _ _ = refl
⊓-mono₂ argued postulated argued tested _ _ = refl
⊓-mono₂ argued postulated argued postulated _ _ = refl
⊓-mono₂ argued postulated argued proven _ _ = refl
⊓-mono₂ argued postulated tested open′ _ ()
⊓-mono₂ argued postulated tested argued _ ()
⊓-mono₂ argued postulated tested tested _ _ = refl
⊓-mono₂ argued postulated tested postulated _ _ = refl
⊓-mono₂ argued postulated tested proven _ _ = refl
⊓-mono₂ argued postulated postulated open′ _ ()
⊓-mono₂ argued postulated postulated argued _ ()
⊓-mono₂ argued postulated postulated tested _ ()
⊓-mono₂ argued postulated postulated postulated _ _ = refl
⊓-mono₂ argued postulated postulated proven _ _ = refl
⊓-mono₂ argued postulated proven open′ _ ()
⊓-mono₂ argued postulated proven argued _ ()
⊓-mono₂ argued postulated proven tested _ ()
⊓-mono₂ argued postulated proven postulated _ ()
⊓-mono₂ argued postulated proven proven _ _ = refl
⊓-mono₂ argued proven open′ open′ _ _ = refl
⊓-mono₂ argued proven open′ argued _ _ = refl
⊓-mono₂ argued proven open′ tested _ _ = refl
⊓-mono₂ argued proven open′ postulated _ _ = refl
⊓-mono₂ argued proven open′ proven _ _ = refl
⊓-mono₂ argued proven argued open′ _ ()
⊓-mono₂ argued proven argued argued _ _ = refl
⊓-mono₂ argued proven argued tested _ _ = refl
⊓-mono₂ argued proven argued postulated _ _ = refl
⊓-mono₂ argued proven argued proven _ _ = refl
⊓-mono₂ argued proven tested open′ _ ()
⊓-mono₂ argued proven tested argued _ ()
⊓-mono₂ argued proven tested tested _ _ = refl
⊓-mono₂ argued proven tested postulated _ _ = refl
⊓-mono₂ argued proven tested proven _ _ = refl
⊓-mono₂ argued proven postulated open′ _ ()
⊓-mono₂ argued proven postulated argued _ ()
⊓-mono₂ argued proven postulated tested _ ()
⊓-mono₂ argued proven postulated postulated _ _ = refl
⊓-mono₂ argued proven postulated proven _ _ = refl
⊓-mono₂ argued proven proven open′ _ ()
⊓-mono₂ argued proven proven argued _ ()
⊓-mono₂ argued proven proven tested _ ()
⊓-mono₂ argued proven proven postulated _ ()
⊓-mono₂ argued proven proven proven _ _ = refl
⊓-mono₂ tested open′ open′ open′ () _
⊓-mono₂ tested open′ open′ argued () _
⊓-mono₂ tested open′ open′ tested () _
⊓-mono₂ tested open′ open′ postulated () _
⊓-mono₂ tested open′ open′ proven () _
⊓-mono₂ tested open′ argued open′ () _
⊓-mono₂ tested open′ argued argued () _
⊓-mono₂ tested open′ argued tested () _
⊓-mono₂ tested open′ argued postulated () _
⊓-mono₂ tested open′ argued proven () _
⊓-mono₂ tested open′ tested open′ () _
⊓-mono₂ tested open′ tested argued () _
⊓-mono₂ tested open′ tested tested () _
⊓-mono₂ tested open′ tested postulated () _
⊓-mono₂ tested open′ tested proven () _
⊓-mono₂ tested open′ postulated open′ () _
⊓-mono₂ tested open′ postulated argued () _
⊓-mono₂ tested open′ postulated tested () _
⊓-mono₂ tested open′ postulated postulated () _
⊓-mono₂ tested open′ postulated proven () _
⊓-mono₂ tested open′ proven open′ () _
⊓-mono₂ tested open′ proven argued () _
⊓-mono₂ tested open′ proven tested () _
⊓-mono₂ tested open′ proven postulated () _
⊓-mono₂ tested open′ proven proven () _
⊓-mono₂ tested argued open′ open′ () _
⊓-mono₂ tested argued open′ argued () _
⊓-mono₂ tested argued open′ tested () _
⊓-mono₂ tested argued open′ postulated () _
⊓-mono₂ tested argued open′ proven () _
⊓-mono₂ tested argued argued open′ () _
⊓-mono₂ tested argued argued argued () _
⊓-mono₂ tested argued argued tested () _
⊓-mono₂ tested argued argued postulated () _
⊓-mono₂ tested argued argued proven () _
⊓-mono₂ tested argued tested open′ () _
⊓-mono₂ tested argued tested argued () _
⊓-mono₂ tested argued tested tested () _
⊓-mono₂ tested argued tested postulated () _
⊓-mono₂ tested argued tested proven () _
⊓-mono₂ tested argued postulated open′ () _
⊓-mono₂ tested argued postulated argued () _
⊓-mono₂ tested argued postulated tested () _
⊓-mono₂ tested argued postulated postulated () _
⊓-mono₂ tested argued postulated proven () _
⊓-mono₂ tested argued proven open′ () _
⊓-mono₂ tested argued proven argued () _
⊓-mono₂ tested argued proven tested () _
⊓-mono₂ tested argued proven postulated () _
⊓-mono₂ tested argued proven proven () _
⊓-mono₂ tested tested open′ open′ _ _ = refl
⊓-mono₂ tested tested open′ argued _ _ = refl
⊓-mono₂ tested tested open′ tested _ _ = refl
⊓-mono₂ tested tested open′ postulated _ _ = refl
⊓-mono₂ tested tested open′ proven _ _ = refl
⊓-mono₂ tested tested argued open′ _ ()
⊓-mono₂ tested tested argued argued _ _ = refl
⊓-mono₂ tested tested argued tested _ _ = refl
⊓-mono₂ tested tested argued postulated _ _ = refl
⊓-mono₂ tested tested argued proven _ _ = refl
⊓-mono₂ tested tested tested open′ _ ()
⊓-mono₂ tested tested tested argued _ ()
⊓-mono₂ tested tested tested tested _ _ = refl
⊓-mono₂ tested tested tested postulated _ _ = refl
⊓-mono₂ tested tested tested proven _ _ = refl
⊓-mono₂ tested tested postulated open′ _ ()
⊓-mono₂ tested tested postulated argued _ ()
⊓-mono₂ tested tested postulated tested _ ()
⊓-mono₂ tested tested postulated postulated _ _ = refl
⊓-mono₂ tested tested postulated proven _ _ = refl
⊓-mono₂ tested tested proven open′ _ ()
⊓-mono₂ tested tested proven argued _ ()
⊓-mono₂ tested tested proven tested _ ()
⊓-mono₂ tested tested proven postulated _ ()
⊓-mono₂ tested tested proven proven _ _ = refl
⊓-mono₂ tested postulated open′ open′ _ _ = refl
⊓-mono₂ tested postulated open′ argued _ _ = refl
⊓-mono₂ tested postulated open′ tested _ _ = refl
⊓-mono₂ tested postulated open′ postulated _ _ = refl
⊓-mono₂ tested postulated open′ proven _ _ = refl
⊓-mono₂ tested postulated argued open′ _ ()
⊓-mono₂ tested postulated argued argued _ _ = refl
⊓-mono₂ tested postulated argued tested _ _ = refl
⊓-mono₂ tested postulated argued postulated _ _ = refl
⊓-mono₂ tested postulated argued proven _ _ = refl
⊓-mono₂ tested postulated tested open′ _ ()
⊓-mono₂ tested postulated tested argued _ ()
⊓-mono₂ tested postulated tested tested _ _ = refl
⊓-mono₂ tested postulated tested postulated _ _ = refl
⊓-mono₂ tested postulated tested proven _ _ = refl
⊓-mono₂ tested postulated postulated open′ _ ()
⊓-mono₂ tested postulated postulated argued _ ()
⊓-mono₂ tested postulated postulated tested _ ()
⊓-mono₂ tested postulated postulated postulated _ _ = refl
⊓-mono₂ tested postulated postulated proven _ _ = refl
⊓-mono₂ tested postulated proven open′ _ ()
⊓-mono₂ tested postulated proven argued _ ()
⊓-mono₂ tested postulated proven tested _ ()
⊓-mono₂ tested postulated proven postulated _ ()
⊓-mono₂ tested postulated proven proven _ _ = refl
⊓-mono₂ tested proven open′ open′ _ _ = refl
⊓-mono₂ tested proven open′ argued _ _ = refl
⊓-mono₂ tested proven open′ tested _ _ = refl
⊓-mono₂ tested proven open′ postulated _ _ = refl
⊓-mono₂ tested proven open′ proven _ _ = refl
⊓-mono₂ tested proven argued open′ _ ()
⊓-mono₂ tested proven argued argued _ _ = refl
⊓-mono₂ tested proven argued tested _ _ = refl
⊓-mono₂ tested proven argued postulated _ _ = refl
⊓-mono₂ tested proven argued proven _ _ = refl
⊓-mono₂ tested proven tested open′ _ ()
⊓-mono₂ tested proven tested argued _ ()
⊓-mono₂ tested proven tested tested _ _ = refl
⊓-mono₂ tested proven tested postulated _ _ = refl
⊓-mono₂ tested proven tested proven _ _ = refl
⊓-mono₂ tested proven postulated open′ _ ()
⊓-mono₂ tested proven postulated argued _ ()
⊓-mono₂ tested proven postulated tested _ ()
⊓-mono₂ tested proven postulated postulated _ _ = refl
⊓-mono₂ tested proven postulated proven _ _ = refl
⊓-mono₂ tested proven proven open′ _ ()
⊓-mono₂ tested proven proven argued _ ()
⊓-mono₂ tested proven proven tested _ ()
⊓-mono₂ tested proven proven postulated _ ()
⊓-mono₂ tested proven proven proven _ _ = refl
⊓-mono₂ postulated open′ open′ open′ () _
⊓-mono₂ postulated open′ open′ argued () _
⊓-mono₂ postulated open′ open′ tested () _
⊓-mono₂ postulated open′ open′ postulated () _
⊓-mono₂ postulated open′ open′ proven () _
⊓-mono₂ postulated open′ argued open′ () _
⊓-mono₂ postulated open′ argued argued () _
⊓-mono₂ postulated open′ argued tested () _
⊓-mono₂ postulated open′ argued postulated () _
⊓-mono₂ postulated open′ argued proven () _
⊓-mono₂ postulated open′ tested open′ () _
⊓-mono₂ postulated open′ tested argued () _
⊓-mono₂ postulated open′ tested tested () _
⊓-mono₂ postulated open′ tested postulated () _
⊓-mono₂ postulated open′ tested proven () _
⊓-mono₂ postulated open′ postulated open′ () _
⊓-mono₂ postulated open′ postulated argued () _
⊓-mono₂ postulated open′ postulated tested () _
⊓-mono₂ postulated open′ postulated postulated () _
⊓-mono₂ postulated open′ postulated proven () _
⊓-mono₂ postulated open′ proven open′ () _
⊓-mono₂ postulated open′ proven argued () _
⊓-mono₂ postulated open′ proven tested () _
⊓-mono₂ postulated open′ proven postulated () _
⊓-mono₂ postulated open′ proven proven () _
⊓-mono₂ postulated argued open′ open′ () _
⊓-mono₂ postulated argued open′ argued () _
⊓-mono₂ postulated argued open′ tested () _
⊓-mono₂ postulated argued open′ postulated () _
⊓-mono₂ postulated argued open′ proven () _
⊓-mono₂ postulated argued argued open′ () _
⊓-mono₂ postulated argued argued argued () _
⊓-mono₂ postulated argued argued tested () _
⊓-mono₂ postulated argued argued postulated () _
⊓-mono₂ postulated argued argued proven () _
⊓-mono₂ postulated argued tested open′ () _
⊓-mono₂ postulated argued tested argued () _
⊓-mono₂ postulated argued tested tested () _
⊓-mono₂ postulated argued tested postulated () _
⊓-mono₂ postulated argued tested proven () _
⊓-mono₂ postulated argued postulated open′ () _
⊓-mono₂ postulated argued postulated argued () _
⊓-mono₂ postulated argued postulated tested () _
⊓-mono₂ postulated argued postulated postulated () _
⊓-mono₂ postulated argued postulated proven () _
⊓-mono₂ postulated argued proven open′ () _
⊓-mono₂ postulated argued proven argued () _
⊓-mono₂ postulated argued proven tested () _
⊓-mono₂ postulated argued proven postulated () _
⊓-mono₂ postulated argued proven proven () _
⊓-mono₂ postulated tested open′ open′ () _
⊓-mono₂ postulated tested open′ argued () _
⊓-mono₂ postulated tested open′ tested () _
⊓-mono₂ postulated tested open′ postulated () _
⊓-mono₂ postulated tested open′ proven () _
⊓-mono₂ postulated tested argued open′ () _
⊓-mono₂ postulated tested argued argued () _
⊓-mono₂ postulated tested argued tested () _
⊓-mono₂ postulated tested argued postulated () _
⊓-mono₂ postulated tested argued proven () _
⊓-mono₂ postulated tested tested open′ () _
⊓-mono₂ postulated tested tested argued () _
⊓-mono₂ postulated tested tested tested () _
⊓-mono₂ postulated tested tested postulated () _
⊓-mono₂ postulated tested tested proven () _
⊓-mono₂ postulated tested postulated open′ () _
⊓-mono₂ postulated tested postulated argued () _
⊓-mono₂ postulated tested postulated tested () _
⊓-mono₂ postulated tested postulated postulated () _
⊓-mono₂ postulated tested postulated proven () _
⊓-mono₂ postulated tested proven open′ () _
⊓-mono₂ postulated tested proven argued () _
⊓-mono₂ postulated tested proven tested () _
⊓-mono₂ postulated tested proven postulated () _
⊓-mono₂ postulated tested proven proven () _
⊓-mono₂ postulated postulated open′ open′ _ _ = refl
⊓-mono₂ postulated postulated open′ argued _ _ = refl
⊓-mono₂ postulated postulated open′ tested _ _ = refl
⊓-mono₂ postulated postulated open′ postulated _ _ = refl
⊓-mono₂ postulated postulated open′ proven _ _ = refl
⊓-mono₂ postulated postulated argued open′ _ ()
⊓-mono₂ postulated postulated argued argued _ _ = refl
⊓-mono₂ postulated postulated argued tested _ _ = refl
⊓-mono₂ postulated postulated argued postulated _ _ = refl
⊓-mono₂ postulated postulated argued proven _ _ = refl
⊓-mono₂ postulated postulated tested open′ _ ()
⊓-mono₂ postulated postulated tested argued _ ()
⊓-mono₂ postulated postulated tested tested _ _ = refl
⊓-mono₂ postulated postulated tested postulated _ _ = refl
⊓-mono₂ postulated postulated tested proven _ _ = refl
⊓-mono₂ postulated postulated postulated open′ _ ()
⊓-mono₂ postulated postulated postulated argued _ ()
⊓-mono₂ postulated postulated postulated tested _ ()
⊓-mono₂ postulated postulated postulated postulated _ _ = refl
⊓-mono₂ postulated postulated postulated proven _ _ = refl
⊓-mono₂ postulated postulated proven open′ _ ()
⊓-mono₂ postulated postulated proven argued _ ()
⊓-mono₂ postulated postulated proven tested _ ()
⊓-mono₂ postulated postulated proven postulated _ ()
⊓-mono₂ postulated postulated proven proven _ _ = refl
⊓-mono₂ postulated proven open′ open′ _ _ = refl
⊓-mono₂ postulated proven open′ argued _ _ = refl
⊓-mono₂ postulated proven open′ tested _ _ = refl
⊓-mono₂ postulated proven open′ postulated _ _ = refl
⊓-mono₂ postulated proven open′ proven _ _ = refl
⊓-mono₂ postulated proven argued open′ _ ()
⊓-mono₂ postulated proven argued argued _ _ = refl
⊓-mono₂ postulated proven argued tested _ _ = refl
⊓-mono₂ postulated proven argued postulated _ _ = refl
⊓-mono₂ postulated proven argued proven _ _ = refl
⊓-mono₂ postulated proven tested open′ _ ()
⊓-mono₂ postulated proven tested argued _ ()
⊓-mono₂ postulated proven tested tested _ _ = refl
⊓-mono₂ postulated proven tested postulated _ _ = refl
⊓-mono₂ postulated proven tested proven _ _ = refl
⊓-mono₂ postulated proven postulated open′ _ ()
⊓-mono₂ postulated proven postulated argued _ ()
⊓-mono₂ postulated proven postulated tested _ ()
⊓-mono₂ postulated proven postulated postulated _ _ = refl
⊓-mono₂ postulated proven postulated proven _ _ = refl
⊓-mono₂ postulated proven proven open′ _ ()
⊓-mono₂ postulated proven proven argued _ ()
⊓-mono₂ postulated proven proven tested _ ()
⊓-mono₂ postulated proven proven postulated _ ()
⊓-mono₂ postulated proven proven proven _ _ = refl
⊓-mono₂ proven open′ open′ open′ () _
⊓-mono₂ proven open′ open′ argued () _
⊓-mono₂ proven open′ open′ tested () _
⊓-mono₂ proven open′ open′ postulated () _
⊓-mono₂ proven open′ open′ proven () _
⊓-mono₂ proven open′ argued open′ () _
⊓-mono₂ proven open′ argued argued () _
⊓-mono₂ proven open′ argued tested () _
⊓-mono₂ proven open′ argued postulated () _
⊓-mono₂ proven open′ argued proven () _
⊓-mono₂ proven open′ tested open′ () _
⊓-mono₂ proven open′ tested argued () _
⊓-mono₂ proven open′ tested tested () _
⊓-mono₂ proven open′ tested postulated () _
⊓-mono₂ proven open′ tested proven () _
⊓-mono₂ proven open′ postulated open′ () _
⊓-mono₂ proven open′ postulated argued () _
⊓-mono₂ proven open′ postulated tested () _
⊓-mono₂ proven open′ postulated postulated () _
⊓-mono₂ proven open′ postulated proven () _
⊓-mono₂ proven open′ proven open′ () _
⊓-mono₂ proven open′ proven argued () _
⊓-mono₂ proven open′ proven tested () _
⊓-mono₂ proven open′ proven postulated () _
⊓-mono₂ proven open′ proven proven () _
⊓-mono₂ proven argued open′ open′ () _
⊓-mono₂ proven argued open′ argued () _
⊓-mono₂ proven argued open′ tested () _
⊓-mono₂ proven argued open′ postulated () _
⊓-mono₂ proven argued open′ proven () _
⊓-mono₂ proven argued argued open′ () _
⊓-mono₂ proven argued argued argued () _
⊓-mono₂ proven argued argued tested () _
⊓-mono₂ proven argued argued postulated () _
⊓-mono₂ proven argued argued proven () _
⊓-mono₂ proven argued tested open′ () _
⊓-mono₂ proven argued tested argued () _
⊓-mono₂ proven argued tested tested () _
⊓-mono₂ proven argued tested postulated () _
⊓-mono₂ proven argued tested proven () _
⊓-mono₂ proven argued postulated open′ () _
⊓-mono₂ proven argued postulated argued () _
⊓-mono₂ proven argued postulated tested () _
⊓-mono₂ proven argued postulated postulated () _
⊓-mono₂ proven argued postulated proven () _
⊓-mono₂ proven argued proven open′ () _
⊓-mono₂ proven argued proven argued () _
⊓-mono₂ proven argued proven tested () _
⊓-mono₂ proven argued proven postulated () _
⊓-mono₂ proven argued proven proven () _
⊓-mono₂ proven tested open′ open′ () _
⊓-mono₂ proven tested open′ argued () _
⊓-mono₂ proven tested open′ tested () _
⊓-mono₂ proven tested open′ postulated () _
⊓-mono₂ proven tested open′ proven () _
⊓-mono₂ proven tested argued open′ () _
⊓-mono₂ proven tested argued argued () _
⊓-mono₂ proven tested argued tested () _
⊓-mono₂ proven tested argued postulated () _
⊓-mono₂ proven tested argued proven () _
⊓-mono₂ proven tested tested open′ () _
⊓-mono₂ proven tested tested argued () _
⊓-mono₂ proven tested tested tested () _
⊓-mono₂ proven tested tested postulated () _
⊓-mono₂ proven tested tested proven () _
⊓-mono₂ proven tested postulated open′ () _
⊓-mono₂ proven tested postulated argued () _
⊓-mono₂ proven tested postulated tested () _
⊓-mono₂ proven tested postulated postulated () _
⊓-mono₂ proven tested postulated proven () _
⊓-mono₂ proven tested proven open′ () _
⊓-mono₂ proven tested proven argued () _
⊓-mono₂ proven tested proven tested () _
⊓-mono₂ proven tested proven postulated () _
⊓-mono₂ proven tested proven proven () _
⊓-mono₂ proven postulated open′ open′ () _
⊓-mono₂ proven postulated open′ argued () _
⊓-mono₂ proven postulated open′ tested () _
⊓-mono₂ proven postulated open′ postulated () _
⊓-mono₂ proven postulated open′ proven () _
⊓-mono₂ proven postulated argued open′ () _
⊓-mono₂ proven postulated argued argued () _
⊓-mono₂ proven postulated argued tested () _
⊓-mono₂ proven postulated argued postulated () _
⊓-mono₂ proven postulated argued proven () _
⊓-mono₂ proven postulated tested open′ () _
⊓-mono₂ proven postulated tested argued () _
⊓-mono₂ proven postulated tested tested () _
⊓-mono₂ proven postulated tested postulated () _
⊓-mono₂ proven postulated tested proven () _
⊓-mono₂ proven postulated postulated open′ () _
⊓-mono₂ proven postulated postulated argued () _
⊓-mono₂ proven postulated postulated tested () _
⊓-mono₂ proven postulated postulated postulated () _
⊓-mono₂ proven postulated postulated proven () _
⊓-mono₂ proven postulated proven open′ () _
⊓-mono₂ proven postulated proven argued () _
⊓-mono₂ proven postulated proven tested () _
⊓-mono₂ proven postulated proven postulated () _
⊓-mono₂ proven postulated proven proven () _
⊓-mono₂ proven proven open′ open′ _ _ = refl
⊓-mono₂ proven proven open′ argued _ _ = refl
⊓-mono₂ proven proven open′ tested _ _ = refl
⊓-mono₂ proven proven open′ postulated _ _ = refl
⊓-mono₂ proven proven open′ proven _ _ = refl
⊓-mono₂ proven proven argued open′ _ ()
⊓-mono₂ proven proven argued argued _ _ = refl
⊓-mono₂ proven proven argued tested _ _ = refl
⊓-mono₂ proven proven argued postulated _ _ = refl
⊓-mono₂ proven proven argued proven _ _ = refl
⊓-mono₂ proven proven tested open′ _ ()
⊓-mono₂ proven proven tested argued _ ()
⊓-mono₂ proven proven tested tested _ _ = refl
⊓-mono₂ proven proven tested postulated _ _ = refl
⊓-mono₂ proven proven tested proven _ _ = refl
⊓-mono₂ proven proven postulated open′ _ ()
⊓-mono₂ proven proven postulated argued _ ()
⊓-mono₂ proven proven postulated tested _ ()
⊓-mono₂ proven proven postulated postulated _ _ = refl
⊓-mono₂ proven proven postulated proven _ _ = refl
⊓-mono₂ proven proven proven open′ _ ()
⊓-mono₂ proven proven proven argued _ ()
⊓-mono₂ proven proven proven tested _ ()
⊓-mono₂ proven proven proven postulated _ ()
⊓-mono₂ proven proven proven proven _ _ = refl

⊔-mono₂ : ∀ a b c d → a ≤ b → c ≤ d → a ⊔ c ≤ b ⊔ d
⊔-mono₂ open′ open′ open′ open′ _ _ = refl
⊔-mono₂ open′ open′ open′ argued _ _ = refl
⊔-mono₂ open′ open′ open′ tested _ _ = refl
⊔-mono₂ open′ open′ open′ postulated _ _ = refl
⊔-mono₂ open′ open′ open′ proven _ _ = refl
⊔-mono₂ open′ open′ argued open′ _ ()
⊔-mono₂ open′ open′ argued argued _ _ = refl
⊔-mono₂ open′ open′ argued tested _ _ = refl
⊔-mono₂ open′ open′ argued postulated _ _ = refl
⊔-mono₂ open′ open′ argued proven _ _ = refl
⊔-mono₂ open′ open′ tested open′ _ ()
⊔-mono₂ open′ open′ tested argued _ ()
⊔-mono₂ open′ open′ tested tested _ _ = refl
⊔-mono₂ open′ open′ tested postulated _ _ = refl
⊔-mono₂ open′ open′ tested proven _ _ = refl
⊔-mono₂ open′ open′ postulated open′ _ ()
⊔-mono₂ open′ open′ postulated argued _ ()
⊔-mono₂ open′ open′ postulated tested _ ()
⊔-mono₂ open′ open′ postulated postulated _ _ = refl
⊔-mono₂ open′ open′ postulated proven _ _ = refl
⊔-mono₂ open′ open′ proven open′ _ ()
⊔-mono₂ open′ open′ proven argued _ ()
⊔-mono₂ open′ open′ proven tested _ ()
⊔-mono₂ open′ open′ proven postulated _ ()
⊔-mono₂ open′ open′ proven proven _ _ = refl
⊔-mono₂ open′ argued open′ open′ _ _ = refl
⊔-mono₂ open′ argued open′ argued _ _ = refl
⊔-mono₂ open′ argued open′ tested _ _ = refl
⊔-mono₂ open′ argued open′ postulated _ _ = refl
⊔-mono₂ open′ argued open′ proven _ _ = refl
⊔-mono₂ open′ argued argued open′ _ ()
⊔-mono₂ open′ argued argued argued _ _ = refl
⊔-mono₂ open′ argued argued tested _ _ = refl
⊔-mono₂ open′ argued argued postulated _ _ = refl
⊔-mono₂ open′ argued argued proven _ _ = refl
⊔-mono₂ open′ argued tested open′ _ ()
⊔-mono₂ open′ argued tested argued _ ()
⊔-mono₂ open′ argued tested tested _ _ = refl
⊔-mono₂ open′ argued tested postulated _ _ = refl
⊔-mono₂ open′ argued tested proven _ _ = refl
⊔-mono₂ open′ argued postulated open′ _ ()
⊔-mono₂ open′ argued postulated argued _ ()
⊔-mono₂ open′ argued postulated tested _ ()
⊔-mono₂ open′ argued postulated postulated _ _ = refl
⊔-mono₂ open′ argued postulated proven _ _ = refl
⊔-mono₂ open′ argued proven open′ _ ()
⊔-mono₂ open′ argued proven argued _ ()
⊔-mono₂ open′ argued proven tested _ ()
⊔-mono₂ open′ argued proven postulated _ ()
⊔-mono₂ open′ argued proven proven _ _ = refl
⊔-mono₂ open′ tested open′ open′ _ _ = refl
⊔-mono₂ open′ tested open′ argued _ _ = refl
⊔-mono₂ open′ tested open′ tested _ _ = refl
⊔-mono₂ open′ tested open′ postulated _ _ = refl
⊔-mono₂ open′ tested open′ proven _ _ = refl
⊔-mono₂ open′ tested argued open′ _ ()
⊔-mono₂ open′ tested argued argued _ _ = refl
⊔-mono₂ open′ tested argued tested _ _ = refl
⊔-mono₂ open′ tested argued postulated _ _ = refl
⊔-mono₂ open′ tested argued proven _ _ = refl
⊔-mono₂ open′ tested tested open′ _ ()
⊔-mono₂ open′ tested tested argued _ ()
⊔-mono₂ open′ tested tested tested _ _ = refl
⊔-mono₂ open′ tested tested postulated _ _ = refl
⊔-mono₂ open′ tested tested proven _ _ = refl
⊔-mono₂ open′ tested postulated open′ _ ()
⊔-mono₂ open′ tested postulated argued _ ()
⊔-mono₂ open′ tested postulated tested _ ()
⊔-mono₂ open′ tested postulated postulated _ _ = refl
⊔-mono₂ open′ tested postulated proven _ _ = refl
⊔-mono₂ open′ tested proven open′ _ ()
⊔-mono₂ open′ tested proven argued _ ()
⊔-mono₂ open′ tested proven tested _ ()
⊔-mono₂ open′ tested proven postulated _ ()
⊔-mono₂ open′ tested proven proven _ _ = refl
⊔-mono₂ open′ postulated open′ open′ _ _ = refl
⊔-mono₂ open′ postulated open′ argued _ _ = refl
⊔-mono₂ open′ postulated open′ tested _ _ = refl
⊔-mono₂ open′ postulated open′ postulated _ _ = refl
⊔-mono₂ open′ postulated open′ proven _ _ = refl
⊔-mono₂ open′ postulated argued open′ _ ()
⊔-mono₂ open′ postulated argued argued _ _ = refl
⊔-mono₂ open′ postulated argued tested _ _ = refl
⊔-mono₂ open′ postulated argued postulated _ _ = refl
⊔-mono₂ open′ postulated argued proven _ _ = refl
⊔-mono₂ open′ postulated tested open′ _ ()
⊔-mono₂ open′ postulated tested argued _ ()
⊔-mono₂ open′ postulated tested tested _ _ = refl
⊔-mono₂ open′ postulated tested postulated _ _ = refl
⊔-mono₂ open′ postulated tested proven _ _ = refl
⊔-mono₂ open′ postulated postulated open′ _ ()
⊔-mono₂ open′ postulated postulated argued _ ()
⊔-mono₂ open′ postulated postulated tested _ ()
⊔-mono₂ open′ postulated postulated postulated _ _ = refl
⊔-mono₂ open′ postulated postulated proven _ _ = refl
⊔-mono₂ open′ postulated proven open′ _ ()
⊔-mono₂ open′ postulated proven argued _ ()
⊔-mono₂ open′ postulated proven tested _ ()
⊔-mono₂ open′ postulated proven postulated _ ()
⊔-mono₂ open′ postulated proven proven _ _ = refl
⊔-mono₂ open′ proven open′ open′ _ _ = refl
⊔-mono₂ open′ proven open′ argued _ _ = refl
⊔-mono₂ open′ proven open′ tested _ _ = refl
⊔-mono₂ open′ proven open′ postulated _ _ = refl
⊔-mono₂ open′ proven open′ proven _ _ = refl
⊔-mono₂ open′ proven argued open′ _ ()
⊔-mono₂ open′ proven argued argued _ _ = refl
⊔-mono₂ open′ proven argued tested _ _ = refl
⊔-mono₂ open′ proven argued postulated _ _ = refl
⊔-mono₂ open′ proven argued proven _ _ = refl
⊔-mono₂ open′ proven tested open′ _ ()
⊔-mono₂ open′ proven tested argued _ ()
⊔-mono₂ open′ proven tested tested _ _ = refl
⊔-mono₂ open′ proven tested postulated _ _ = refl
⊔-mono₂ open′ proven tested proven _ _ = refl
⊔-mono₂ open′ proven postulated open′ _ ()
⊔-mono₂ open′ proven postulated argued _ ()
⊔-mono₂ open′ proven postulated tested _ ()
⊔-mono₂ open′ proven postulated postulated _ _ = refl
⊔-mono₂ open′ proven postulated proven _ _ = refl
⊔-mono₂ open′ proven proven open′ _ ()
⊔-mono₂ open′ proven proven argued _ ()
⊔-mono₂ open′ proven proven tested _ ()
⊔-mono₂ open′ proven proven postulated _ ()
⊔-mono₂ open′ proven proven proven _ _ = refl
⊔-mono₂ argued open′ open′ open′ () _
⊔-mono₂ argued open′ open′ argued () _
⊔-mono₂ argued open′ open′ tested () _
⊔-mono₂ argued open′ open′ postulated () _
⊔-mono₂ argued open′ open′ proven () _
⊔-mono₂ argued open′ argued open′ () _
⊔-mono₂ argued open′ argued argued () _
⊔-mono₂ argued open′ argued tested () _
⊔-mono₂ argued open′ argued postulated () _
⊔-mono₂ argued open′ argued proven () _
⊔-mono₂ argued open′ tested open′ () _
⊔-mono₂ argued open′ tested argued () _
⊔-mono₂ argued open′ tested tested () _
⊔-mono₂ argued open′ tested postulated () _
⊔-mono₂ argued open′ tested proven () _
⊔-mono₂ argued open′ postulated open′ () _
⊔-mono₂ argued open′ postulated argued () _
⊔-mono₂ argued open′ postulated tested () _
⊔-mono₂ argued open′ postulated postulated () _
⊔-mono₂ argued open′ postulated proven () _
⊔-mono₂ argued open′ proven open′ () _
⊔-mono₂ argued open′ proven argued () _
⊔-mono₂ argued open′ proven tested () _
⊔-mono₂ argued open′ proven postulated () _
⊔-mono₂ argued open′ proven proven () _
⊔-mono₂ argued argued open′ open′ _ _ = refl
⊔-mono₂ argued argued open′ argued _ _ = refl
⊔-mono₂ argued argued open′ tested _ _ = refl
⊔-mono₂ argued argued open′ postulated _ _ = refl
⊔-mono₂ argued argued open′ proven _ _ = refl
⊔-mono₂ argued argued argued open′ _ ()
⊔-mono₂ argued argued argued argued _ _ = refl
⊔-mono₂ argued argued argued tested _ _ = refl
⊔-mono₂ argued argued argued postulated _ _ = refl
⊔-mono₂ argued argued argued proven _ _ = refl
⊔-mono₂ argued argued tested open′ _ ()
⊔-mono₂ argued argued tested argued _ ()
⊔-mono₂ argued argued tested tested _ _ = refl
⊔-mono₂ argued argued tested postulated _ _ = refl
⊔-mono₂ argued argued tested proven _ _ = refl
⊔-mono₂ argued argued postulated open′ _ ()
⊔-mono₂ argued argued postulated argued _ ()
⊔-mono₂ argued argued postulated tested _ ()
⊔-mono₂ argued argued postulated postulated _ _ = refl
⊔-mono₂ argued argued postulated proven _ _ = refl
⊔-mono₂ argued argued proven open′ _ ()
⊔-mono₂ argued argued proven argued _ ()
⊔-mono₂ argued argued proven tested _ ()
⊔-mono₂ argued argued proven postulated _ ()
⊔-mono₂ argued argued proven proven _ _ = refl
⊔-mono₂ argued tested open′ open′ _ _ = refl
⊔-mono₂ argued tested open′ argued _ _ = refl
⊔-mono₂ argued tested open′ tested _ _ = refl
⊔-mono₂ argued tested open′ postulated _ _ = refl
⊔-mono₂ argued tested open′ proven _ _ = refl
⊔-mono₂ argued tested argued open′ _ ()
⊔-mono₂ argued tested argued argued _ _ = refl
⊔-mono₂ argued tested argued tested _ _ = refl
⊔-mono₂ argued tested argued postulated _ _ = refl
⊔-mono₂ argued tested argued proven _ _ = refl
⊔-mono₂ argued tested tested open′ _ ()
⊔-mono₂ argued tested tested argued _ ()
⊔-mono₂ argued tested tested tested _ _ = refl
⊔-mono₂ argued tested tested postulated _ _ = refl
⊔-mono₂ argued tested tested proven _ _ = refl
⊔-mono₂ argued tested postulated open′ _ ()
⊔-mono₂ argued tested postulated argued _ ()
⊔-mono₂ argued tested postulated tested _ ()
⊔-mono₂ argued tested postulated postulated _ _ = refl
⊔-mono₂ argued tested postulated proven _ _ = refl
⊔-mono₂ argued tested proven open′ _ ()
⊔-mono₂ argued tested proven argued _ ()
⊔-mono₂ argued tested proven tested _ ()
⊔-mono₂ argued tested proven postulated _ ()
⊔-mono₂ argued tested proven proven _ _ = refl
⊔-mono₂ argued postulated open′ open′ _ _ = refl
⊔-mono₂ argued postulated open′ argued _ _ = refl
⊔-mono₂ argued postulated open′ tested _ _ = refl
⊔-mono₂ argued postulated open′ postulated _ _ = refl
⊔-mono₂ argued postulated open′ proven _ _ = refl
⊔-mono₂ argued postulated argued open′ _ ()
⊔-mono₂ argued postulated argued argued _ _ = refl
⊔-mono₂ argued postulated argued tested _ _ = refl
⊔-mono₂ argued postulated argued postulated _ _ = refl
⊔-mono₂ argued postulated argued proven _ _ = refl
⊔-mono₂ argued postulated tested open′ _ ()
⊔-mono₂ argued postulated tested argued _ ()
⊔-mono₂ argued postulated tested tested _ _ = refl
⊔-mono₂ argued postulated tested postulated _ _ = refl
⊔-mono₂ argued postulated tested proven _ _ = refl
⊔-mono₂ argued postulated postulated open′ _ ()
⊔-mono₂ argued postulated postulated argued _ ()
⊔-mono₂ argued postulated postulated tested _ ()
⊔-mono₂ argued postulated postulated postulated _ _ = refl
⊔-mono₂ argued postulated postulated proven _ _ = refl
⊔-mono₂ argued postulated proven open′ _ ()
⊔-mono₂ argued postulated proven argued _ ()
⊔-mono₂ argued postulated proven tested _ ()
⊔-mono₂ argued postulated proven postulated _ ()
⊔-mono₂ argued postulated proven proven _ _ = refl
⊔-mono₂ argued proven open′ open′ _ _ = refl
⊔-mono₂ argued proven open′ argued _ _ = refl
⊔-mono₂ argued proven open′ tested _ _ = refl
⊔-mono₂ argued proven open′ postulated _ _ = refl
⊔-mono₂ argued proven open′ proven _ _ = refl
⊔-mono₂ argued proven argued open′ _ ()
⊔-mono₂ argued proven argued argued _ _ = refl
⊔-mono₂ argued proven argued tested _ _ = refl
⊔-mono₂ argued proven argued postulated _ _ = refl
⊔-mono₂ argued proven argued proven _ _ = refl
⊔-mono₂ argued proven tested open′ _ ()
⊔-mono₂ argued proven tested argued _ ()
⊔-mono₂ argued proven tested tested _ _ = refl
⊔-mono₂ argued proven tested postulated _ _ = refl
⊔-mono₂ argued proven tested proven _ _ = refl
⊔-mono₂ argued proven postulated open′ _ ()
⊔-mono₂ argued proven postulated argued _ ()
⊔-mono₂ argued proven postulated tested _ ()
⊔-mono₂ argued proven postulated postulated _ _ = refl
⊔-mono₂ argued proven postulated proven _ _ = refl
⊔-mono₂ argued proven proven open′ _ ()
⊔-mono₂ argued proven proven argued _ ()
⊔-mono₂ argued proven proven tested _ ()
⊔-mono₂ argued proven proven postulated _ ()
⊔-mono₂ argued proven proven proven _ _ = refl
⊔-mono₂ tested open′ open′ open′ () _
⊔-mono₂ tested open′ open′ argued () _
⊔-mono₂ tested open′ open′ tested () _
⊔-mono₂ tested open′ open′ postulated () _
⊔-mono₂ tested open′ open′ proven () _
⊔-mono₂ tested open′ argued open′ () _
⊔-mono₂ tested open′ argued argued () _
⊔-mono₂ tested open′ argued tested () _
⊔-mono₂ tested open′ argued postulated () _
⊔-mono₂ tested open′ argued proven () _
⊔-mono₂ tested open′ tested open′ () _
⊔-mono₂ tested open′ tested argued () _
⊔-mono₂ tested open′ tested tested () _
⊔-mono₂ tested open′ tested postulated () _
⊔-mono₂ tested open′ tested proven () _
⊔-mono₂ tested open′ postulated open′ () _
⊔-mono₂ tested open′ postulated argued () _
⊔-mono₂ tested open′ postulated tested () _
⊔-mono₂ tested open′ postulated postulated () _
⊔-mono₂ tested open′ postulated proven () _
⊔-mono₂ tested open′ proven open′ () _
⊔-mono₂ tested open′ proven argued () _
⊔-mono₂ tested open′ proven tested () _
⊔-mono₂ tested open′ proven postulated () _
⊔-mono₂ tested open′ proven proven () _
⊔-mono₂ tested argued open′ open′ () _
⊔-mono₂ tested argued open′ argued () _
⊔-mono₂ tested argued open′ tested () _
⊔-mono₂ tested argued open′ postulated () _
⊔-mono₂ tested argued open′ proven () _
⊔-mono₂ tested argued argued open′ () _
⊔-mono₂ tested argued argued argued () _
⊔-mono₂ tested argued argued tested () _
⊔-mono₂ tested argued argued postulated () _
⊔-mono₂ tested argued argued proven () _
⊔-mono₂ tested argued tested open′ () _
⊔-mono₂ tested argued tested argued () _
⊔-mono₂ tested argued tested tested () _
⊔-mono₂ tested argued tested postulated () _
⊔-mono₂ tested argued tested proven () _
⊔-mono₂ tested argued postulated open′ () _
⊔-mono₂ tested argued postulated argued () _
⊔-mono₂ tested argued postulated tested () _
⊔-mono₂ tested argued postulated postulated () _
⊔-mono₂ tested argued postulated proven () _
⊔-mono₂ tested argued proven open′ () _
⊔-mono₂ tested argued proven argued () _
⊔-mono₂ tested argued proven tested () _
⊔-mono₂ tested argued proven postulated () _
⊔-mono₂ tested argued proven proven () _
⊔-mono₂ tested tested open′ open′ _ _ = refl
⊔-mono₂ tested tested open′ argued _ _ = refl
⊔-mono₂ tested tested open′ tested _ _ = refl
⊔-mono₂ tested tested open′ postulated _ _ = refl
⊔-mono₂ tested tested open′ proven _ _ = refl
⊔-mono₂ tested tested argued open′ _ ()
⊔-mono₂ tested tested argued argued _ _ = refl
⊔-mono₂ tested tested argued tested _ _ = refl
⊔-mono₂ tested tested argued postulated _ _ = refl
⊔-mono₂ tested tested argued proven _ _ = refl
⊔-mono₂ tested tested tested open′ _ ()
⊔-mono₂ tested tested tested argued _ ()
⊔-mono₂ tested tested tested tested _ _ = refl
⊔-mono₂ tested tested tested postulated _ _ = refl
⊔-mono₂ tested tested tested proven _ _ = refl
⊔-mono₂ tested tested postulated open′ _ ()
⊔-mono₂ tested tested postulated argued _ ()
⊔-mono₂ tested tested postulated tested _ ()
⊔-mono₂ tested tested postulated postulated _ _ = refl
⊔-mono₂ tested tested postulated proven _ _ = refl
⊔-mono₂ tested tested proven open′ _ ()
⊔-mono₂ tested tested proven argued _ ()
⊔-mono₂ tested tested proven tested _ ()
⊔-mono₂ tested tested proven postulated _ ()
⊔-mono₂ tested tested proven proven _ _ = refl
⊔-mono₂ tested postulated open′ open′ _ _ = refl
⊔-mono₂ tested postulated open′ argued _ _ = refl
⊔-mono₂ tested postulated open′ tested _ _ = refl
⊔-mono₂ tested postulated open′ postulated _ _ = refl
⊔-mono₂ tested postulated open′ proven _ _ = refl
⊔-mono₂ tested postulated argued open′ _ ()
⊔-mono₂ tested postulated argued argued _ _ = refl
⊔-mono₂ tested postulated argued tested _ _ = refl
⊔-mono₂ tested postulated argued postulated _ _ = refl
⊔-mono₂ tested postulated argued proven _ _ = refl
⊔-mono₂ tested postulated tested open′ _ ()
⊔-mono₂ tested postulated tested argued _ ()
⊔-mono₂ tested postulated tested tested _ _ = refl
⊔-mono₂ tested postulated tested postulated _ _ = refl
⊔-mono₂ tested postulated tested proven _ _ = refl
⊔-mono₂ tested postulated postulated open′ _ ()
⊔-mono₂ tested postulated postulated argued _ ()
⊔-mono₂ tested postulated postulated tested _ ()
⊔-mono₂ tested postulated postulated postulated _ _ = refl
⊔-mono₂ tested postulated postulated proven _ _ = refl
⊔-mono₂ tested postulated proven open′ _ ()
⊔-mono₂ tested postulated proven argued _ ()
⊔-mono₂ tested postulated proven tested _ ()
⊔-mono₂ tested postulated proven postulated _ ()
⊔-mono₂ tested postulated proven proven _ _ = refl
⊔-mono₂ tested proven open′ open′ _ _ = refl
⊔-mono₂ tested proven open′ argued _ _ = refl
⊔-mono₂ tested proven open′ tested _ _ = refl
⊔-mono₂ tested proven open′ postulated _ _ = refl
⊔-mono₂ tested proven open′ proven _ _ = refl
⊔-mono₂ tested proven argued open′ _ ()
⊔-mono₂ tested proven argued argued _ _ = refl
⊔-mono₂ tested proven argued tested _ _ = refl
⊔-mono₂ tested proven argued postulated _ _ = refl
⊔-mono₂ tested proven argued proven _ _ = refl
⊔-mono₂ tested proven tested open′ _ ()
⊔-mono₂ tested proven tested argued _ ()
⊔-mono₂ tested proven tested tested _ _ = refl
⊔-mono₂ tested proven tested postulated _ _ = refl
⊔-mono₂ tested proven tested proven _ _ = refl
⊔-mono₂ tested proven postulated open′ _ ()
⊔-mono₂ tested proven postulated argued _ ()
⊔-mono₂ tested proven postulated tested _ ()
⊔-mono₂ tested proven postulated postulated _ _ = refl
⊔-mono₂ tested proven postulated proven _ _ = refl
⊔-mono₂ tested proven proven open′ _ ()
⊔-mono₂ tested proven proven argued _ ()
⊔-mono₂ tested proven proven tested _ ()
⊔-mono₂ tested proven proven postulated _ ()
⊔-mono₂ tested proven proven proven _ _ = refl
⊔-mono₂ postulated open′ open′ open′ () _
⊔-mono₂ postulated open′ open′ argued () _
⊔-mono₂ postulated open′ open′ tested () _
⊔-mono₂ postulated open′ open′ postulated () _
⊔-mono₂ postulated open′ open′ proven () _
⊔-mono₂ postulated open′ argued open′ () _
⊔-mono₂ postulated open′ argued argued () _
⊔-mono₂ postulated open′ argued tested () _
⊔-mono₂ postulated open′ argued postulated () _
⊔-mono₂ postulated open′ argued proven () _
⊔-mono₂ postulated open′ tested open′ () _
⊔-mono₂ postulated open′ tested argued () _
⊔-mono₂ postulated open′ tested tested () _
⊔-mono₂ postulated open′ tested postulated () _
⊔-mono₂ postulated open′ tested proven () _
⊔-mono₂ postulated open′ postulated open′ () _
⊔-mono₂ postulated open′ postulated argued () _
⊔-mono₂ postulated open′ postulated tested () _
⊔-mono₂ postulated open′ postulated postulated () _
⊔-mono₂ postulated open′ postulated proven () _
⊔-mono₂ postulated open′ proven open′ () _
⊔-mono₂ postulated open′ proven argued () _
⊔-mono₂ postulated open′ proven tested () _
⊔-mono₂ postulated open′ proven postulated () _
⊔-mono₂ postulated open′ proven proven () _
⊔-mono₂ postulated argued open′ open′ () _
⊔-mono₂ postulated argued open′ argued () _
⊔-mono₂ postulated argued open′ tested () _
⊔-mono₂ postulated argued open′ postulated () _
⊔-mono₂ postulated argued open′ proven () _
⊔-mono₂ postulated argued argued open′ () _
⊔-mono₂ postulated argued argued argued () _
⊔-mono₂ postulated argued argued tested () _
⊔-mono₂ postulated argued argued postulated () _
⊔-mono₂ postulated argued argued proven () _
⊔-mono₂ postulated argued tested open′ () _
⊔-mono₂ postulated argued tested argued () _
⊔-mono₂ postulated argued tested tested () _
⊔-mono₂ postulated argued tested postulated () _
⊔-mono₂ postulated argued tested proven () _
⊔-mono₂ postulated argued postulated open′ () _
⊔-mono₂ postulated argued postulated argued () _
⊔-mono₂ postulated argued postulated tested () _
⊔-mono₂ postulated argued postulated postulated () _
⊔-mono₂ postulated argued postulated proven () _
⊔-mono₂ postulated argued proven open′ () _
⊔-mono₂ postulated argued proven argued () _
⊔-mono₂ postulated argued proven tested () _
⊔-mono₂ postulated argued proven postulated () _
⊔-mono₂ postulated argued proven proven () _
⊔-mono₂ postulated tested open′ open′ () _
⊔-mono₂ postulated tested open′ argued () _
⊔-mono₂ postulated tested open′ tested () _
⊔-mono₂ postulated tested open′ postulated () _
⊔-mono₂ postulated tested open′ proven () _
⊔-mono₂ postulated tested argued open′ () _
⊔-mono₂ postulated tested argued argued () _
⊔-mono₂ postulated tested argued tested () _
⊔-mono₂ postulated tested argued postulated () _
⊔-mono₂ postulated tested argued proven () _
⊔-mono₂ postulated tested tested open′ () _
⊔-mono₂ postulated tested tested argued () _
⊔-mono₂ postulated tested tested tested () _
⊔-mono₂ postulated tested tested postulated () _
⊔-mono₂ postulated tested tested proven () _
⊔-mono₂ postulated tested postulated open′ () _
⊔-mono₂ postulated tested postulated argued () _
⊔-mono₂ postulated tested postulated tested () _
⊔-mono₂ postulated tested postulated postulated () _
⊔-mono₂ postulated tested postulated proven () _
⊔-mono₂ postulated tested proven open′ () _
⊔-mono₂ postulated tested proven argued () _
⊔-mono₂ postulated tested proven tested () _
⊔-mono₂ postulated tested proven postulated () _
⊔-mono₂ postulated tested proven proven () _
⊔-mono₂ postulated postulated open′ open′ _ _ = refl
⊔-mono₂ postulated postulated open′ argued _ _ = refl
⊔-mono₂ postulated postulated open′ tested _ _ = refl
⊔-mono₂ postulated postulated open′ postulated _ _ = refl
⊔-mono₂ postulated postulated open′ proven _ _ = refl
⊔-mono₂ postulated postulated argued open′ _ ()
⊔-mono₂ postulated postulated argued argued _ _ = refl
⊔-mono₂ postulated postulated argued tested _ _ = refl
⊔-mono₂ postulated postulated argued postulated _ _ = refl
⊔-mono₂ postulated postulated argued proven _ _ = refl
⊔-mono₂ postulated postulated tested open′ _ ()
⊔-mono₂ postulated postulated tested argued _ ()
⊔-mono₂ postulated postulated tested tested _ _ = refl
⊔-mono₂ postulated postulated tested postulated _ _ = refl
⊔-mono₂ postulated postulated tested proven _ _ = refl
⊔-mono₂ postulated postulated postulated open′ _ ()
⊔-mono₂ postulated postulated postulated argued _ ()
⊔-mono₂ postulated postulated postulated tested _ ()
⊔-mono₂ postulated postulated postulated postulated _ _ = refl
⊔-mono₂ postulated postulated postulated proven _ _ = refl
⊔-mono₂ postulated postulated proven open′ _ ()
⊔-mono₂ postulated postulated proven argued _ ()
⊔-mono₂ postulated postulated proven tested _ ()
⊔-mono₂ postulated postulated proven postulated _ ()
⊔-mono₂ postulated postulated proven proven _ _ = refl
⊔-mono₂ postulated proven open′ open′ _ _ = refl
⊔-mono₂ postulated proven open′ argued _ _ = refl
⊔-mono₂ postulated proven open′ tested _ _ = refl
⊔-mono₂ postulated proven open′ postulated _ _ = refl
⊔-mono₂ postulated proven open′ proven _ _ = refl
⊔-mono₂ postulated proven argued open′ _ ()
⊔-mono₂ postulated proven argued argued _ _ = refl
⊔-mono₂ postulated proven argued tested _ _ = refl
⊔-mono₂ postulated proven argued postulated _ _ = refl
⊔-mono₂ postulated proven argued proven _ _ = refl
⊔-mono₂ postulated proven tested open′ _ ()
⊔-mono₂ postulated proven tested argued _ ()
⊔-mono₂ postulated proven tested tested _ _ = refl
⊔-mono₂ postulated proven tested postulated _ _ = refl
⊔-mono₂ postulated proven tested proven _ _ = refl
⊔-mono₂ postulated proven postulated open′ _ ()
⊔-mono₂ postulated proven postulated argued _ ()
⊔-mono₂ postulated proven postulated tested _ ()
⊔-mono₂ postulated proven postulated postulated _ _ = refl
⊔-mono₂ postulated proven postulated proven _ _ = refl
⊔-mono₂ postulated proven proven open′ _ ()
⊔-mono₂ postulated proven proven argued _ ()
⊔-mono₂ postulated proven proven tested _ ()
⊔-mono₂ postulated proven proven postulated _ ()
⊔-mono₂ postulated proven proven proven _ _ = refl
⊔-mono₂ proven open′ open′ open′ () _
⊔-mono₂ proven open′ open′ argued () _
⊔-mono₂ proven open′ open′ tested () _
⊔-mono₂ proven open′ open′ postulated () _
⊔-mono₂ proven open′ open′ proven () _
⊔-mono₂ proven open′ argued open′ () _
⊔-mono₂ proven open′ argued argued () _
⊔-mono₂ proven open′ argued tested () _
⊔-mono₂ proven open′ argued postulated () _
⊔-mono₂ proven open′ argued proven () _
⊔-mono₂ proven open′ tested open′ () _
⊔-mono₂ proven open′ tested argued () _
⊔-mono₂ proven open′ tested tested () _
⊔-mono₂ proven open′ tested postulated () _
⊔-mono₂ proven open′ tested proven () _
⊔-mono₂ proven open′ postulated open′ () _
⊔-mono₂ proven open′ postulated argued () _
⊔-mono₂ proven open′ postulated tested () _
⊔-mono₂ proven open′ postulated postulated () _
⊔-mono₂ proven open′ postulated proven () _
⊔-mono₂ proven open′ proven open′ () _
⊔-mono₂ proven open′ proven argued () _
⊔-mono₂ proven open′ proven tested () _
⊔-mono₂ proven open′ proven postulated () _
⊔-mono₂ proven open′ proven proven () _
⊔-mono₂ proven argued open′ open′ () _
⊔-mono₂ proven argued open′ argued () _
⊔-mono₂ proven argued open′ tested () _
⊔-mono₂ proven argued open′ postulated () _
⊔-mono₂ proven argued open′ proven () _
⊔-mono₂ proven argued argued open′ () _
⊔-mono₂ proven argued argued argued () _
⊔-mono₂ proven argued argued tested () _
⊔-mono₂ proven argued argued postulated () _
⊔-mono₂ proven argued argued proven () _
⊔-mono₂ proven argued tested open′ () _
⊔-mono₂ proven argued tested argued () _
⊔-mono₂ proven argued tested tested () _
⊔-mono₂ proven argued tested postulated () _
⊔-mono₂ proven argued tested proven () _
⊔-mono₂ proven argued postulated open′ () _
⊔-mono₂ proven argued postulated argued () _
⊔-mono₂ proven argued postulated tested () _
⊔-mono₂ proven argued postulated postulated () _
⊔-mono₂ proven argued postulated proven () _
⊔-mono₂ proven argued proven open′ () _
⊔-mono₂ proven argued proven argued () _
⊔-mono₂ proven argued proven tested () _
⊔-mono₂ proven argued proven postulated () _
⊔-mono₂ proven argued proven proven () _
⊔-mono₂ proven tested open′ open′ () _
⊔-mono₂ proven tested open′ argued () _
⊔-mono₂ proven tested open′ tested () _
⊔-mono₂ proven tested open′ postulated () _
⊔-mono₂ proven tested open′ proven () _
⊔-mono₂ proven tested argued open′ () _
⊔-mono₂ proven tested argued argued () _
⊔-mono₂ proven tested argued tested () _
⊔-mono₂ proven tested argued postulated () _
⊔-mono₂ proven tested argued proven () _
⊔-mono₂ proven tested tested open′ () _
⊔-mono₂ proven tested tested argued () _
⊔-mono₂ proven tested tested tested () _
⊔-mono₂ proven tested tested postulated () _
⊔-mono₂ proven tested tested proven () _
⊔-mono₂ proven tested postulated open′ () _
⊔-mono₂ proven tested postulated argued () _
⊔-mono₂ proven tested postulated tested () _
⊔-mono₂ proven tested postulated postulated () _
⊔-mono₂ proven tested postulated proven () _
⊔-mono₂ proven tested proven open′ () _
⊔-mono₂ proven tested proven argued () _
⊔-mono₂ proven tested proven tested () _
⊔-mono₂ proven tested proven postulated () _
⊔-mono₂ proven tested proven proven () _
⊔-mono₂ proven postulated open′ open′ () _
⊔-mono₂ proven postulated open′ argued () _
⊔-mono₂ proven postulated open′ tested () _
⊔-mono₂ proven postulated open′ postulated () _
⊔-mono₂ proven postulated open′ proven () _
⊔-mono₂ proven postulated argued open′ () _
⊔-mono₂ proven postulated argued argued () _
⊔-mono₂ proven postulated argued tested () _
⊔-mono₂ proven postulated argued postulated () _
⊔-mono₂ proven postulated argued proven () _
⊔-mono₂ proven postulated tested open′ () _
⊔-mono₂ proven postulated tested argued () _
⊔-mono₂ proven postulated tested tested () _
⊔-mono₂ proven postulated tested postulated () _
⊔-mono₂ proven postulated tested proven () _
⊔-mono₂ proven postulated postulated open′ () _
⊔-mono₂ proven postulated postulated argued () _
⊔-mono₂ proven postulated postulated tested () _
⊔-mono₂ proven postulated postulated postulated () _
⊔-mono₂ proven postulated postulated proven () _
⊔-mono₂ proven postulated proven open′ () _
⊔-mono₂ proven postulated proven argued () _
⊔-mono₂ proven postulated proven tested () _
⊔-mono₂ proven postulated proven postulated () _
⊔-mono₂ proven postulated proven proven () _
⊔-mono₂ proven proven open′ open′ _ _ = refl
⊔-mono₂ proven proven open′ argued _ _ = refl
⊔-mono₂ proven proven open′ tested _ _ = refl
⊔-mono₂ proven proven open′ postulated _ _ = refl
⊔-mono₂ proven proven open′ proven _ _ = refl
⊔-mono₂ proven proven argued open′ _ ()
⊔-mono₂ proven proven argued argued _ _ = refl
⊔-mono₂ proven proven argued tested _ _ = refl
⊔-mono₂ proven proven argued postulated _ _ = refl
⊔-mono₂ proven proven argued proven _ _ = refl
⊔-mono₂ proven proven tested open′ _ ()
⊔-mono₂ proven proven tested argued _ ()
⊔-mono₂ proven proven tested tested _ _ = refl
⊔-mono₂ proven proven tested postulated _ _ = refl
⊔-mono₂ proven proven tested proven _ _ = refl
⊔-mono₂ proven proven postulated open′ _ ()
⊔-mono₂ proven proven postulated argued _ ()
⊔-mono₂ proven proven postulated tested _ ()
⊔-mono₂ proven proven postulated postulated _ _ = refl
⊔-mono₂ proven proven postulated proven _ _ = refl
⊔-mono₂ proven proven proven open′ _ ()
⊔-mono₂ proven proven proven argued _ ()
⊔-mono₂ proven proven proven tested _ ()
⊔-mono₂ proven proven proven postulated _ ()
⊔-mono₂ proven proven proven proven _ _ = refl

≤-antisym : ∀ a b → a ≤ b → b ≤ a → a ≡ b
≤-antisym open′ open′ _ _ = refl
≤-antisym open′ argued _ ()
≤-antisym open′ tested _ ()
≤-antisym open′ postulated _ ()
≤-antisym open′ proven _ ()
≤-antisym argued open′ () _
≤-antisym argued argued _ _ = refl
≤-antisym argued tested _ ()
≤-antisym argued postulated _ ()
≤-antisym argued proven _ ()
≤-antisym tested open′ () _
≤-antisym tested argued () _
≤-antisym tested tested _ _ = refl
≤-antisym tested postulated _ ()
≤-antisym tested proven _ ()
≤-antisym postulated open′ () _
≤-antisym postulated argued () _
≤-antisym postulated tested () _
≤-antisym postulated postulated _ _ = refl
≤-antisym postulated proven _ ()
≤-antisym proven open′ () _
≤-antisym proven argued () _
≤-antisym proven tested () _
≤-antisym proven postulated () _
≤-antisym proven proven _ _ = refl

-- A new attempt does not lower a folded status.
join-upper : ∀ a b → a ≤ b ⊔ a
join-upper open′ open′ = refl
join-upper open′ argued = refl
join-upper open′ tested = refl
join-upper open′ postulated = refl
join-upper open′ proven = refl
join-upper argued open′ = refl
join-upper argued argued = refl
join-upper argued tested = refl
join-upper argued postulated = refl
join-upper argued proven = refl
join-upper tested open′ = refl
join-upper tested argued = refl
join-upper tested tested = refl
join-upper tested postulated = refl
join-upper tested proven = refl
join-upper postulated open′ = refl
join-upper postulated argued = refl
join-upper postulated tested = refl
join-upper postulated postulated = refl
join-upper postulated proven = refl
join-upper proven open′ = refl
join-upper proven argued = refl
join-upper proven tested = refl
join-upper proven postulated = refl
join-upper proven proven = refl

attempt-never-lowers : ∀ x xs → fold xs ≤ fold (x ∷ xs)
attempt-never-lowers x xs = join-upper (fold xs) x

tokenAlgebra : OrderedAlgebra
tokenAlgebra = record
  { Carrier = Token
  ; _≼_     = _≤_
  ; _⊕_     = _⊔_
  ; _⊗_     = _⊓_
  ; ⊕-mono  = λ {a} {b} {c} {d} → ⊔-mono₂ a b c d
  ; ⊗-mono  = λ {a} {b} {c} {d} → ⊓-mono₂ a b c d
  }

module _ {V : Set} where
  open Positive tokenAlgebra {V}

  token-eval-mono : ∀ (ρ σ : V → Token) → (∀ v → ρ v ≤ σ v) →
                    ∀ e → eval ρ e ≤ eval σ e
  token-eval-mono = eval-mono

  -- The falsifier of S-2 is refuted: values in the opposite order can
  -- only be equal.
  falsifier-S-2 : ∀ (ρ σ : V → Token) → (∀ v → ρ v ≤ σ v) →
                  ∀ e → eval σ e ≤ eval ρ e → eval ρ e ≡ eval σ e
  falsifier-S-2 ρ σ le e ge =
    ≤-antisym (eval ρ e) (eval σ e) (token-eval-mono ρ σ le e) ge

------------------------------------------------------------------------
-- Row 7: retraction never raises a level

≤-resp : ∀ {a a′ b b′} → a ≡ a′ → b ≡ b′ → a′ ≤ b′ → a ≤ b
≤-resp refl refl r = r

-- Withdrawing one attempt, at any position, never raises the folded
-- status.
retraction-never-raises : ∀ xs x ys → fold (xs ++ ys) ≤ fold (xs ++ x ∷ ys)
retraction-never-raises xs x ys =
  ≤-resp (fold-++ xs ys) (fold-++ xs (x ∷ ys))
    (⊔-mono₂ (fold xs) (fold xs) (fold ys) (x ⊔ fold ys)
      (⊓-idem (fold xs)) (join-upper (fold ys) x))
