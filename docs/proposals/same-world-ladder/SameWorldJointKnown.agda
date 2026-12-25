{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B10: the dual of rung B6.
-- The world that two subjects know together is K₁₂ = W / ~₁₂, where ~₁₂
-- belongs to the paired view (rung A8). It maps to both known worlds, and
-- the two maps are jointly injective: a point of K₁₂ is fixed by what
-- each subject knows of it. So K₁₂ sits inside K₁ × K₂.
-- The rung number B10 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical and
-- SameWorldCollapse.
module SameWorldJointKnown where

open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Sigma using (_,_; fst; snd)
open import Agda.Builtin.List using (List)
open import SameWorldCubical
  using (_×_; sym; _∙_; isSet; _/_; [_]; eq/; squash/; rec;
         module World; module Seen)
open import SameWorldCollapse using (elimProp)

module _ (In W : Set) (step : W → In → W)
         {P₁ P₂ : Set} (S₁ : isSet P₁) (S₂ : isSet P₂)
         (see₁ : W → P₁) (see₂ : W → P₂) where
  open World In W step

  see₁₂ : W → P₁ × P₂
  see₁₂ w = see₁ w , see₂ w

  module V₁  = View see₁
  module V₂  = View see₂
  module V₁₂ = View see₁₂
  module N₁  = Seen In W step S₁ see₁
  module N₂  = Seen In W step S₂ see₂

  K₁ K₂ K₁₂ : Set
  K₁  = N₁.Known
  K₂  = N₂.Known
  K₁₂ = W / V₁₂._~_

  π₁ : K₁₂ → K₁
  π₁ = rec squash/ [_] (λ a b e → eq/ a b (λ is k → fst (e is k)))

  π₂ : K₁₂ → K₂
  π₂ = rec squash/ [_] (λ a b e → eq/ a b (λ is k → snd (e is k)))

  -- Equal classes in a known world come from states that the subject
  -- cannot tell apart. The proof reads the experience of the class.
  back₁ : ∀ a b → _≡_ {A = K₁} [ a ] [ b ] → a V₁.~ b
  back₁ a b p is =
    sym (N₁.same a is) ∙ (λ k → N₁.KV.beh (p k) is) ∙ N₁.same b is

  back₂ : ∀ a b → _≡_ {A = K₂} [ a ] [ b ] → a V₂.~ b
  back₂ a b p is =
    sym (N₂.same a is) ∙ (λ k → N₂.KV.beh (p k) is) ∙ N₂.same b is

  inj-cls : ∀ a b → π₁ [ a ] ≡ π₁ [ b ] → π₂ [ a ] ≡ π₂ [ b ] →
            _≡_ {A = K₁₂} [ a ] [ b ]
  inj-cls a b p q =
    eq/ a b (λ is k → back₁ a b p is k , back₂ a b q is k)

  -- B10. The two maps are jointly injective.
  jointly-injective : ∀ x y → π₁ x ≡ π₁ y → π₂ x ≡ π₂ y → x ≡ y
  jointly-injective =
    elimProp {B = λ x → ∀ y → π₁ x ≡ π₁ y → π₂ x ≡ π₂ y → x ≡ y}
      (λ x f g k y p q → squash/ x y (f y p q) (g y p q) k)
      (λ a → elimProp
               {B = λ y → π₁ [ a ] ≡ π₁ y → π₂ [ a ] ≡ π₂ y → [ a ] ≡ y}
               (λ y f g k p q → squash/ [ a ] y (f p q) (g p q) k)
               (λ b → inj-cls a b))
