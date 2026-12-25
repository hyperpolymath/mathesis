(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** The seven-value candidate of experiment X-PF1, Rocq leg, re-proved.

    Source of truth: verification/proofs/agda/TokenSeven.agda. This file
    restates the same definitions, clause for clause, and proves the same
    theorems again; it is not a translation. What that file says is not
    proved (freeness of the lattice; whether any use of a token tells the
    members of a fibre apart) is not proved here.

    Correspondence choices:
    - Agda's subscript 7 is a plain 7; its meet and join of seven values are
      [meet7] and [join7], and the laws are named after them.
    - Agda's [chain-𝟘], [chain-𝟙], [chain-∨] and [chain-∧] are [chain_zero],
      [chain_one], [chain_join] and [chain_meet].
    - [Fibre] has values in [Set], as in Agda, so [fibres] computes.
    - Agda's own sum of two equations is the prelude's [or].

    The import cone is this file, TokenLattice and the prelude. *)

Require Import TokenLattice.

Inductive Seven : Set :=
  open7 | mixed | argued7 | tested7 | both | postulated7 | proven7.

Definition meet7 (a b : Seven) : Seven :=
  match a, b with
  | open7, open7 => open7
  | open7, mixed => open7
  | open7, argued7 => open7
  | open7, tested7 => open7
  | open7, both => open7
  | open7, postulated7 => open7
  | open7, proven7 => open7
  | mixed, open7 => open7
  | mixed, mixed => mixed
  | mixed, argued7 => mixed
  | mixed, tested7 => mixed
  | mixed, both => mixed
  | mixed, postulated7 => mixed
  | mixed, proven7 => mixed
  | argued7, open7 => open7
  | argued7, mixed => mixed
  | argued7, argued7 => argued7
  | argued7, tested7 => mixed
  | argued7, both => argued7
  | argued7, postulated7 => argued7
  | argued7, proven7 => argued7
  | tested7, open7 => open7
  | tested7, mixed => mixed
  | tested7, argued7 => mixed
  | tested7, tested7 => tested7
  | tested7, both => tested7
  | tested7, postulated7 => tested7
  | tested7, proven7 => tested7
  | both, open7 => open7
  | both, mixed => mixed
  | both, argued7 => argued7
  | both, tested7 => tested7
  | both, both => both
  | both, postulated7 => both
  | both, proven7 => both
  | postulated7, open7 => open7
  | postulated7, mixed => mixed
  | postulated7, argued7 => argued7
  | postulated7, tested7 => tested7
  | postulated7, both => both
  | postulated7, postulated7 => postulated7
  | postulated7, proven7 => postulated7
  | proven7, open7 => open7
  | proven7, mixed => mixed
  | proven7, argued7 => argued7
  | proven7, tested7 => tested7
  | proven7, both => both
  | proven7, postulated7 => postulated7
  | proven7, proven7 => proven7
  end.

Definition join7 (a b : Seven) : Seven :=
  match a, b with
  | open7, open7 => open7
  | open7, mixed => mixed
  | open7, argued7 => argued7
  | open7, tested7 => tested7
  | open7, both => both
  | open7, postulated7 => postulated7
  | open7, proven7 => proven7
  | mixed, open7 => mixed
  | mixed, mixed => mixed
  | mixed, argued7 => argued7
  | mixed, tested7 => tested7
  | mixed, both => both
  | mixed, postulated7 => postulated7
  | mixed, proven7 => proven7
  | argued7, open7 => argued7
  | argued7, mixed => argued7
  | argued7, argued7 => argued7
  | argued7, tested7 => both
  | argued7, both => both
  | argued7, postulated7 => postulated7
  | argued7, proven7 => proven7
  | tested7, open7 => tested7
  | tested7, mixed => tested7
  | tested7, argued7 => both
  | tested7, tested7 => tested7
  | tested7, both => both
  | tested7, postulated7 => postulated7
  | tested7, proven7 => proven7
  | both, open7 => both
  | both, mixed => both
  | both, argued7 => both
  | both, tested7 => both
  | both, both => both
  | both, postulated7 => postulated7
  | both, proven7 => proven7
  | postulated7, open7 => postulated7
  | postulated7, mixed => postulated7
  | postulated7, argued7 => postulated7
  | postulated7, tested7 => postulated7
  | postulated7, both => postulated7
  | postulated7, postulated7 => postulated7
  | postulated7, proven7 => proven7
  | proven7, open7 => proven7
  | proven7, mixed => proven7
  | proven7, argued7 => proven7
  | proven7, tested7 => proven7
  | proven7, both => proven7
  | proven7, postulated7 => proven7
  | proven7, proven7 => proven7
  end.

(** * The seven values are a distributive lattice *)

Theorem meet7_comm : forall a b, meet7 a b = meet7 b a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet7_assoc : forall a b c, meet7 (meet7 a b) c = meet7 a (meet7 b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem meet7_idem : forall a, meet7 a a = a.
Proof. intros []; reflexivity. Qed.

Theorem meet7_unit : forall a, meet7 proven7 a = a.
Proof. intros []; reflexivity. Qed.

Theorem meet7_zero : forall a, meet7 open7 a = open7.
Proof. intros []; reflexivity. Qed.

Theorem join7_comm : forall a b, join7 a b = join7 b a.
Proof. intros [] []; reflexivity. Qed.

Theorem join7_assoc : forall a b c, join7 (join7 a b) c = join7 a (join7 b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem join7_idem : forall a, join7 a a = a.
Proof. intros []; reflexivity. Qed.

Theorem join7_unit : forall a, join7 open7 a = a.
Proof. intros []; reflexivity. Qed.

Theorem absorb_meet7_join7 : forall a b, meet7 a (join7 a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem absorb_join7_meet7 : forall a b, join7 a (meet7 a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet7_distrib_join7 :
  forall a b c, meet7 a (join7 b c) = join7 (meet7 a b) (meet7 a c).
Proof. intros [] [] []; reflexivity. Qed.

(** * The link to the chain *)

Definition chain (a : Seven) : Token :=
  match a with
  | proven7 => proven
  | postulated7 => postulated
  | both => tested
  | tested7 => tested
  | argued7 => argued
  | mixed => argued
  | open7 => open'
  end.

Theorem chain_zero : chain open7 = open'.
Proof. reflexivity. Qed.

Theorem chain_one : chain proven7 = proven.
Proof. reflexivity. Qed.

Theorem chain_join : forall a b, chain (join7 a b) = join (chain a) (chain b).
Proof. intros [] []; reflexivity. Qed.

Theorem chain_meet : forall a b, chain (meet7 a b) = meet (chain a) (chain b).
Proof. intros [] []; reflexivity. Qed.

Theorem forgets_mixed : chain mixed = chain argued7.
Proof. reflexivity. Qed.

Theorem forgets_both : chain both = chain tested7.
Proof. reflexivity. Qed.

Theorem mixed_ne_argued : mixed = argued7 -> False.
Proof. discriminate. Qed.

Theorem both_ne_tested : both = tested7 -> False.
Proof. discriminate. Qed.

(** The two fibres with more than one member, and no other. *)
Inductive Fibre : Seven -> Seven -> Set :=
  | same : forall a, Fibre a a
  | ma : Fibre mixed argued7
  | am : Fibre argued7 mixed
  | bt : Fibre both tested7
  | tb : Fibre tested7 both.

Definition fibres : forall a b, chain a = chain b -> Fibre a b.
Proof.
  intros [] [] H;
    first [exact (same _) | exact ma | exact am | exact bt | exact tb
          | discriminate H].
Defined.

(** Not a chain: argued and tested are incomparable in the seven values. *)
Theorem not_a_chain :
  (meet7 argued7 tested7 = argued7) \/ (meet7 argued7 tested7 = tested7) ->
  False.
Proof. intros [H | H]; discriminate H. Qed.
