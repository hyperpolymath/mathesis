{-# OPTIONS --cubical --safe #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Ladder B, rung B5 (one reading of it):
-- "cannot tell apart" and "equal experience" are the same TYPE, by univalence.
-- B1 gave two maps that are inverse by computation. Here the map is shown to
-- be an equivalence, and Glue turns the equivalence into a path of types.
-- The import cone is Agda.Primitive and Agda.Builtin only (no cubical library).
-- No --guardedness: this module does not import SameWorldCubical.
module SameWorldUnivalence where

open import Agda.Primitive.Cubical
  using (I; i0; i1)
  renaming (primINeg to ~_; primIMax to _∨_)
open import Agda.Builtin.Cubical.Path using (_≡_)
open import Agda.Builtin.Cubical.Glue using (isEquiv; equiv-proof; _≃_; primGlue)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Agda.Builtin.List using (List; []; _∷_)

------------------------------------------------------------------------
-- The identity map is an equivalence.

idIsEquiv : (A : Set) → isEquiv (λ (x : A) → x)
equiv-proof (idIsEquiv A) y = (y , (λ _ → y)) , contr
  where
  contr : (z : Σ A (λ x → x ≡ y)) → (y , (λ _ → y)) ≡ z
  contr (x , p) j = p (~ j) , (λ k → p (k ∨ ~ j))

-- Univalence, the direction that is needed: an equivalence is a path.
ua : {A B : Set} → A ≃ B → A ≡ B
ua {A} {B} e i =
  primGlue B {φ = i ∨ ~ i}
    (λ { (i = i0) → A ; (i = i1) → B })
    (λ { (i = i0) → e ; (i = i1) → (λ x → x) , idIsEquiv B })

------------------------------------------------------------------------
-- Pointwise equality of functions is equivalent to equality of functions.

module _ {A B : Set} {f g : A → B} where

  app : f ≡ g → (∀ x → f x ≡ g x)
  app p x k = p k x

  ext : (∀ x → f x ≡ g x) → f ≡ g
  ext e k x = e x k

  -- Each fibre of app is contractible. The centre is ext e. The
  -- contraction needs no composition, because app and ext are inverse
  -- by computation.
  app-isEquiv : isEquiv app
  equiv-proof app-isEquiv e = (ext e , (λ _ → e)) , contr
    where
    contr : (z : Σ (f ≡ g) (λ p → app p ≡ e)) → (ext e , (λ _ → e)) ≡ z
    contr (p , q) j = ext (q (~ j)) , (λ k → q (k ∨ ~ j))

  funext≃ : (f ≡ g) ≃ (∀ x → f x ≡ g x)
  funext≃ = app , app-isEquiv

  funext≡ : (f ≡ g) ≡ (∀ x → f x ≡ g x)
  funext≡ = ua funext≃

------------------------------------------------------------------------
-- B5. The vocabulary is the same as in SameWorldCubical.World.

module World (In W : Set) (step : W → In → W) where

  run : W → List In → W
  run w []       = w
  run w (i ∷ is) = run (step w i) is

  module View {P : Set} (see : W → P) where

    beh : W → List In → P
    beh w is = see (run w is)

    _~_ : W → W → Set
    w ~ w′ = ∀ is → beh w is ≡ beh w′ is

    -- The equivalence. Its forward map is ≡→~ of rung B1.
    ≡≃~ : ∀ {w w′} → (beh w ≡ beh w′) ≃ (w ~ w′)
    ≡≃~ = funext≃

    -- B5. Equal experience and "cannot tell apart" are one type.
    ≡≡~ : ∀ {w w′} → (beh w ≡ beh w′) ≡ (w ~ w′)
    ≡≡~ = funext≡
