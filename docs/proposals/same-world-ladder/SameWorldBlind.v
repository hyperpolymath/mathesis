(* SPDX-License-Identifier: MPL-2.0 *)
(* Scratch sketch, not a receipt. Rocq transcription of SameWorldBlind.agda (Ladder A, rung A7). *)
(* This is a refutation: "cannot tell apart" does not give "equal state" in
   the world itself. [Set] is [Set], [_≡_] is [eq], [⊥] is [Empty_set],
   [⊤] is [unit]. *)

From Coq Require Import List Bool.
Import ListNotations.

(* Copied from SameWorld.v so that this file compiles alone. *)

Definition subst {A : Set} (C : A -> Set) {x y : A} (p : x = y) : C x -> C y :=
  match p with eq_refl => fun c => c end.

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
End World.

Module Gaslight.
  Definition still (b : bool) (_ : unit) : bool := b.

  Definition T (b : bool) : Set := if b then unit else Empty_set.
End Gaslight.

(* End of the copied part. *)

Module Blind.
  (* The world is one bit that never changes. The subject sees nothing. *)
  Import Gaslight.

  Definition see (_ : bool) : unit := tt.

  (* The subject cannot tell true from false. *)
  Theorem blind : sim unit bool still see true false.
  Proof. intro js. reflexivity. Defined.

  (* The two states are not equal. *)
  Theorem apart : true = false -> Empty_set.
  Proof. intro e. exact (subst T e tt). Defined.

  (* So the claim "sim w w' gives w = w'" is false in this world. *)
  Theorem no_collapse :
    (forall w w', sim unit bool still see w w' -> w = w') -> Empty_set.
  Proof. intro c. exact (apart (c true false blind)). Defined.
End Blind.

Print Assumptions Blind.blind.
Print Assumptions Blind.apart.
Print Assumptions Blind.no_collapse.
