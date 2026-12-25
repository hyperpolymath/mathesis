(* SPDX-License-Identifier: MPL-2.0 *)
(* Scratch sketch, not a receipt. Rocq transcription of SameWorldJoint.agda (Ladder A, rung A8). *)
(* Two subjects together are one subject with the paired view.
   Agda [Set] is [Set], [_≡_] is [eq], [Σ] is [sigT], [_×_] is [prod]. *)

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

    (* A2. Two experiences of one world. The witness is the start state. *)
    Definition SameWorld (b1 : list In -> P1) (b2 : list In -> P2) : Set :=
      {w : W & ((forall js, beh see1 w js = b1 js) *
                (forall js, beh see2 w js = b2 js))%type}.
  End Two.
End World.

(* End of the copied part. *)

Definition cong {A B : Set} (f : A -> B) {x y : A} (p : x = y) : f x = f y :=
  match p with eq_refl => eq_refl end.

Definition pair_eq {A B : Set} {a a' : A} {b b' : B}
  (p : a = a') (q : b = b') : (a, b) = (a', b') :=
  match p, q with eq_refl, eq_refl => eq_refl end.

Section Joint.
  Variables (In W : Set) (step : W -> In -> W).
  Context {P1 P2 : Set}.
  Variables (see1 : W -> P1) (see2 : W -> P2).

  (* The paired view: one subject that sees what both see. *)
  Definition see12 (w : W) : P1 * P2 := (see1 w, see2 w).

  (* The paired subject cannot tell two states apart exactly when
     neither subject can. *)
  Theorem split : forall {w w'}, sim In W step see12 w w' ->
    (sim In W step see1 w w' * sim In W step see2 w w')%type.
  Proof.
    intros w w' e.
    exact ((fun js => cong fst (e js)), (fun js => cong snd (e js))).
  Defined.

  Theorem join : forall {w w'},
    (sim In W step see1 w w' * sim In W step see2 w w')%type ->
    sim In W step see12 w w'.
  Proof. intros w w' [e1 e2] js. exact (pair_eq (e1 js) (e2 js)). Defined.

  (* A witness that two experiences are of the same world as w is a state
     that the paired subject cannot tell apart from w, and conversely. *)
  Theorem to_class : forall {w},
    SameWorld In W step see1 see2 (beh In W step see1 w) (beh In W step see2 w) ->
    {w' : W & sim In W step see12 w' w}.
  Proof. intros w [w' e]. exists w'. exact (join e). Defined.

  Theorem from_class : forall {w},
    {w' : W & sim In W step see12 w' w} ->
    SameWorld In W step see1 see2 (beh In W step see1 w) (beh In W step see2 w).
  Proof. intros w [w' e]. exists w'. exact (split e). Defined.
End Joint.

Print Assumptions split.
Print Assumptions join.
Print Assumptions to_class.
Print Assumptions from_class.
