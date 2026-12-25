{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B3 completed: `collapse`
-- holds for every pair of points of the known world W / ~, not only for
-- classes of states. The step that was missing is elimination of the set
-- quotient into a family of propositions.
-- The import cone is Agda.Primitive, Agda.Builtin and SameWorldCubical.
module SameWorldCollapse where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primINeg to ~_; primIMin to _∧_;
            primHComp to hcomp; primTransp to transp)
open import Agda.Builtin.Cubical.Path using (_≡_; PathP)
open import Agda.Builtin.List using (List)
open import SameWorldCubical

isProp : Set → Set
isProp A = (x y : A) → x ≡ y

-- A path over a line of propositions, between any two end points.
isProp→PathP : (B : I → Set) → ((i : I) → isProp (B i)) →
               (b0 : B i0) (b1 : B i1) → PathP B b0 b1
isProp→PathP B h b0 b1 i =
  hcomp (λ j → λ { (i = i0) → b0
                 ; (i = i1) → h i1 (transp (λ k → B k) i0 b0) b1 j })
        (transp (λ j → B (i ∧ j)) (~ i) b0)

-- Elimination of the set quotient into a family of propositions.
elimProp : {A : Set} {R : A → A → Set} {B : A / R → Set} →
           (∀ x → isProp (B x)) → (∀ a → B [ a ]) → ∀ x → B x
elimProp prop f [ a ] = f a
elimProp {B = B} prop f (eq/ a b r k) =
  isProp→PathP (λ k → B (eq/ a b r k)) (λ k → prop (eq/ a b r k))
               (f a) (f b) k
elimProp {B = B} prop f (squash/ x y p q j k) =
  hcomp (λ l → λ { (j = i0) → prop (p k) (base i0 k) (elimProp prop f (p k)) l
                 ; (j = i1) → prop (q k) (base i1 k) (elimProp prop f (q k)) l
                 ; (k = i0) → prop x (base j i0) (elimProp prop f x) l
                 ; (k = i1) → prop y (base j i1) (elimProp prop f y) l })
        (base j k)
  where
  base : (j k : I) → B (squash/ x y p q j k)
  base j k = transp (λ l → B (squash/ x y p q (j ∧ l) (k ∧ l))) i0
                    (elimProp prop f x)

module SeenAll (In W : Set) (step : W → In → W)
               {P : Set} (Pset : isSet P) (see : W → P) where
  open Seen In W step Pset see

  -- B3, completed. In the known world, two points that the subject
  -- cannot tell apart are equal. This holds for every point.
  collapse-all : ∀ x y → KV._~_ x y → x ≡ y
  collapse-all =
    elimProp {B = λ x → ∀ y → KV._~_ x y → x ≡ y}
      (λ x f g k y e → squash/ x y (f y e) (g y e) k)
      (λ w → elimProp {B = λ y → KV._~_ [ w ] y → [ w ] ≡ y}
               (λ y f g k e → squash/ [ w ] y (f e) (g e) k)
               (λ w′ → collapse w w′))

  -- So the experience map of the known world is injective: the known
  -- world holds no state that the subject cannot see.
  beh-injective : ∀ x y → KV.beh x ≡ KV.beh y → x ≡ y
  beh-injective x y p = collapse-all x y (λ is k → p k is)
