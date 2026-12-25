-- SPDX-License-Identifier: MPL-2.0
-- Scratch sketch, not a receipt. Lean 4 transcription of SameWorld.agda (Ladder A, rungs A0-A3, A5, A6).
-- Agda module parameters are section variables here. Agda `Set` is `Type`, `Σ` is
-- `PSigma`, `_×_` is `PProd`, `⊥` is `Empty`, `⊤` is `Unit`. Equality is in `Prop`,
-- so `sim` is in `Prop`. The relations `R` and `approx` are in `Sort u`, which
-- covers both `Type` (the Agda statement) and `Prop` (needed for `sim_bisim`).
-- Core Lean only: no imports.

universe u

theorem sym {A : Type} {x y : A} : x = y → y = x
  | rfl => rfl

theorem trans {A : Type} {x y z : A} : x = y → y = z → x = z
  | rfl, q => q

def subst {A : Type} (C : A → Type) {x y : A} : x = y → C x → C y
  | rfl, c => c

-- A0. Vocabulary. A world is a deterministic machine.
-- In is the input of one tick. W is the world state.

section World
variable {In W : Type} (step : W → In → W)

def run : W → List In → W
  | w, [] => w
  | w, i :: js => run (step w i) js

-- A view (an Umwelt) is a function from the world state to a percept.
section View
variable {P : Type} (see : W → P)

-- The experience of the subject: the percept after each input word.
def beh (w : W) (js : List In) : P := see (run step w js)

-- A3. Two states that this subject cannot tell apart, whatever happens.
def sim (w w' : W) : Prop := ∀ js, beh step see w js = beh step see w' js

theorem sim_refl {w : W} : sim step see w w := fun _ => rfl

theorem sim_sym {w w' : W} (e : sim step see w w') : sim step see w' w :=
  fun js => sym (e js)

theorem sim_trans {w w' w'' : W} (e : sim step see w w')
    (f : sim step see w' w'') : sim step see w w'' :=
  fun js => _root_.trans (e js) (f js)

structure Bisimulation (R : W → W → Sort u) where
  now : ∀ {w w'}, R w w' → see w = see w'
  later : ∀ {w w'}, R w w' → ∀ i, R (step w i) (step w' i)

def sim_bisim : Bisimulation step see (sim step see) where
  now e := e []
  later e i js := e (i :: js)

-- The coinduction principle, proved by induction on the input word:
-- every bisimulation is inside sim.
theorem greatest {R : W → W → Sort u} (b : Bisimulation step see R) :
    ∀ {w w' : W}, R w w' → sim step see w w'
  | _, _, r, [] => b.now r
  | _, _, r, i :: js => greatest b (b.later r i) js

end View

-- Two subjects.
section Two
variable {P1 P2 : Type} (see1 : W → P1) (see2 : W → P2)

-- A1. Two percepts of one state. The witness is the state.
def Coherent (p1 : P1) (p2 : P2) : Type :=
  Σ' w : W, PProd (see1 w = p1) (see2 w = p2)

-- A2. Two experiences of one world. The witness is the start state.
def SameWorld (b1 : List In → P1) (b2 : List In → P2) : Type :=
  Σ' w : W, PProd (∀ js, beh step see1 w js = b1 js)
                  (∀ js, beh step see2 w js = b2 js)

-- What a host shows to two seats from one state is of the same world.
def sound (w : W) :
    SameWorld step see1 see2 (beh step see1 w) (beh step see2 w) :=
  ⟨w, fun _ => rfl, fun _ => rfl⟩

def after {P : Type} (b : List In → P) (i : In) (js : List In) : P := b (i :: js)

-- The same world stays the same world after any input.
def stable {b1 : List In → P1} {b2 : List In → P2} :
    SameWorld step see1 see2 b1 b2 →
    ∀ i, SameWorld step see1 see2 (after b1 i) (after b2 i)
  | ⟨w, e1, e2⟩, i => ⟨step w i, fun js => e1 (i :: js), fun js => e2 (i :: js)⟩

-- A5. Coherent at each moment. This is weaker than SameWorld.
def Moments (b1 : List In → P1) (b2 : List In → P2) : Type :=
  ∀ js, Coherent see1 see2 (b1 js) (b2 js)

def weaker {b1 : List In → P1} {b2 : List In → P2} :
    SameWorld step see1 see2 b1 b2 → Moments see1 see2 b1 b2
  | ⟨w, e1, e2⟩, js => ⟨run step w js, e1 js, e2 js⟩

end Two

-- A6. Unwinding: a hidden input does not change what a seat sees.
section Secret
variable {P : Type} (see : W → P) (hidden : In → Bool)
  (approx : W → W → Sort u)
  (approx_trans : ∀ {a b c}, approx a b → approx b c → approx a c)
  (out : ∀ {w w'}, approx w w' → see w = see w')
  (same : ∀ {w w'}, approx w w' → ∀ i, approx (step w i) (step w' i))
  (hide : ∀ w i, hidden i = true → approx (step w i) w)

def purge : List In → List In
  | [] => []
  | i :: js => match hidden i with
    | true => purge js
    | false => i :: purge js

def lemma {w w' : W} (r : approx w w') :
    ∀ js, approx (run step w js) (run step w' (purge hidden js))
  | [] => r
  | i :: js => by
    show approx (run step (step w i) js)
      (run step w' (match hidden i with
        | true => purge hidden js
        | false => i :: purge hidden js))
    exact match h : hidden i with
    | true => lemma (approx_trans (hide w i h) r) js
    | false => lemma (same r i) js

include approx_trans out same hide in
theorem no_leak {w : W} (r : approx w w) (js : List In) :
    see (run step w js) = see (run step w (purge hidden js)) :=
  out (lemma step hidden approx approx_trans same hide r js)

end Secret
end World

-- A5, the converse fails. Each moment is possible. The story is not.

namespace Gaslight

-- The world is one bit that never changes.
-- Subject 1 sees the bit. Subject 2 sees nothing.
def still (b : Bool) (_ : Unit) : Bool := b

def see1 (b : Bool) : Bool := b
def see2 (_ : Bool) : Unit := ()

-- An experience that shows true first, and false after that.
def turn : List Unit → Bool
  | [] => true
  | _ :: _ => false

def blank (_ : List Unit) : Unit := ()

def moments : Moments see1 see2 turn blank
  | [] => ⟨true, rfl, rfl⟩
  | _ :: _ => ⟨false, rfl, rfl⟩

def T : Bool → Type
  | true => Unit
  | false => Empty

def not_same : SameWorld still see1 see2 turn blank → Empty
  | ⟨_, e1, _⟩ => subst T (_root_.trans (sym (e1 [])) (e1 [()])) ()

end Gaslight

#print axioms sound
#print axioms stable
#print axioms greatest
#print axioms weaker
#print axioms no_leak
#print axioms Gaslight.not_same
