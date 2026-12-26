{-# OPTIONS --safe --without-K --cubical-compatible #-}
-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>
-- Scratch sketch, not a receipt. Research programme, Line 1, statement S-2:
-- positive evaluation is monotone. The import cone is Agda.Builtin only.
module PositiveMonotone where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Unit using (⊤; tt)

data ⊥ : Set where

¬_ : Set → Set
¬ A = A → ⊥

------------------------------------------------------------------------
-- 1. The definition and the theorem.

-- A positive expression: atoms, alternatives (⊕) and sequence (⊗) only.
data Expr (A : Set) : Set where
  atom : A → Expr A
  _⊕_  : Expr A → Expr A → Expr A
  _⊗_  : Expr A → Expr A → Expr A

-- Evaluation needs the two operations and nothing else.
module Eval {C : Set} (_+_ _*_ : C → C → C) where

  eval : {A : Set} → Expr A → (A → C) → C
  eval (atom x) ρ = ρ x
  eval (e ⊕ f)  ρ = eval e ρ + eval f ρ
  eval (e ⊗ f)  ρ = eval e ρ * eval f ρ

-- The hypothesis of S-2: an order in which both operations are monotone.
-- No law of the order (not even reflexivity) is used by the theorem.
record OrderedOps (C : Set) : Set₁ where
  field
    _≤_    : C → C → Set
    _+_    : C → C → C
    _*_    : C → C → C
    +-mono : ∀ {a a′ b b′} → a ≤ a′ → b ≤ b′ → (a + b) ≤ (a′ + b′)
    *-mono : ∀ {a a′ b b′} → a ≤ a′ → b ≤ b′ → (a * b) ≤ (a′ * b′)

module S-2 {C : Set} (O : OrderedOps C) where
  open OrderedOps O
  open Eval _+_ _*_ public

  -- S-2. The value of a positive expression is monotone in the atoms.
  monotone : {A : Set} (e : Expr A) (ρ ρ′ : A → C) →
             (∀ x → ρ x ≤ ρ′ x) → eval e ρ ≤ eval e ρ′
  monotone (atom x) ρ ρ′ h = h x
  monotone (e ⊕ f)  ρ ρ′ h = +-mono (monotone e ρ ρ′ h) (monotone f ρ ρ′ h)
  monotone (e ⊗ f)  ρ ρ′ h = *-mono (monotone e ρ ρ′ h) (monotone f ρ ρ′ h)

------------------------------------------------------------------------
-- 2. The instance: the five status tokens, weakest first.
-- Alternatives take the join. Sequence takes the meet (the weakest step).

-- The order on Nat is a function into Set, so no clause below relies on
-- injectivity of suc.
infix 4 _≤ℕ_
_≤ℕ_ : Nat → Nat → Set
zero  ≤ℕ n     = ⊤
suc m ≤ℕ zero  = ⊥
suc m ≤ℕ suc n = m ≤ℕ n

≤ℕ-refl : ∀ n → n ≤ℕ n
≤ℕ-refl zero    = tt
≤ℕ-refl (suc n) = ≤ℕ-refl n

≤ℕ-trans : ∀ l m n → l ≤ℕ m → m ≤ℕ n → l ≤ℕ n
≤ℕ-trans zero    m       n       p q = tt
≤ℕ-trans (suc l) (suc m) (suc n) p q = ≤ℕ-trans l m n p q

max : Nat → Nat → Nat
max zero    b       = b
max (suc a) zero    = suc a
max (suc a) (suc b) = suc (max a b)

min : Nat → Nat → Nat
min zero    b       = zero
min (suc a) zero    = zero
min (suc a) (suc b) = suc (min a b)

≤-max-l : ∀ a b → a ≤ℕ max a b
≤-max-l zero    b       = tt
≤-max-l (suc a) zero    = ≤ℕ-refl a
≤-max-l (suc a) (suc b) = ≤-max-l a b

≤-max-r : ∀ a b → b ≤ℕ max a b
≤-max-r a       zero    = tt
≤-max-r zero    (suc b) = ≤ℕ-refl b
≤-max-r (suc a) (suc b) = ≤-max-r a b

min-≤-l : ∀ a b → min a b ≤ℕ a
min-≤-l zero    b       = tt
min-≤-l (suc a) zero    = tt
min-≤-l (suc a) (suc b) = min-≤-l a b

max-mono : ∀ a a′ b b′ → a ≤ℕ a′ → b ≤ℕ b′ → max a b ≤ℕ max a′ b′
max-mono zero    a′       b       b′       p q =
  ≤ℕ-trans b b′ (max a′ b′) q (≤-max-r a′ b′)
max-mono (suc a) (suc a′) zero    b′       p q =
  ≤ℕ-trans (suc a) (suc a′) (max (suc a′) b′) p (≤-max-l (suc a′) b′)
max-mono (suc a) (suc a′) (suc b) (suc b′) p q = max-mono a a′ b b′ p q

min-mono : ∀ a a′ b b′ → a ≤ℕ a′ → b ≤ℕ b′ → min a b ≤ℕ min a′ b′
min-mono zero    a′       b       b′       p q = tt
min-mono (suc a) (suc a′) zero    b′       p q = tt
min-mono (suc a) (suc a′) (suc b) (suc b′) p q = min-mono a a′ b b′ p q

data Token : Set where
  t-open t-argued t-tested t-pwp t-proven : Token

rank : Token → Nat
rank t-open   = 0
rank t-argued = 1
rank t-tested = 2
rank t-pwp    = 3
rank t-proven = 4

infix 4 _≤T_
_≤T_ : Token → Token → Set
a ≤T b = rank a ≤ℕ rank b

-- The join (alternatives): the better of two.
infixl 6 _⊔_
_⊔_ : Token → Token → Token
t-open ⊔ t-open = t-open
t-open ⊔ t-argued = t-argued
t-open ⊔ t-tested = t-tested
t-open ⊔ t-pwp = t-pwp
t-open ⊔ t-proven = t-proven
t-argued ⊔ t-open = t-argued
t-argued ⊔ t-argued = t-argued
t-argued ⊔ t-tested = t-tested
t-argued ⊔ t-pwp = t-pwp
t-argued ⊔ t-proven = t-proven
t-tested ⊔ t-open = t-tested
t-tested ⊔ t-argued = t-tested
t-tested ⊔ t-tested = t-tested
t-tested ⊔ t-pwp = t-pwp
t-tested ⊔ t-proven = t-proven
t-pwp ⊔ t-open = t-pwp
t-pwp ⊔ t-argued = t-pwp
t-pwp ⊔ t-tested = t-pwp
t-pwp ⊔ t-pwp = t-pwp
t-pwp ⊔ t-proven = t-proven
t-proven ⊔ t-open = t-proven
t-proven ⊔ t-argued = t-proven
t-proven ⊔ t-tested = t-proven
t-proven ⊔ t-pwp = t-proven
t-proven ⊔ t-proven = t-proven

-- The meet (sequence): the weakest step.
infixl 7 _⊓_
_⊓_ : Token → Token → Token
t-open ⊓ t-open = t-open
t-open ⊓ t-argued = t-open
t-open ⊓ t-tested = t-open
t-open ⊓ t-pwp = t-open
t-open ⊓ t-proven = t-open
t-argued ⊓ t-open = t-open
t-argued ⊓ t-argued = t-argued
t-argued ⊓ t-tested = t-argued
t-argued ⊓ t-pwp = t-argued
t-argued ⊓ t-proven = t-argued
t-tested ⊓ t-open = t-open
t-tested ⊓ t-argued = t-argued
t-tested ⊓ t-tested = t-tested
t-tested ⊓ t-pwp = t-tested
t-tested ⊓ t-proven = t-tested
t-pwp ⊓ t-open = t-open
t-pwp ⊓ t-argued = t-argued
t-pwp ⊓ t-tested = t-tested
t-pwp ⊓ t-pwp = t-pwp
t-pwp ⊓ t-proven = t-pwp
t-proven ⊓ t-open = t-open
t-proven ⊓ t-argued = t-argued
t-proven ⊓ t-tested = t-tested
t-proven ⊓ t-pwp = t-pwp
t-proven ⊓ t-proven = t-proven

rank-⊔ : ∀ a b → rank (a ⊔ b) ≡ max (rank a) (rank b)
rank-⊔ t-open t-open = refl
rank-⊔ t-open t-argued = refl
rank-⊔ t-open t-tested = refl
rank-⊔ t-open t-pwp = refl
rank-⊔ t-open t-proven = refl
rank-⊔ t-argued t-open = refl
rank-⊔ t-argued t-argued = refl
rank-⊔ t-argued t-tested = refl
rank-⊔ t-argued t-pwp = refl
rank-⊔ t-argued t-proven = refl
rank-⊔ t-tested t-open = refl
rank-⊔ t-tested t-argued = refl
rank-⊔ t-tested t-tested = refl
rank-⊔ t-tested t-pwp = refl
rank-⊔ t-tested t-proven = refl
rank-⊔ t-pwp t-open = refl
rank-⊔ t-pwp t-argued = refl
rank-⊔ t-pwp t-tested = refl
rank-⊔ t-pwp t-pwp = refl
rank-⊔ t-pwp t-proven = refl
rank-⊔ t-proven t-open = refl
rank-⊔ t-proven t-argued = refl
rank-⊔ t-proven t-tested = refl
rank-⊔ t-proven t-pwp = refl
rank-⊔ t-proven t-proven = refl

rank-⊓ : ∀ a b → rank (a ⊓ b) ≡ min (rank a) (rank b)
rank-⊓ t-open t-open = refl
rank-⊓ t-open t-argued = refl
rank-⊓ t-open t-tested = refl
rank-⊓ t-open t-pwp = refl
rank-⊓ t-open t-proven = refl
rank-⊓ t-argued t-open = refl
rank-⊓ t-argued t-argued = refl
rank-⊓ t-argued t-tested = refl
rank-⊓ t-argued t-pwp = refl
rank-⊓ t-argued t-proven = refl
rank-⊓ t-tested t-open = refl
rank-⊓ t-tested t-argued = refl
rank-⊓ t-tested t-tested = refl
rank-⊓ t-tested t-pwp = refl
rank-⊓ t-tested t-proven = refl
rank-⊓ t-pwp t-open = refl
rank-⊓ t-pwp t-argued = refl
rank-⊓ t-pwp t-tested = refl
rank-⊓ t-pwp t-pwp = refl
rank-⊓ t-pwp t-proven = refl
rank-⊓ t-proven t-open = refl
rank-⊓ t-proven t-argued = refl
rank-⊓ t-proven t-tested = refl
rank-⊓ t-proven t-pwp = refl
rank-⊓ t-proven t-proven = refl

cast : ∀ {x y m n} → x ≡ m → y ≡ n → m ≤ℕ n → x ≤ℕ y
cast refl refl p = p

⊔-mono : ∀ {a a′ b b′} → a ≤T a′ → b ≤T b′ → (a ⊔ b) ≤T (a′ ⊔ b′)
⊔-mono {a} {a′} {b} {b′} p q = cast (rank-⊔ a b) (rank-⊔ a′ b′) (max-mono (rank a) (rank a′) (rank b) (rank b′) p q)

⊓-mono : ∀ {a a′ b b′} → a ≤T a′ → b ≤T b′ → (a ⊓ b) ≤T (a′ ⊓ b′)
⊓-mono {a} {a′} {b} {b′} p q = cast (rank-⊓ a b) (rank-⊓ a′ b′) (min-mono (rank a) (rank a′) (rank b) (rank b′) p q)

TokenOps : OrderedOps Token
TokenOps = record
  { _≤_ = _≤T_ ; _+_ = _⊔_ ; _*_ = _⊓_
  ; +-mono = λ {a} {a′} {b} {b′} → ⊔-mono {a} {a′} {b} {b′}
  ; *-mono = λ {a} {a′} {b} {b′} → ⊓-mono {a} {a′} {b} {b′} }

module Status = S-2 TokenOps

-- S-2 for the tokens: a status built from attempts by join and meet
-- never falls when the attempts rise.
status-monotone : {A : Set} (e : Expr A) (ρ ρ′ : A → Token) →
                  (∀ x → ρ x ≤T ρ′ x) → Status.eval e ρ ≤T Status.eval e ρ′
status-monotone = Status.monotone

-- "A new attempt does not lower a status."
attempt-does-not-lower : ∀ a b → a ≤T (a ⊔ b)
attempt-does-not-lower a b =
  cast {m = rank a} refl (rank-⊔ a b) (≤-max-l (rank a) (rank b))

-- "A row's status may only be as strong as the weakest step."
step-does-not-raise : ∀ a b → (a ⊓ b) ≤T a
step-does-not-raise a b =
  cast {n = rank a} (rank-⊓ a b) refl (min-≤-l (rank a) (rank b))

-- The falsifier of S-1, row 2, does not fire: meet(proven, argued) is argued.
row-2 : t-proven ⊓ t-argued ≡ t-argued
row-2 = refl

row-2-not-proven : ¬ (t-proven ⊓ t-argued ≡ t-proven)
row-2-not-proven ()

-- A worked row. Three legs: the row needs leg 0 then leg 1, or else leg 2.
data Leg : Set where
  leg0 leg1 leg2 : Leg

row : Expr Leg
row = (atom leg0 ⊗ atom leg1) ⊕ atom leg2

before : Leg → Token
before leg0 = t-proven
before leg1 = t-argued
before leg2 = t-open

after : Leg → Token
after leg0 = t-proven
after leg1 = t-pwp
after leg2 = t-tested

before≤after : ∀ x → before x ≤T after x
before≤after leg0 = tt
before≤after leg1 = tt
before≤after leg2 = tt

row-before : Status.eval row before ≡ t-argued
row-before = refl

row-after : Status.eval row after ≡ t-pwp
row-after = refl

row-rises : Status.eval row before ≤T Status.eval row after
row-rises = status-monotone row before after before≤after

------------------------------------------------------------------------
-- 3. Two refutations. Each shows that a hypothesis of S-2 is needed.

infix 4 _≤B_
_≤B_ : Bool → Bool → Set
false ≤B _     = ⊤
true  ≤B true  = ⊤
true  ≤B false = ⊥

≤B-true : ∀ b → b ≤B true
≤B-true false = tt
≤B-true true  = tt

or : Bool → Bool → Bool
or false b = b
or true  b = true

and : Bool → Bool → Bool
and false b = false
and true  b = b

not : Bool → Bool
not false = true
not true  = false

xor : Bool → Bool → Bool
xor false b = b
xor true  b = not b

or-mono : ∀ a a′ b b′ → a ≤B a′ → b ≤B b′ → or a b ≤B or a′ b′
or-mono false false b b′ p q = q
or-mono false true  b b′ p q = ≤B-true b
or-mono true  true  b b′ p q = tt

-- 3a. "Positive" is needed. Add one antitone operation (a retraction, a
-- negation) to the language and the theorem fails, in an algebra where
-- both ⊕ and ⊗ are monotone.
data SExpr (A : Set) : Set where
  atom : A → SExpr A
  _⊕_  : SExpr A → SExpr A → SExpr A
  _⊗_  : SExpr A → SExpr A → SExpr A
  neg  : SExpr A → SExpr A

evalS : {A : Set} → SExpr A → (A → Bool) → Bool
evalS (atom x) ρ = ρ x
evalS (e ⊕ f)  ρ = or (evalS e ρ) (evalS f ρ)
evalS (e ⊗ f)  ρ = and (evalS e ρ) (evalS f ρ)
evalS (neg e)  ρ = not (evalS e ρ)

all-false all-true : ⊤ → Bool
all-false _ = false
all-true  _ = true

signed-not-monotone :
  ¬ ((e : SExpr ⊤) (ρ ρ′ : ⊤ → Bool) →
     (∀ x → ρ x ≤B ρ′ x) → evalS e ρ ≤B evalS e ρ′)
signed-not-monotone h = h (neg (atom tt)) all-false all-true (λ _ → tt)

-- 3b. "Both operations are monotone" is needed. Keep the language
-- positive and keep ⊕ monotone (or-mono above), but let ⊗ be xor.
module Xor = Eval or xor

idB : Bool → Bool
idB b = b

const-true : Bool → Bool
const-true _ = true

xor-not-monotone :
  ¬ ((e : Expr Bool) (ρ ρ′ : Bool → Bool) →
     (∀ x → ρ x ≤B ρ′ x) → Xor.eval e ρ ≤B Xor.eval e ρ′)
xor-not-monotone h = h (atom false ⊗ atom true) idB const-true ≤B-true
