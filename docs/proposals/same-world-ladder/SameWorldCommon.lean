-- SPDX-License-Identifier: MPL-2.0
-- Scratch sketch, not a receipt. Lean 4 transcription of SameWorldCommon.agda (Ladder A, rung A9).
-- The common world without quotient types. Two states are the same in the
-- common world when a chain of "subject 1 cannot tell apart" and "subject 2
-- cannot tell apart" joins them.
-- Agda `Set` is `Type`, `⊥` is `Empty`, `⊤` is `Unit`. Equality is in `Prop`,
-- so `sim` is in `Prop`. The chain is in `Type`. The relation `R` in `least`
-- is in `Sort u`, which covers `Type` (the Agda statement) and `Prop`.
-- Core Lean only: no imports.

universe u

-- Copied from SameWorld.lean so that this file compiles alone.

theorem sym {A : Type} {x y : A} : x = y → y = x
  | rfl => rfl

theorem trans {A : Type} {x y z : A} : x = y → y = z → x = z
  | rfl, q => q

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

theorem sim_sym {w w' : W} (e : sim step see w w') : sim step see w' w :=
  fun js => sym (e js)

end View
end World

namespace Gaslight

-- The world is one bit that never changes.
-- Subject 1 sees the bit. Subject 2 sees nothing.
def still (b : Bool) (_ : Unit) : Bool := b

def T : Bool → Type
  | true => Unit
  | false => Empty

end Gaslight

-- End of the copied part.

section Common
variable {In W : Type} (step : W → In → W)
variable {P1 P2 : Type} (see1 : W → P1) (see2 : W → P2)

-- A chain of steps. Each step is one subject who cannot tell apart.
inductive chain : W → W → Type where
  | done : ∀ {w}, chain w w
  | via1 : ∀ {a b c}, sim step see1 a b → chain b c → chain a c
  | via2 : ∀ {a b c}, sim step see2 a b → chain b c → chain a c

def in1 {a b : W} (e : sim step see1 a b) : chain step see1 see2 a b :=
  .via1 e .done

def in2 {a b : W} (e : sim step see2 a b) : chain step see1 see2 a b :=
  .via2 e .done

def chain_trans {a b c : W} :
    chain step see1 see2 a b → chain step see1 see2 b c → chain step see1 see2 a c
  | .done, s => s
  | .via1 e r, s => .via1 e (chain_trans r s)
  | .via2 e r, s => .via2 e (chain_trans r s)

def chain_sym {a b : W} : chain step see1 see2 a b → chain step see1 see2 b a
  | .done => .done
  | .via1 e r =>
      chain_trans step see1 see2 (chain_sym r) (in1 step see1 see2 (sim_sym step see1 e))
  | .via2 e r =>
      chain_trans step see1 see2 (chain_sym r) (in2 step see1 see2 (sim_sym step see2 e))

-- The common world is a world again: a step respects the chains.
def chain_step {a b : W} :
    chain step see1 see2 a b → ∀ i, chain step see1 see2 (step a i) (step b i)
  | .done, _ => .done
  | .via1 e r, i => .via1 (fun js => e (i :: js)) (chain_step r i)
  | .via2 e r, i => .via2 (fun js => e (i :: js)) (chain_step r i)

-- It is the least such relation: every reflexive and transitive
-- relation that holds both "cannot tell apart" relations holds it.
def least (R : W → W → Sort u)
    (r : ∀ {w}, R w w) (t : ∀ {a b c}, R a b → R b c → R a c)
    (f1 : ∀ {a b}, sim step see1 a b → R a b)
    (f2 : ∀ {a b}, sim step see2 a b → R a b) :
    ∀ {a b : W}, chain step see1 see2 a b → R a b
  | _, _, .done => r
  | _, _, .via1 e s => t (f1 e) (least R r t f1 f2 s)
  | _, _, .via2 e s => t (f2 e) (least R r t f1 f2 s)

-- The pushout property without quotient types: a function that both
-- subjects' relations respect is a function on the common world.
theorem common {X : Type} (f : W → X)
    (g1 : ∀ {a b}, sim step see1 a b → f a = f b)
    (g2 : ∀ {a b}, sim step see2 a b → f a = f b) :
    ∀ {a b : W}, chain step see1 see2 a b → f a = f b
  | _, _, .done => rfl
  | _, _, .via1 e s => _root_.trans (g1 e) (common f g1 g2 s)
  | _, _, .via2 e s => _root_.trans (g2 e) (common f g1 g2 s)

end Common

-- A refutation. The view of subject 1 is not a function on the common
-- world. The world is one bit that never changes. Subject 1 sees the
-- bit. Subject 2 sees nothing.

namespace NoView
open Gaslight (still T)

def merged : chain still (fun b => b) (fun _ => ()) true false :=
  in2 still (fun b => b) (fun _ => ()) (fun _ => rfl)

def no_view (v : ∀ a b, chain still (fun b => b) (fun _ => ()) a b → a = b) : Empty :=
  subst T (v _ _ merged) ()

end NoView

#print axioms chain_trans
#print axioms chain_sym
#print axioms chain_step
#print axioms least
#print axioms common
#print axioms NoView.no_view
