{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt.
--
-- Bridge candidate echidna-echidnabot-receipt-warrant
-- (docs/atlas/claims/bridges.jsonl).
--
-- The record's note describes two shapes: a two-world Kripke countermodel
-- in which a warrant is not factive, and "a general evidence token does
-- not imply its claim" (no unconditional reflection). This file proves
-- the standard modal fact behind each shape and one link between them:
--
--   * on a two-world frame that is not reflexive, the box modality
--     ("warrant") is not factive                      (not-factive)
--   * an evidence former with a token for the empty claim has no
--     unconditional reflection                        (no-reflection)
--   * the frame's warrant at a world with no successor is such an
--     evidence former                                 (warrant-no-reflection)
--
-- It does NOT prove the bridge. Echidna/Receipt.agda and
-- ReceiptBoundary.agda are not in this checkout. The definitions below
-- are this sketch's own reading of the note's two sentences; they are not
-- the endpoint statements, and the note says those two are not the same
-- statement on their face.

module WarrantNotFactive where

data ⊥ : Set where

record ⊤ : Set where
  constructor tt

data World : Set where
  w0 w1 : World

-- w0 sees w1 and nothing else; w1 sees nothing. Not reflexive.
R : World → World → Set
R w0 w0 = ⊥
R w0 w1 = ⊤
R w1 w0 = ⊥
R w1 w1 = ⊥

Pred : Set₁
Pred = World → Set

-- The box modality of the frame.
Warrant : Pred → Pred
Warrant q w = (v : World) → R w v → q v

-- A proposition true at w1 and false at w0.
p : Pred
p w0 = ⊥
p w1 = ⊤

warrant-p-at-w0 : Warrant p w0
warrant-p-at-w0 w0 ()
warrant-p-at-w0 w1 _ = tt

p-fails-at-w0 : p w0 → ⊥
p-fails-at-w0 ()

-- A warrant is not factive: no uniform promotion of a warrant for q at w
-- to q at w.
not-factive : ((q : Pred) (w : World) → Warrant q w → q w) → ⊥
not-factive f = p-fails-at-w0 (f p w0 warrant-p-at-w0)

-- No unconditional reflection, for any evidence former that has a token
-- for the empty claim.
no-reflection : (Ev : Set → Set) → Ev ⊥ → ((P : Set) → Ev P → P) → ⊥
no-reflection Ev e r = r ⊥ e

-- The link: the warrant at w1 (no successor) is such an evidence former.
Ev₁ : Set → Set
Ev₁ P = Warrant (λ _ → P) w1

token-for-⊥ : Ev₁ ⊥
token-for-⊥ w0 ()
token-for-⊥ w1 ()

warrant-no-reflection : ((P : Set) → Ev₁ P → P) → ⊥
warrant-no-reflection = no-reflection Ev₁ token-for-⊥
