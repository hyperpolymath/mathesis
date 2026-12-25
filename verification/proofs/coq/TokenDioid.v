(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** S-2 proved once, for every dioid, and what a morphism does to a status
    expression, Rocq leg, re-proved.

    Source of truth: verification/proofs/agda/TokenDioid.agda. This file
    restates the same definitions and proves the same theorems again; it is
    not a translation. What that file says is not proved (that the local
    records match the kernel's) is not proved here.

    Correspondence choices:
    - Agda's modules [Eval], [Ordered] and [HomEval] are sections, so after
      them [eval] takes the signature as its first argument, the laws of the
      order take the signature and the records they use, and [hom_eval] takes
      the two signatures and the morphism.
    - Agda's order on a dioid is [prec]; it has values in [Prop]. Its laws
      are [prec_refl], [prec_trans], [prec_antisym], [plus_mono],
      [times_mono_l], [times_mono_r] and [times_mono].
    - Agda's module [TokenOrdered] is the application of these names to
      [tokenSig], [token_algebra] and [token_dioid].
    - Agda's [token-eval-mono-≤] is [token_eval_mono_le]; its [low-∨],
      [low-∧], [high-∨] and [high-∧] are [low_join], [low_meet], [high_join]
      and [high_meet].
    - The projections of [OrderedAlgebra] are written with the prefix
      [TokenMonotone], because TokenAlgebra also has a [Carrier].

    The import cone is this file, TokenAlgebra, TokenMonotone, TokenSeven,
    TokenLattice and the prelude. *)

Require Import TokenLattice.
Require Import TokenAlgebra.
Require TokenMonotone.
Import TokenMonotone(Expr(..), OrderedAlgebra(..)).
Import TokenAlgebra.
Require Import TokenSeven.

Section Eval.
  Variable S : Signature.
  Context {V : Set}.

  Fixpoint eval (rho : V -> Carrier S) (e : Expr V) : Carrier S :=
    match e with
    | atom v => rho v
    | alt e f => splus S (eval rho e) (eval rho f)
    | seq e f => stimes S (eval rho e) (eval rho f)
    end.

  Theorem eval_cong : forall rho sigma : V -> Carrier S,
    (forall v, rho v = sigma v) -> forall e, eval rho e = eval sigma e.
  Proof.
    intros rho sigma H e; induction e as [v | e IHe f IHf | e IHe f IHf]; simpl.
    - apply H.
    - rewrite IHe, IHf; reflexivity.
    - rewrite IHe, IHf; reflexivity.
  Qed.
End Eval.

(** * Every dioid is ordered, and positive evaluation is monotone *)

Section Ordered.
  Variable S : Signature.
  Variable R : ResourceAlgebra S.
  Variable D : Dioid S.

  Definition prec (a b : Carrier S) : Prop := splus S a b = b.

  Theorem prec_refl : forall a, prec a a.
  Proof. exact (splus_idem S R). Qed.

  Theorem prec_trans : forall x y z, prec x y -> prec y z -> prec x z.
  Proof.
    unfold prec; intros x y z p q.
    exact (eq_trans (f_equal (splus S x) (eq_sym q))
      (eq_trans (eq_sym (splus_assoc S R x y z))
        (eq_trans (f_equal (fun w => splus S w z) p) q))).
  Qed.

  Theorem prec_antisym : forall x y, prec x y -> prec y x -> x = y.
  Proof.
    unfold prec; intros x y p q.
    exact (eq_trans (eq_sym q) (eq_trans (splus_comm S R y x) p)).
  Qed.

  Theorem interchange : forall a c b d,
    splus S (splus S a c) (splus S b d) = splus S (splus S a b) (splus S c d).
  Proof.
    intros a c b d.
    rewrite (splus_assoc S R a c), <- (splus_assoc S R c b d),
      (splus_comm S R c b), (splus_assoc S R b c d), (splus_assoc S R a b).
    reflexivity.
  Qed.

  Theorem plus_mono : forall a b c d,
    prec a b -> prec c d -> prec (splus S a c) (splus S b d).
  Proof.
    unfold prec; intros a b c d p q.
    rewrite (interchange a c b d), p, q; reflexivity.
  Qed.

  Theorem times_mono_l : forall a c d,
    prec c d -> prec (stimes S a c) (stimes S a d).
  Proof.
    unfold prec; intros a c d q.
    rewrite <- (distrib_l S D a c d), q; reflexivity.
  Qed.

  Theorem times_mono_r : forall a b c,
    prec a b -> prec (stimes S a c) (stimes S b c).
  Proof.
    unfold prec; intros a b c p.
    rewrite <- (distrib_r S D c a b), p; reflexivity.
  Qed.

  Theorem times_mono : forall a b c d,
    prec a b -> prec c d -> prec (stimes S a c) (stimes S b d).
  Proof.
    intros a b c d p q.
    exact (prec_trans _ _ _ (times_mono_l a c d q) (times_mono_r a b d p)).
  Qed.

  (** A dioid is an instance of the hypotheses of TokenMonotone. *)
  Definition ordered : OrderedAlgebra := {|
    TokenMonotone.Carrier := Carrier S;
    TokenMonotone.prec := prec;
    TokenMonotone.oplus := splus S;
    TokenMonotone.otimes := stimes S;
    TokenMonotone.oplus_mono := plus_mono;
    TokenMonotone.otimes_mono := times_mono
  |}.

  Theorem eval_mono : forall (V : Set) (rho sigma : V -> Carrier S),
    (forall v, prec (rho v) (sigma v)) ->
    forall e, prec (eval S rho e) (eval S sigma e).
  Proof.
    intros V rho sigma H e; induction e as [v | e IHe f IHf | e IHe f IHf]; simpl.
    - apply H.
    - apply plus_mono; assumption.
    - apply times_mono; assumption.
  Qed.
End Ordered.

(** * A morphism commutes with evaluation *)

Theorem hom_eval : forall (S T : Signature) (h : Hom S T) (V : Set)
  (rho : V -> Carrier S) (e : Expr V),
  hmap S T h (eval S rho e) = eval T (fun v => hmap S T h (rho v)) e.
Proof.
  intros S T h V rho e; induction e as [v | e IHe f IHf | e IHe f IHf]; simpl.
  - reflexivity.
  - rewrite (hmap_splus S T h), IHe, IHf; reflexivity.
  - rewrite (hmap_stimes S T h), IHe, IHf; reflexivity.
Qed.

(** * The tokens: S-2 by instantiation *)

Theorem token_eval_mono_dioid : forall (V : Set) (rho sigma : V -> Token),
  (forall v, join (rho v) (sigma v) = sigma v) ->
  forall e, join (eval tokenSig rho e) (eval tokenSig sigma e)
            = eval tokenSig sigma e.
Proof. exact (eval_mono tokenSig token_algebra token_dioid). Qed.

Theorem token_eval_mono_le : forall (V : Set) (rho sigma : V -> Token),
  (forall v, le (rho v) (sigma v)) ->
  forall e, le (eval tokenSig rho e) (eval tokenSig sigma e).
Proof.
  intros V rho sigma H e.
  exact (join_to_le _ _
    (eval_mono tokenSig token_algebra token_dioid V rho sigma
       (fun v => le_to_join (rho v) (sigma v) (H v)) e)).
Qed.

Theorem grade_eval : forall (V : Set) (rho : V -> Token) (e : Expr V),
  grade (eval tokenSig rho e) = eval minMaxSig (fun v => grade (rho v)) e.
Proof. exact (hom_eval tokenSig minMaxSig grade_hom). Qed.

(** * The seven values over the tokens *)

Definition sevenSig : Signature := {|
  Carrier := Seven;
  splus := join7;
  stimes := meet7;
  szero := open7;
  sone := proven7
|}.

Definition chain_hom : Hom sevenSig tokenSig := {|
  hmap := chain : Carrier sevenSig -> Carrier tokenSig;
  hmap_splus := chain_join;
  hmap_stimes := chain_meet;
  hmap_zero := eq_refl;
  hmap_one := eq_refl
|}.

Theorem chain_eval : forall (V : Set) (rho : V -> Seven) (e : Expr V),
  chain (eval sevenSig rho e) = eval tokenSig (fun v => chain (rho v)) e.
Proof. exact (hom_eval sevenSig tokenSig chain_hom). Qed.

(** Two sections of [chain]: the lower and the upper member of each fibre. *)
Definition low (t : Token) : Seven :=
  match t with
  | open' => open7
  | argued => mixed
  | tested => tested7
  | postulated => postulated7
  | proven => proven7
  end.

Definition high (t : Token) : Seven :=
  match t with
  | open' => open7
  | argued => argued7
  | tested => both
  | postulated => postulated7
  | proven => proven7
  end.

Theorem chain_low : forall t, chain (low t) = t.
Proof. intros []; reflexivity. Qed.

Theorem low_join : forall a b, low (join a b) = join7 (low a) (low b).
Proof. intros [] []; reflexivity. Qed.

Theorem low_meet : forall a b, low (meet a b) = meet7 (low a) (low b).
Proof. intros [] []; reflexivity. Qed.

Theorem chain_high : forall t, chain (high t) = t.
Proof. intros []; reflexivity. Qed.

Theorem high_join : forall a b, high (join a b) = join7 (high a) (high b).
Proof. intros [] []; reflexivity. Qed.

Theorem high_meet : forall a b, high (meet a b) = meet7 (high a) (high b).
Proof. intros [] []; reflexivity. Qed.

Definition low_hom : Hom tokenSig sevenSig := {|
  hmap := low : Carrier tokenSig -> Carrier sevenSig;
  hmap_splus := low_join;
  hmap_stimes := low_meet;
  hmap_zero := eq_refl;
  hmap_one := eq_refl
|}.

Definition high_hom : Hom tokenSig sevenSig := {|
  hmap := high : Carrier tokenSig -> Carrier sevenSig;
  hmap_splus := high_join;
  hmap_stimes := high_meet;
  hmap_zero := eq_refl;
  hmap_one := eq_refl
|}.

(** Each result in the chain is the image of a result in the seven values. *)
Theorem chain_image : forall (V : Set) (tau : V -> Token) (e : Expr V),
  eval tokenSig tau e = chain (eval sevenSig (fun v => low (tau v)) e).
Proof.
  intros V tau e.
  exact (eq_sym (eq_trans (chain_eval V (fun v => low (tau v)) e)
    (eval_cong tokenSig (fun v => chain (low (tau v))) tau
       (fun v => chain_low (tau v)) e))).
Qed.
