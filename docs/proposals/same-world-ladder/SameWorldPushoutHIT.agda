{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B6, second part. The same
-- reading as SameWorldPushout.agda (the reading is this author's; the B6
-- design is not in the repository). Here the pushout is a higher inductive
-- type: the set-truncated pushout PO of K₁ ← W → K₂. It is the same type
-- as the common world C = W / (~₁ or ~₂).
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical,
-- SameWorldCollapse, SameWorldPushout, SameWorldCoPath, SameWorldUnivalence.
module SameWorldPushoutHIT where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primIMin to _∧_; primHComp to hcomp; primTransp to transp)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (_≃_)
open import Agda.Builtin.Sigma using (_,_)
open import SameWorldCubical using (refl; _/_; [_]; squash/)
open import SameWorldCollapse using (isProp; isProp→PathP; elimProp)
open import SameWorldPushout using (module Common)
open import SameWorldCoPath using (module IsoToEquiv)
open import SameWorldUnivalence using (ua)

module _ (In W : Set) (step : W → In → W)
         {P₁ P₂ : Set} (see₁ : W → P₁) (see₂ : W → P₂) where
  open Common In W step see₁ see₂

  -- The pushout of K₁ ← W → K₂, truncated to a set.
  data PO : Set where
    inl′  : K₁ → PO
    inr′  : K₂ → PO
    push  : ∀ w → inl′ [ w ] ≡ inr′ [ w ]
    trunc : (x y : PO) (p q : x ≡ y) → p ≡ q

  -- Elimination of PO into a family of propositions.
  elimPO : {B : PO → Set} → (∀ z → isProp (B z)) →
           (∀ x → B (inl′ x)) → (∀ y → B (inr′ y)) → ∀ z → B z
  elimPO prop fl fr (inl′ x) = fl x
  elimPO prop fl fr (inr′ y) = fr y
  elimPO {B = B} prop fl fr (push w k) =
    isProp→PathP (λ k → B (push w k)) (λ k → prop (push w k))
                 (fl [ w ]) (fr [ w ]) k
  elimPO {B = B} prop fl fr (trunc x y p q j k) =
    hcomp (λ l → λ { (j = i0) → prop (p k) (base i0 k) (elimPO prop fl fr (p k)) l
                   ; (j = i1) → prop (q k) (base i1 k) (elimPO prop fl fr (q k)) l
                   ; (k = i0) → prop x (base j i0) (elimPO prop fl fr x) l
                   ; (k = i1) → prop y (base j i1) (elimPO prop fl fr y) l })
          (base j k)
    where
    base : (j k : I) → B (trunc x y p q j k)
    base j k = transp (λ l → B (trunc x y p q (j ∧ l) (k ∧ l))) i0
                      (elimPO prop fl fr x)

  toC : PO → C
  toC (inl′ x)            = i₁ x
  toC (inr′ y)            = i₂ y
  toC (push w k)          = [ w ]
  toC (trunc x y p q j k) =
    squash/ (toC x) (toC y) (λ k → toC (p k)) (λ k → toC (q k)) j k

  open Universal {X = PO} trunc inl′ inr′ push

  fromC : C → PO
  fromC = h

  to-from : ∀ c → toC (fromC c) ≡ c
  to-from = elimProp {B = λ c → toC (fromC c) ≡ c}
                     (λ c → squash/ (toC (fromC c)) c) (λ w → refl)

  from-to : ∀ z → fromC (toC z) ≡ z
  from-to = elimPO {B = λ z → fromC (toC z) ≡ z}
                   (λ z → trunc (fromC (toC z)) z) h-i₁ h-i₂

  PO≃C : PO ≃ C
  PO≃C = toC , IsoToEquiv.isoToIsEquiv toC fromC to-from from-to

  -- B6. The pushout of the two known worlds is the common world.
  PO≡C : PO ≡ C
  PO≡C = ua PO≃C
