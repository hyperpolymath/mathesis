(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** Positive evaluation is monotone (statement S-2), Rocq leg, re-proved.

    Source of truth: verification/proofs/agda/TokenMonotone.agda. This file
    restates the same definitions and proves the same theorems again; it is
    not a translation. What that file says is not proved (that the kernel's
    ordered resource algebra is an instance) is not proved here.

    Correspondence choices:
    - The fields of [OrderedAlgebra] are [Carrier], [prec], [oplus],
      [otimes], [oplus_mono] and [otimes_mono]. The first two operations hide
      the MinMax ones of TokenLattice, as the Agda import does.
    - Agda's order field has values in [Set]; [prec] has values in [Prop],
      as [le] of TokenLattice does.
    - Agda's module [Positive] is a section, so after it [eval] and
      [eval_mono] take the algebra as their first argument.
    - Agda's [⊓-mono₂], [⊔-mono₂], [≤-antisym] and [≤-resp] are
      [meet_mono2], [join_mono2], [le_antisym] and [le_resp].

    The import cone is this file, TokenLattice and the prelude. *)

Require Import TokenLattice.

Record OrderedAlgebra : Type := {
  Carrier : Set;
  prec : Carrier -> Carrier -> Prop;
  oplus : Carrier -> Carrier -> Carrier;
  otimes : Carrier -> Carrier -> Carrier;
  oplus_mono : forall a b c d,
    prec a b -> prec c d -> prec (oplus a c) (oplus b d);
  otimes_mono : forall a b c d,
    prec a b -> prec c d -> prec (otimes a c) (otimes b d)
}.

(** Positive expressions: atoms, alternatives and sequence, nothing else. *)
Inductive Expr (V : Set) : Set :=
  | atom : V -> Expr V
  | alt : Expr V -> Expr V -> Expr V
  | seq : Expr V -> Expr V -> Expr V.

Arguments atom {V} v.
Arguments alt {V} e f.
Arguments seq {V} e f.

Section Positive.
  Variable A : OrderedAlgebra.
  Context {V : Set}.

  Fixpoint eval (rho : V -> Carrier A) (e : Expr V) : Carrier A :=
    match e with
    | atom v => rho v
    | alt e f => oplus A (eval rho e) (eval rho f)
    | seq e f => otimes A (eval rho e) (eval rho f)
    end.

  Theorem eval_mono : forall rho sigma : V -> Carrier A,
    (forall v, prec A (rho v) (sigma v)) ->
    forall e, prec A (eval rho e) (eval sigma e).
  Proof.
    intros rho sigma H e; induction e as [v | e IHe f IHf | e IHe f IHf]; simpl.
    - apply H.
    - apply oplus_mono; assumption.
    - apply otimes_mono; assumption.
  Qed.
End Positive.

(** * The tokens: both operations are monotone in both arguments *)

Theorem meet_mono2 :
  forall a b c d, le a b -> le c d -> le (meet a c) (meet b d).
Proof.
  unfold le; intros [] [] [] [] H K;
    first [reflexivity | discriminate H | discriminate K].
Qed.

Theorem join_mono2 :
  forall a b c d, le a b -> le c d -> le (join a c) (join b d).
Proof.
  unfold le; intros [] [] [] [] H K;
    first [reflexivity | discriminate H | discriminate K].
Qed.

Theorem le_antisym : forall a b, le a b -> le b a -> a = b.
Proof.
  unfold le; intros [] [] H K;
    first [reflexivity | discriminate H | discriminate K].
Qed.

(** A new attempt does not lower a folded status. *)
Theorem join_upper : forall a b, le a (join b a).
Proof. intros [] []; reflexivity. Qed.

Theorem attempt_never_lowers : forall x xs, le (fold xs) (fold (cons x xs)).
Proof. intros x xs; exact (join_upper (fold xs) x). Qed.

Definition tokenAlgebra : OrderedAlgebra := {|
  Carrier := Token;
  prec := le;
  oplus := join;
  otimes := meet;
  oplus_mono := join_mono2;
  otimes_mono := meet_mono2
|}.

Theorem token_eval_mono : forall (V : Set) (rho sigma : V -> Token),
  (forall v, le (rho v) (sigma v)) ->
  forall e, le (eval tokenAlgebra rho e) (eval tokenAlgebra sigma e).
Proof. intros V; exact (@eval_mono tokenAlgebra V). Qed.

(** The falsifier of S-2 is refuted: values in the opposite order can only
    be equal. *)
Theorem falsifier_S_2 : forall (V : Set) (rho sigma : V -> Token),
  (forall v, le (rho v) (sigma v)) ->
  forall e, le (eval tokenAlgebra sigma e) (eval tokenAlgebra rho e) ->
  eval tokenAlgebra rho e = eval tokenAlgebra sigma e.
Proof.
  intros V rho sigma H e ge.
  exact (le_antisym _ _ (token_eval_mono V rho sigma H e) ge).
Qed.

(** * Row 7: retraction never raises a level *)

Theorem le_resp : forall a a' b b', a = a' -> b = b' -> le a' b' -> le a b.
Proof. intros a a' b b' p q r; rewrite p, q; exact r. Qed.

(** Withdrawing one attempt, at any position, never raises the folded
    status. *)
Theorem retraction_never_raises : forall xs x ys,
  le (fold (app xs ys)) (fold (app xs (cons x ys))).
Proof.
  intros xs x ys.
  apply (le_resp _ _ _ _ (fold_app xs ys) (fold_app xs (cons x ys))).
  apply join_mono2.
  - exact (meet_idem (fold xs)).
  - exact (join_upper (fold ys) x).
Qed.
