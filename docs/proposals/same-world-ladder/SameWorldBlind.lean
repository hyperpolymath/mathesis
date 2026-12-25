-- SPDX-License-Identifier: MPL-2.0
-- Scratch sketch, not a receipt. Lean 4 transcription of SameWorldBlind.agda (Ladder A, rung A7).
-- This is a refutation: "cannot tell apart" does not give "equal state" in the
-- world itself. Agda `Set` is `Type`, `⊥` is `Empty`, `⊤` is `Unit`. Equality
-- is in `Prop`, so `sim` is in `Prop`. Core Lean only: no imports.

-- Copied from SameWorld.lean so that this file compiles alone.

def subst {A : Type} (C : A → Type) {x y : A} : x = y → C x → C y
  | rfl, c => c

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
end World

namespace Gaslight

def still (b : Bool) (_ : Unit) : Bool := b

def T : Bool → Type
  | true => Unit
  | false => Empty

end Gaslight

-- End of the copied part.

namespace Blind

-- The world is one bit that never changes. The subject sees nothing.
open Gaslight (still T)

def see (_ : Bool) : Unit := ()

-- The subject cannot tell true from false.
theorem blind : sim still see true false := fun _ => rfl

-- The two states are not equal.
def apart (e : true = false) : Empty := subst T e ()

-- So the claim "sim w w' gives w = w'" is false in this world.
def no_collapse (c : ∀ w w', sim still see w w' → w = w') : Empty :=
  apart (c true false blind)

end Blind

#print axioms Blind.blind
#print axioms Blind.apart
#print axioms Blind.no_collapse
