(* SPDX-License-Identifier: MPL-2.0 *)
(* Scratch sketch, not a receipt. Rocq transcription of SameWorldCommon.agda (Ladder A, rung A9). *)
(* The common world without quotient types. Two states are the same in the
   common world when a chain of "subject 1 cannot tell apart" and "subject 2
   cannot tell apart" joins them.
   Agda [Set] is [Set], [_≡_] is [eq], [⊥] is [Empty_set], [⊤] is [unit]. *)

From Coq Require Import List.
Import ListNotations.

(* Copied from SameWorld.v so that this file compiles alone. *)

Definition sym {A : Set} {x y : A} (p : x = y) : y = x :=
  match p with eq_refl => eq_refl end.

Definition trans {A : Set} {x y z : A} (p : x = y) : y = z -> x = z :=
  match p with eq_refl => fun q => q end.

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

    Theorem sim_sym : forall {w w'}, sim w w' -> sim w' w.
    Proof. intros w w' e js. exact (sym (e js)). Defined.
  End View.
End World.

Module Gaslight.
  (* The world is one bit that never changes.
     Subject 1 sees the bit. Subject 2 sees nothing. *)
  Definition still (b : bool) (_ : unit) : bool := b.

  Definition T (b : bool) : Set := if b then unit else Empty_set.
End Gaslight.

(* End of the copied part. *)

Section Common.
  Variables (In W : Set) (step : W -> In -> W).
  Context {P1 P2 : Set}.
  Variables (see1 : W -> P1) (see2 : W -> P2).

  (* A chain of steps. Each step is one subject who cannot tell apart. *)
  Inductive chain : W -> W -> Set :=
  | done : forall {w}, chain w w
  | via1 : forall {a b c}, sim In W step see1 a b -> chain b c -> chain a c
  | via2 : forall {a b c}, sim In W step see2 a b -> chain b c -> chain a c.

  Definition in1 {a b} (e : sim In W step see1 a b) : chain a b := via1 e done.

  Definition in2 {a b} (e : sim In W step see2 a b) : chain a b := via2 e done.

  Fixpoint chain_trans {a b c} (r : chain a b) : chain b c -> chain a c :=
    match r with
    | done => fun s => s
    | via1 e r => fun s => via1 e (chain_trans r s)
    | via2 e r => fun s => via2 e (chain_trans r s)
    end.

  Fixpoint chain_sym {a b} (r : chain a b) : chain b a :=
    match r with
    | done => done
    | via1 e r => chain_trans (chain_sym r) (in1 (sim_sym In W step see1 e))
    | via2 e r => chain_trans (chain_sym r) (in2 (sim_sym In W step see2 e))
    end.

  (* The common world is a world again: a step respects the chains. *)
  Fixpoint chain_step {a b} (r : chain a b) : forall i, chain (step a i) (step b i) :=
    match r with
    | done => fun i => done
    | via1 e r => fun i => via1 (fun js => e (i :: js)) (chain_step r i)
    | via2 e r => fun i => via2 (fun js => e (i :: js)) (chain_step r i)
    end.

  (* It is the least such relation: every reflexive and transitive
     relation that holds both "cannot tell apart" relations holds it. *)
  Theorem least : forall (R : W -> W -> Set),
    (forall {w}, R w w) -> (forall {a b c}, R a b -> R b c -> R a c) ->
    (forall {a b}, sim In W step see1 a b -> R a b) ->
    (forall {a b}, sim In W step see2 a b -> R a b) ->
    forall {a b}, chain a b -> R a b.
  Proof.
    intros R r t f1 f2 a b s.
    induction s as [w | a b c e s IH | a b c e s IH].
    - exact (r w).
    - exact (t _ _ _ (f1 _ _ e) IH).
    - exact (t _ _ _ (f2 _ _ e) IH).
  Defined.

  (* The pushout property without quotient types: a function that both
     subjects' relations respect is a function on the common world. *)
  Theorem common : forall {X : Set} (f : W -> X),
    (forall {a b}, sim In W step see1 a b -> f a = f b) ->
    (forall {a b}, sim In W step see2 a b -> f a = f b) ->
    forall {a b}, chain a b -> f a = f b.
  Proof.
    intros X f g1 g2 a b s.
    induction s as [w | a b c e s IH | a b c e s IH].
    - reflexivity.
    - exact (trans (g1 _ _ e) IH).
    - exact (trans (g2 _ _ e) IH).
  Defined.
End Common.

(* A refutation. The view of subject 1 is not a function on the common
   world. The world is one bit that never changes. Subject 1 sees the
   bit. Subject 2 sees nothing. *)

Module NoView.
  Import Gaslight.

  Local Notation chain := (chain unit bool still (fun b => b) (fun _ => tt)).

  Theorem merged : chain true false.
  Proof. exact (in2 unit bool still (fun b => b) (fun _ => tt)
    (a := true) (b := false) (fun _ => eq_refl)). Defined.

  Theorem no_view : (forall a b, chain a b -> a = b) -> Empty_set.
  Proof. intros v. exact (subst T (v _ _ merged) tt). Defined.
End NoView.

Print Assumptions chain_trans.
Print Assumptions chain_sym.
Print Assumptions chain_step.
Print Assumptions least.
Print Assumptions common.
Print Assumptions NoView.no_view.
