-- SPDX-License-Identifier: MPL-2.0
-- Scratch sketch, not a receipt. Lean 4 transcription of SameWorldJoint.agda (Ladder A, rung A8).
-- Two subjects together are one subject with the paired view.
-- Agda `Set` is `Type`, `Σ` is `PSigma`. `_×_` is `PProd` on evidence and
-- `Prod` on percepts. Equality is in `Prop`, so `sim` is in `Prop`.
-- Core Lean only: no imports.

-- Copied from SameWorld.lean so that this file compiles alone.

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

end View

-- Two subjects.
section Two
variable {P1 P2 : Type} (see1 : W → P1) (see2 : W → P2)

-- A2. Two experiences of one world. The witness is the start state.
def SameWorld (b1 : List In → P1) (b2 : List In → P2) : Type :=
  Σ' w : W, PProd (∀ js, beh step see1 w js = b1 js)
                  (∀ js, beh step see2 w js = b2 js)

end Two
end World

-- End of the copied part.

theorem cong {A B : Type} (f : A → B) {x y : A} : x = y → f x = f y
  | rfl => rfl

theorem pair_eq {A B : Type} {a a' : A} {b b' : B} :
    a = a' → b = b' → (a, b) = (a', b')
  | rfl, rfl => rfl

section Joint
variable {In W : Type} (step : W → In → W)
variable {P1 P2 : Type} (see1 : W → P1) (see2 : W → P2)

-- The paired view: one subject that sees what both see.
def see12 (w : W) : P1 × P2 := (see1 w, see2 w)

-- The paired subject cannot tell two states apart exactly when
-- neither subject can.
def split {w w' : W} (e : sim step (see12 see1 see2) w w') :
    PProd (sim step see1 w w') (sim step see2 w w') :=
  ⟨fun js => cong Prod.fst (e js), fun js => cong Prod.snd (e js)⟩

theorem join {w w' : W} :
    PProd (sim step see1 w w') (sim step see2 w w') →
    sim step (see12 see1 see2) w w'
  | ⟨e1, e2⟩, js => pair_eq (e1 js) (e2 js)

-- A witness that two experiences are of the same world as w is a state
-- that the paired subject cannot tell apart from w, and conversely.
def to_class {w : W} :
    SameWorld step see1 see2 (beh step see1 w) (beh step see2 w) →
    Σ' w' : W, sim step (see12 see1 see2) w' w
  | ⟨w', e⟩ => ⟨w', join step see1 see2 e⟩

def from_class {w : W} :
    (Σ' w' : W, sim step (see12 see1 see2) w' w) →
    SameWorld step see1 see2 (beh step see1 w) (beh step see2 w)
  | ⟨w', e⟩ => ⟨w', split step see1 see2 e⟩

end Joint

#print axioms split
#print axioms join
#print axioms to_class
#print axioms from_class
