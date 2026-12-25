(* SPDX-License-Identifier: MPL-2.0 *)
(* Scratch sketch, not a receipt. Rocq transcription of SameWorld.agda (Ladder A, rungs A0-A3, A5, A6). *)
(* Agda module parameters are Section variables here. Agda [Set] is [Set],
   [_≡_] is [eq], [Σ] is [sigT], [_×_] is [prod], [⊥] is [Empty_set],
   [⊤] is [unit]. *)

From Coq Require Import List Bool.
Import ListNotations.

Definition sym {A : Set} {x y : A} (p : x = y) : y = x :=
  match p with eq_refl => eq_refl end.

Definition trans {A : Set} {x y z : A} (p : x = y) : y = z -> x = z :=
  match p with eq_refl => fun q => q end.

Definition subst {A : Set} (C : A -> Set) {x y : A} (p : x = y) : C x -> C y :=
  match p with eq_refl => fun c => c end.

(* A0. Vocabulary. A world is a deterministic machine.
   In is the input of one tick. W is the world state. *)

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

    Theorem sim_refl : forall {w}, sim w w.
    Proof. intros w js. reflexivity. Defined.

    Theorem sim_sym : forall {w w'}, sim w w' -> sim w' w.
    Proof. intros w w' e js. exact (sym (e js)). Defined.

    Theorem sim_trans : forall {w w' w''}, sim w w' -> sim w' w'' -> sim w w''.
    Proof. intros w w' w'' e f js. exact (trans (e js) (f js)). Defined.

    Record Bisimulation (R : W -> W -> Set) : Set := {
      now : forall {w w'}, R w w' -> see w = see w';
      later : forall {w w'}, R w w' -> forall i, R (step w i) (step w' i)
    }.

    Theorem sim_bisim : Bisimulation sim.
    Proof.
      constructor.
      - intros w w' e. exact (e []).
      - intros w w' e i js. exact (e (i :: js)).
    Defined.

    (* The coinduction principle, proved by induction on the input word:
       every bisimulation is inside sim. *)
    Theorem greatest : forall {R : W -> W -> Set},
      Bisimulation R -> forall {w w'}, R w w' -> sim w w'.
    Proof.
      intros R b w w' r js. revert w w' r.
      induction js as [|i js IH]; intros w w' r.
      - exact (now R b r).
      - exact (IH _ _ (later R b r i)).
    Defined.
  End View.

  (* Two subjects. *)
  Section Two.
    Context {P1 P2 : Set}.
    Variables (see1 : W -> P1) (see2 : W -> P2).

    (* A1. Two percepts of one state. The witness is the state. *)
    Definition Coherent (p1 : P1) (p2 : P2) : Set :=
      {w : W & ((see1 w = p1) * (see2 w = p2))%type}.

    (* A2. Two experiences of one world. The witness is the start state. *)
    Definition SameWorld (b1 : list In -> P1) (b2 : list In -> P2) : Set :=
      {w : W & ((forall js, beh see1 w js = b1 js) *
                (forall js, beh see2 w js = b2 js))%type}.

    (* What a host shows to two seats from one state is of the same world. *)
    Theorem sound : forall w, SameWorld (beh see1 w) (beh see2 w).
    Proof. intro w. exists w. split; intro js; reflexivity. Defined.

    Definition after {P : Set} (b : list In -> P) (i : In) (js : list In) : P :=
      b (i :: js).

    (* The same world stays the same world after any input. *)
    Theorem stable : forall {b1 b2}, SameWorld b1 b2 ->
      forall i, SameWorld (after b1 i) (after b2 i).
    Proof.
      intros b1 b2 [w [e1 e2]] i. exists (step w i). split; intro js.
      - exact (e1 (i :: js)).
      - exact (e2 (i :: js)).
    Defined.

    (* A5. Coherent at each moment. This is weaker than SameWorld. *)
    Definition Moments (b1 : list In -> P1) (b2 : list In -> P2) : Set :=
      forall js, Coherent (b1 js) (b2 js).

    Theorem weaker : forall {b1 b2}, SameWorld b1 b2 -> Moments b1 b2.
    Proof.
      intros b1 b2 [w [e1 e2]] js. exists (run w js).
      exact (e1 js, e2 js).
    Defined.
  End Two.

  (* A6. Unwinding: a hidden input does not change what a seat sees. *)
  Section Secret.
    Context {P : Set}.
    Variables (see : W -> P) (hidden : In -> bool) (approx : W -> W -> Set).
    Hypothesis approx_trans :
      forall {a b c}, approx a b -> approx b c -> approx a c.
    Hypothesis out : forall {w w'}, approx w w' -> see w = see w'.
    Hypothesis same :
      forall {w w'}, approx w w' -> forall i, approx (step w i) (step w' i).
    Hypothesis hide : forall w i, hidden i = true -> approx (step w i) w.

    Fixpoint purge (js : list In) : list In :=
      match js with
      | [] => []
      | i :: js => if hidden i then purge js else i :: purge js
      end.

    Theorem lemma : forall {w w'}, approx w w' ->
      forall js, approx (run w js) (run w' (purge js)).
    Proof.
      intros w w' r js. revert w w' r.
      induction js as [|i js IH]; intros w w' r; simpl.
      - exact r.
      - destruct (hidden i) eqn:eq.
        + exact (IH _ _ (approx_trans (hide w i eq) r)).
        + exact (IH _ _ (same r i)).
    Defined.

    Theorem no_leak : forall {w}, approx w w ->
      forall js, see (run w js) = see (run w (purge js)).
    Proof. intros w r js. exact (out (lemma r js)). Defined.
  End Secret.
End World.

(* A5, the converse fails. Each moment is possible. The story is not. *)

Module Gaslight.
  (* The world is one bit that never changes.
     Subject 1 sees the bit. Subject 2 sees nothing. *)
  Definition still (b : bool) (_ : unit) : bool := b.

  Definition see1 (b : bool) : bool := b.
  Definition see2 (_ : bool) : unit := tt.

  (* An experience that shows true first, and false after that. *)
  Definition turn (js : list unit) : bool :=
    match js with [] => true | _ :: _ => false end.

  Definition blank (_ : list unit) : unit := tt.

  Theorem moments : Moments unit bool see1 see2 turn blank.
  Proof.
    intros [|i js].
    - exists true. split; reflexivity.
    - exists false. split; reflexivity.
  Defined.

  Definition T (b : bool) : Set := if b then unit else Empty_set.

  Theorem not_same : SameWorld unit bool still see1 see2 turn blank -> Empty_set.
  Proof.
    intros [w [e1 _]].
    exact (subst T (trans (sym (e1 [])) (e1 [tt])) tt).
  Defined.
End Gaslight.

Print Assumptions sound.
Print Assumptions stable.
Print Assumptions greatest.
Print Assumptions weaker.
Print Assumptions no_leak.
Print Assumptions Gaslight.not_same.
