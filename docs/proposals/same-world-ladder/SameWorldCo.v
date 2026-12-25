(* SPDX-License-Identifier: MPL-2.0 *)
(* Scratch sketch, not a receipt. Rocq transcription of SameWorldCo.agda (Ladder A, rung A4). *)
(* The coinductive form. The Agda coinductive records are [CoInductive] types
   with one constructor each (positive style). The Agda fields are functions
   that match on the constructor. Agda [Set] is [Set], [_≡_] is [eq],
   [Σ] is [sigT], [_×_] is [prod]. No checker flag is changed. *)

From Coq Require Import List.
Import ListNotations.

(* Copied from SameWorld.v so that this file compiles alone. *)

Section World.
  Variables (In W : Set) (step : W -> In -> W).

  Fixpoint run (w : W) (js : list In) : W :=
    match js with
    | [] => w
    | i :: js => run (step w i) js
    end.

  (* A view (an Umwelt) is a function from the world state to a percept. *)
  Section View.
    Context {P : Set}.
    Variable see : W -> P.

    (* The experience of the subject: the percept after each input word. *)
    Definition beh (w : W) (js : list In) : P := see (run w js).

    (* A3. Two states that this subject cannot tell apart, whatever happens. *)
    Definition sim (w w' : W) : Set := forall js, beh w js = beh w' js.
  End View.

  (* Two subjects. *)
  Section Two.
    Context {P1 P2 : Set}.
    Variables (see1 : W -> P1) (see2 : W -> P2).

    (* A1. Two percepts of one state. The witness is the state. *)
    Definition Coherent (p1 : P1) (p2 : P2) : Set :=
      {w : W & ((see1 w = p1) * (see2 w = p2))%type}.
  End Two.
End World.

(* End of the copied part. *)

(* The experience as one infinite object (the final coalgebra). *)
CoInductive Beh (In P : Set) : Set :=
  mkBeh : P -> (In -> Beh In P) -> Beh In P.
Arguments mkBeh {In P} _ _.

Definition head {In P : Set} (b : Beh In P) : P :=
  match b with mkBeh h _ => h end.

Definition tail {In P : Set} (b : Beh In P) : In -> Beh In P :=
  match b with mkBeh _ t => t end.

(* Bisimilar experiences. In this profile it is a relation, not equality. *)
CoInductive bisim {In P : Set} (b b' : Beh In P) : Set :=
  mkBisim : head b = head b' ->
            (forall i, bisim (tail b i) (tail b' i)) -> bisim b b'.
Arguments mkBisim {In P b b'} _ _.

Definition head_eq {In P : Set} {b b' : Beh In P} (r : bisim b b') :
  head b = head b' :=
  match r with mkBisim h _ => h end.

Definition tail_bisim {In P : Set} {b b' : Beh In P} (r : bisim b b') :
  forall i, bisim (tail b i) (tail b' i) :=
  match r with mkBisim _ t => t end.

(* Two percept alphabets: bisimilar up to a relation between percepts. *)
CoInductive Lift {In P1 P2 : Set} (T : P1 -> P2 -> Set)
  (b1 : Beh In P1) (b2 : Beh In P2) : Set :=
  mkLift : T (head b1) (head b2) ->
           (forall i, Lift T (tail b1 i) (tail b2 i)) -> Lift T b1 b2.
Arguments mkLift {In P1 P2 T b1 b2} _ _.

Definition headT {In P1 P2 : Set} {T : P1 -> P2 -> Set}
  {b1 : Beh In P1} {b2 : Beh In P2} (l : Lift T b1 b2) :
  T (head b1) (head b2) :=
  match l with mkLift h _ => h end.

Definition tailT {In P1 P2 : Set} {T : P1 -> P2 -> Set}
  {b1 : Beh In P1} {b2 : Beh In P2} (l : Lift T b1 b2) :
  forall i, Lift T (tail b1 i) (tail b2 i) :=
  match l with mkLift _ t => t end.

Section Co.
  Variables (In W : Set) (step : W -> In -> W).

  Section One.
    Context {P : Set}.
    Variable see : W -> P.

    CoFixpoint unfold (w : W) : Beh In P :=
      mkBeh (see w) (fun i => unfold (step w i)).

    (* The coinductive relation and the word relation agree. *)
    CoFixpoint sim_to_bisim {w w' : W} (e : sim In W step see w w') :
      bisim (unfold w) (unfold w') :=
      @mkBisim In P (unfold w) (unfold w') (e [])
        (fun i => @sim_to_bisim (step w i) (step w' i) (fun js => e (i :: js))).

    Theorem bisim_to_sim : forall {w w'},
      bisim (unfold w) (unfold w') -> sim In W step see w w'.
    Proof.
      intros w w' r js. revert w w' r.
      induction js as [|i js IH]; intros w w' r.
      - exact (head_eq r).
      - exact (IH _ _ (tail_bisim r i)).
    Defined.
  End One.

  Section Both.
    Context {P1 P2 : Set}.
    Variables (see1 : W -> P1) (see2 : W -> P2).

    (* One world gives two experiences that agree up to Coherent, for ever. *)
    CoFixpoint one_world (w : W) :
      Lift (Coherent W see1 see2) (unfold see1 w) (unfold see2 w) :=
      @mkLift In P1 P2 (Coherent W see1 see2) (unfold see1 w) (unfold see2 w)
        (existT _ w (eq_refl, eq_refl))
        (fun i => one_world (step w i)).
  End Both.
End Co.

Print Assumptions unfold.
Print Assumptions sim_to_bisim.
Print Assumptions bisim_to_sim.
Print Assumptions one_world.
