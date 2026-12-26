(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** Statement S-1 in packaged form, Rocq leg, re-proved: the five status
    tokens are a resource algebra that is a dioid in which zero annihilates,
    and [grade] is a strict morphism into the MinMax signature.

    Source of truth: verification/proofs/agda/TokenAlgebra.agda. This file
    restates the same definitions and proves the same theorems again; it is
    not a translation. What that file says is not proved (that these local
    records match the kernel's, field for field; the direction of the
    kernel's induced order; that MinMax itself satisfies the laws) is not
    proved here.

    Correspondence choices:
    - The fields of [Signature] are [Carrier], [splus] (alternatives),
      [stimes] (sequence), [szero] and [sone]. The law fields are named
      after them, with [_l] and [_r] for Agda's superscripts.
    - [ResourceAlgebra], [Dioid] and [Annihilating] have only equations as
      fields, and are in [Prop] here. [Hom] carries its map and is in [Set],
      as in Agda, so [grade_hom] is a definition.
    - The field [map] of Agda's [Hom] is [hmap].
    - Agda's names for the two directions of the induced order are
      [le_to_join] and [join_to_le].

    The import cone is this file, TokenLattice and the prelude. *)

Require Import TokenLattice.

Theorem cong2 : forall (A B C : Set) (f : A -> B -> C) (a a' : A) (b b' : B),
  a = a' -> b = b' -> f a b = f a' b'.
Proof. intros A B C f a a' b b' [] []; reflexivity. Qed.

Record Signature : Type := {
  Carrier : Set;
  splus : Carrier -> Carrier -> Carrier;
  stimes : Carrier -> Carrier -> Carrier;
  szero : Carrier;
  sone : Carrier
}.

Record ResourceAlgebra (S : Signature) : Prop := {
  splus_assoc : forall a b c, splus S (splus S a b) c = splus S a (splus S b c);
  splus_comm : forall a b, splus S a b = splus S b a;
  splus_idem : forall a, splus S a a = a;
  splus_unit_l : forall a, splus S (szero S) a = a;
  stimes_assoc :
    forall a b c, stimes S (stimes S a b) c = stimes S a (stimes S b c);
  stimes_unit_l : forall a, stimes S (sone S) a = a;
  stimes_unit_r : forall a, stimes S a (sone S) = a
}.

Record Dioid (S : Signature) : Prop := {
  distrib_l : forall a b c,
    stimes S a (splus S b c) = splus S (stimes S a b) (stimes S a c);
  distrib_r : forall a b c,
    stimes S (splus S b c) a = splus S (stimes S b a) (stimes S c a)
}.

Record Annihilating (S : Signature) : Prop := {
  zero_l : forall a, stimes S (szero S) a = szero S;
  zero_r : forall a, stimes S a (szero S) = szero S
}.

Record Hom (S T : Signature) : Set := {
  hmap : Carrier S -> Carrier T;
  hmap_splus : forall a b, hmap (splus S a b) = splus T (hmap a) (hmap b);
  hmap_stimes : forall a b, hmap (stimes S a b) = stimes T (hmap a) (hmap b);
  hmap_zero : hmap (szero S) = szero T;
  hmap_one : hmap (sone S) = sone T
}.

(** * The tokens *)

Definition tokenSig : Signature := {|
  Carrier := Token;
  splus := join;
  stimes := meet;
  szero := open';
  sone := proven
|}.

Definition minMaxSig : Signature := {|
  Carrier := Grade;
  splus := oplus;
  stimes := otimes;
  szero := inf;
  sone := fin 0
|}.

Theorem token_algebra : ResourceAlgebra tokenSig.
Proof.
  constructor.
  - exact join_assoc.
  - exact join_comm.
  - exact join_idem.
  - exact join_unit.
  - exact meet_assoc.
  - exact meet_unit.
  - intros a. exact (eq_trans (meet_comm a proven) (meet_unit a)).
Qed.

Theorem token_dioid : Dioid tokenSig.
Proof.
  constructor.
  - exact meet_distrib_join.
  - intros a b c.
    exact (eq_trans (meet_comm (join b c) a)
             (eq_trans (meet_distrib_join a b c)
                (cong2 _ _ _ join _ _ _ _ (meet_comm a b) (meet_comm a c)))).
Qed.

Theorem token_annihilating : Annihilating tokenSig.
Proof.
  constructor.
  - exact meet_zero.
  - intros a. exact (eq_trans (meet_comm a open') (meet_zero a)).
Qed.

Definition grade_hom : Hom tokenSig minMaxSig := {|
  hmap := grade : Carrier tokenSig -> Carrier minMaxSig;
  hmap_splus := grade_join;
  hmap_stimes := grade_meet;
  hmap_zero := eq_refl;
  hmap_one := eq_refl
|}.

(** * The order induced by the alternatives is the token order *)

Theorem le_to_join : forall a b, le a b -> join a b = b.
Proof. intros [] [] H; first [reflexivity | discriminate H]. Qed.

Theorem join_to_le : forall a b, join a b = b -> le a b.
Proof. intros [] [] H; first [reflexivity | discriminate H]. Qed.
