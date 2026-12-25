{-# OPTIONS --cubical --safe --guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B8: the first isomorphism
-- theorem of the ladder. The known world W / ~ is the image of the
-- experience map: the type of experiences that some state has.
-- The rung number B8 is new in this file; no earlier design names it.
-- The import cone is Agda.Primitive, Agda.Builtin, SameWorldCubical,
-- SameWorldCollapse and SameWorldUnivalence.
module SameWorldImage where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primINeg to ~_; primIMin to _∧_;
            primHComp to hcomp; primTransp to transp)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (isEquiv; equiv-proof; _≃_)
open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)
open import Agda.Builtin.List using (List)
open import SameWorldCubical
  using (refl; sym; cong; _∙_; isSet; [_]; ∥_∥; ∣_∣; squash;
         module World; module Seen)
open import SameWorldCollapse
  using (isProp; isProp→PathP; elimProp; module SeenAll)
open import SameWorldUnivalence using (ua)

-- Elimination of the truncation into a proposition.
recT : {A B : Set} → isProp B → (A → B) → ∥ A ∥ → B
recT h f ∣ a ∣          = f a
recT h f (squash x y k) = h (recT h f x) (recT h f y) k

module Image (In W : Set) (step : W → In → W)
             {P : Set} (Pset : isSet P) (see : W → P) where
  open World In W step
  open View see
  open Seen In W step Pset see
  open SeenAll In W step Pset see

  -- An experience occurs when some state has it.
  Occurs : (List In → P) → Set
  Occurs b = ∥ Σ W (λ w → beh w ≡ b) ∥

  -- The image of the experience map.
  Im : Set
  Im = Σ (List In → P) Occurs

  FunSet : isSet (List In → P)
  FunSet f g p q j k is = Pset (f is) (g is) (λ k → p k is) (λ k → q k is) j k

  ImSet : isSet Im
  ImSet u v p q j k = α j k ,
    hcomp (λ l → λ { (j = i0) → squash (base i0 k) (snd (p k)) l
                   ; (j = i1) → squash (base i1 k) (snd (q k)) l
                   ; (k = i0) → squash (base j i0) (snd u) l
                   ; (k = i1) → squash (base j i1) (snd v) l })
          (base j k)
    where
    α : I → I → List In → P
    α j k = FunSet (fst u) (fst v) (λ k → fst (p k)) (λ k → fst (q k)) j k

    base : (j k : I) → Occurs (α j k)
    base j k = transp (λ l → Occurs (α (j ∧ l) (k ∧ l))) i0 (snd u)

  occurs : ∀ x → Occurs (KV.beh x)
  occurs = elimProp {B = λ x → Occurs (KV.beh x)} (λ x → squash)
                    (λ w → ∣ w , (λ k is → same w is (~ k)) ∣)

  -- The map from the known world to the image.
  toIm : Known → Im
  toIm x = KV.beh x , occurs x

  module _ (y : Im) where

    Fib : Set
    Fib = Σ Known (λ x → toIm x ≡ y)

    -- A fibre has at most one point, because toIm is injective.
    FibProp : isProp Fib
    FibProp (x , p) (x′ , p′) k =
      e k , isProp→PathP (λ k → toIm (e k) ≡ y)
                         (λ k → ImSet (toIm (e k)) y) p p′ k
      where
      e : x ≡ x′
      e = beh-injective x x′
            ((λ k → fst (p k)) ∙ sym (λ k → fst (p′ k)))

    -- A fibre has a point, because the experience occurs.
    point : Σ W (λ w → beh w ≡ fst y) → Fib
    point (w , q) = [ w ] , (λ k → r k ,
      isProp→PathP (λ k → Occurs (r k)) (λ k → squash)
                   (occurs [ w ]) (snd y) k)
      where
      r : KV.beh [ w ] ≡ fst y
      r = (λ k is → same w is k) ∙ q

    centre : Fib
    centre = recT FibProp point (snd y)

  toIm-isEquiv : isEquiv toIm
  equiv-proof toIm-isEquiv y = centre y , FibProp y (centre y)

  -- B8. The known world is the image of the experience map.
  Known≃Im : Known ≃ Im
  Known≃Im = toIm , toIm-isEquiv

  Known≡Im : Known ≡ Im
  Known≡Im = ua Known≃Im
