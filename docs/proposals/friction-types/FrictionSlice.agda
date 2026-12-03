{-# OPTIONS --safe --without-K --cubical-compatible --exact-split --no-sized-types --no-guardedness #-}
-- SPDX-License-Identifier: MPL-2.0
-- Sketch, not a receipt (2026-12-03).  Friction types, coverage plan steps
-- 5 to 7 (README.adoc), over the high-water-mark (occupancy) algebra of
-- hyperpolymath/resource-algebra at 8226ad7.  That algebra is marked
-- DESIGNED there, so these results follow its status.
--
--   Step 5  The drift on the route into 1 arm is read alone: a route has no
--           choice, so nothing is merged.  (The existing choice merge does
--           hide which arm leaked: merge-hides.)
--   Step 6  Drift of a sequence is the sum of the drifts, so it is the same
--           in any order.  Peak is not (peak-order-sensitive).
--   Step 7  Nil drift on a route iff every party sees nil drift on its own
--           steps.  No cancellation, because drifts are naturals.
--
-- snip: a route is given directly as a list of steps.  Extracting the route
-- from a choreography (plan steps 1 to 4) and linking `restrict` to
-- Choreographic.Projection (K-CUT at HWM) are not done here.
module FrictionSlice where

open import Agda.Builtin.Nat using (_==_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import ResourceAlgebra.Prelude
open import ResourceAlgebra.Core using (ResourceAlgebra)
open import ResourceAlgebra.Instances.HWM

----------------------------------------------------------------------
-- Finding 2 of the plan: for occupancy, "nothing held" and "no branch"
-- are the same value, so a nil grade can not prove a branch was checked.
absent≡free : ResourceAlgebra.𝟘 HWM ≡ ResourceAlgebra.𝟙 HWM
absent≡free = refl

----------------------------------------------------------------------
-- Step 6: drift is a homomorphism to (Nat, +), hence order-free.
drift-hom : ∀ a b → drift (a ⊗h b) ≡ drift a + drift b
drift-hom (hwm _ _ _) (hwm _ _ _) = refl

drift-order-free : ∀ a b → drift (a ⊗h b) ≡ drift (b ⊗h a)
drift-order-free a b =
  trans (drift-hom a b) (trans (+-comm (drift a) (drift b)) (sym (drift-hom b a)))

-- Contrast: allocate 2 and release it, then allocate 3 and hold it.
release2 hold3 : Grade
release2 = hwm 2 0 z≤n
hold3    = hwm 3 3 (≤-refl 3)

peak-order-sensitive : peak (release2 ⊗h hold3) ≢ peak (hold3 ⊗h release2)
peak-order-sensitive ()

-- ... while the drift is 3 either way.
drift-same : drift (release2 ⊗h hold3) ≡ drift (hold3 ⊗h release2)
drift-same = refl

----------------------------------------------------------------------
-- Step 5: the existing choice merge (componentwise max) hides which arm
-- leaked: a leak on the left and a leak on the right merge to one grade.
leak none : Grade
leak = hwm 1 1 (≤-refl 1)
none = hwm 1 0 z≤n

merge-hides : leak ⊕h none ≡ none ⊕h leak
merge-hides = refl

-- So read each arm on its own route.  A route is a straight run of
-- steps (sender, receiver, grade): no choice, nothing merged.
Party = Nat

data Route : Set where
  []   : Route
  step : Party → Party → Grade → Route → Route

grade : Route → Grade
grade []             = 𝟘h
grade (step _ _ g r) = g ⊗h grade r

-- The draft's grade "away from the stage" for 1 arm: drift held on entry.
entry-drift : Route → Nat
entry-drift r = drift (grade r)

----------------------------------------------------------------------
-- Step 7: each party's own view of the route.
_or_ : Bool → Bool → Bool
true  or _ = true
false or b = b

involves : Party → Party → Party → Bool
involves p s q = (p == s) or (p == q)

pick : Bool → Party → Party → Grade → Route → Route
pick true  s q g r = step s q g r
pick false _ _ _ r = r

restrict : Party → Route → Route
restrict p []             = []
restrict p (step s q g r) = pick (involves p s q) s q g (restrict p r)

-- Every step is nil.  A recursive family, not an indexed data type: under
-- --cubical-compatible, Agda 2.6.3 can not match on a Route index.
AllNil : Route → Set
AllNil []             = ⊤
AllNil (step _ _ g r) = Σ (drift g ≡ 0) (λ _ → AllNil r)

-- ℕ glue: a sum is 0 only if both parts are (no cancellation).
+-zero : ∀ m n → m + n ≡ 0 → Σ (m ≡ 0) (λ _ → n ≡ 0)
+-zero zero    n e = refl , e
+-zero (suc m) n ()

==-refl : ∀ n → (n == n) ≡ true
==-refl zero    = refl
==-refl (suc n) = ==-refl n

-- Nil route drift is exactly "every step nil".
nil→all : ∀ r → entry-drift r ≡ 0 → AllNil r
nil→all []             _ = tt
nil→all (step s q g r) e
  with +-zero (drift g) (drift (grade r)) (trans (sym (drift-hom g (grade r))) e)
... | z , rest = z , nil→all r rest

all→nil : ∀ r → AllNil r → entry-drift r ≡ 0
all→nil []             _       = refl
all→nil (step s q g r) (z , a) =
  trans (drift-hom g (grade r)) (trans (cong (_+ drift (grade r)) z) (all→nil r a))

-- Restricting keeps "all nil".
restrict-nil : ∀ p r → AllNil r → AllNil (restrict p r)
restrict-nil p []             _       = tt
restrict-nil p (step s q g r) (z , a) with involves p s q
... | true  = z , restrict-nil p r a
... | false = restrict-nil p r a

-- The sender always sees its own step.
restrict-head : ∀ s q g r → restrict s (step s q g r) ≡ step s q g (restrict s r)
restrict-head s q g r rewrite ==-refl s = refl

-- Dropping the head step keeps what each party saw of the rest.
restrict-tail : ∀ p s q g r → AllNil (restrict p (step s q g r)) → AllNil (restrict p r)
restrict-tail p s q g r h with involves p s q
... | true  = snd h
... | false = h

-- If every party sees all nil on its own steps, every step is nil.
views→all : ∀ r → (∀ p → AllNil (restrict p r)) → AllNil r
views→all []             _ = tt
views→all (step s q g r) h =
  fst (subst AllNil (restrict-head s q g r) (h s)) ,
  views→all r (λ p → restrict-tail p s q g r (h p))

-- Step 7, the result.
local-decides-nil :
  ∀ r → Σ (entry-drift r ≡ 0 → ∀ p → entry-drift (restrict p r) ≡ 0)
          (λ _ → (∀ p → entry-drift (restrict p r) ≡ 0) → entry-drift r ≡ 0)
local-decides-nil r =
  (λ e p → all→nil (restrict p r) (restrict-nil p r (nil→all r e))) ,
  (λ h → all→nil r (views→all r (λ p → nil→all (restrict p r) (h p))))
