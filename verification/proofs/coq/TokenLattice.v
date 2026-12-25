(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** The token lattice (statement S-1), Rocq leg, re-proved.

    Source of truth: verification/proofs/agda/TokenLattice.agda. This file
    restates the same definitions, clause for clause, and proves the same
    theorems again; it is not a translation. What that file says is not
    proved (the match with the kernel's own MinMax) is not proved here.

    Correspondence choices:
    - Agda's meet, join and order are [meet], [join] and [le]; its [open]
      token (with a prime) is [open'].
    - Agda's own lists and append are the prelude's [list] and [app].
    - Agda's [min], [max], and the two MinMax operations are [gmin], [gmax],
      [oplus] and [otimes], defined here, not the standard library's.
    - Agda's [Perm] is a relation in [Prop] here.

    Only the prelude is used: no [Require]. *)

Inductive Token : Set := open' | argued | tested | postulated | proven.

(** Sequence: the weakest step. *)
Definition meet (a b : Token) : Token :=
  match a, b with
  | open', open' => open'
  | open', argued => open'
  | open', tested => open'
  | open', postulated => open'
  | open', proven => open'
  | argued, open' => open'
  | argued, argued => argued
  | argued, tested => argued
  | argued, postulated => argued
  | argued, proven => argued
  | tested, open' => open'
  | tested, argued => argued
  | tested, tested => tested
  | tested, postulated => tested
  | tested, proven => tested
  | postulated, open' => open'
  | postulated, argued => argued
  | postulated, tested => tested
  | postulated, postulated => postulated
  | postulated, proven => postulated
  | proven, open' => open'
  | proven, argued => argued
  | proven, tested => tested
  | proven, postulated => postulated
  | proven, proven => proven
  end.

(** Alternatives: the best attempt. *)
Definition join (a b : Token) : Token :=
  match a, b with
  | open', open' => open'
  | open', argued => argued
  | open', tested => tested
  | open', postulated => postulated
  | open', proven => proven
  | argued, open' => argued
  | argued, argued => argued
  | argued, tested => tested
  | argued, postulated => postulated
  | argued, proven => proven
  | tested, open' => tested
  | tested, argued => tested
  | tested, tested => tested
  | tested, postulated => postulated
  | tested, proven => proven
  | postulated, open' => postulated
  | postulated, argued => postulated
  | postulated, tested => postulated
  | postulated, postulated => postulated
  | postulated, proven => proven
  | proven, open' => proven
  | proven, argued => proven
  | proven, tested => proven
  | proven, postulated => proven
  | proven, proven => proven
  end.

(** * Row 2: the meet and the join are lawful *)

Theorem meet_comm : forall a b, meet a b = meet b a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet_assoc : forall a b c, meet (meet a b) c = meet a (meet b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem meet_idem : forall a, meet a a = a.
Proof. intros []; reflexivity. Qed.

Theorem meet_unit : forall a, meet proven a = a.
Proof. intros []; reflexivity. Qed.

Theorem meet_zero : forall a, meet open' a = open'.
Proof. intros []; reflexivity. Qed.

Theorem join_comm : forall a b, join a b = join b a.
Proof. intros [] []; reflexivity. Qed.

Theorem join_assoc : forall a b c, join (join a b) c = join a (join b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem join_idem : forall a, join a a = a.
Proof. intros []; reflexivity. Qed.

Theorem join_unit : forall a, join open' a = a.
Proof. intros []; reflexivity. Qed.

Theorem absorb_meet_join : forall a b, meet a (join a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem absorb_join_meet : forall a b, join a (meet a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet_distrib_join :
  forall a b c, meet a (join b c) = join (meet a b) (meet a c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem join_distrib_meet :
  forall a b c, join a (meet b c) = meet (join a b) (join a c).
Proof. intros [] [] []; reflexivity. Qed.

(** The order of the chain: a is at most b when the weakest of the two is a. *)
Definition le (a b : Token) : Prop := meet a b = a.

Theorem meet_proven_argued : meet proven argued = argued.
Proof. reflexivity. Qed.

(** The falsifier of row 2 is refuted. *)
Theorem falsifier_row2 : meet proven argued = proven -> False.
Proof. discriminate. Qed.

(** Row 7, one direction: a weakest step never raises a level. *)
Theorem meet_lower : forall a b, le (meet a b) a.
Proof. intros [] []; reflexivity. Qed.

(** The weakest step is monotone. *)
Theorem meet_mono : forall a b c, le a b -> le (meet a c) (meet b c).
Proof. unfold le; intros [] [] [] H; first [reflexivity | discriminate H]. Qed.

(** * Row 12: the status fold over attempts is the join *)

Fixpoint fold (l : list Token) : Token :=
  match l with
  | nil => open'
  | cons x xs => join x (fold xs)
  end.

Theorem fold_app : forall xs ys, fold (app xs ys) = join (fold xs) (fold ys).
Proof.
  induction xs as [| x xs IH]; intros ys; simpl.
  - symmetry; apply join_unit.
  - rewrite IH; symmetry; apply join_assoc.
Qed.

Theorem fold_swap :
  forall x y xs, fold (cons x (cons y xs)) = fold (cons y (cons x xs)).
Proof.
  intros x y xs; simpl.
  rewrite <- join_assoc, (join_comm x y); apply join_assoc.
Qed.

Theorem fold_repeat :
  forall x xs, fold (cons x (cons x xs)) = fold (cons x xs).
Proof.
  intros x xs; simpl. rewrite <- join_assoc, join_idem; reflexivity.
Qed.

(** Permutations, generated by adjacent swaps. *)
Inductive Perm : list Token -> list Token -> Prop :=
  | p_refl : forall xs, Perm xs xs
  | p_prep : forall xs ys x, Perm xs ys -> Perm (cons x xs) (cons x ys)
  | p_swap : forall xs x y, Perm (cons x (cons y xs)) (cons y (cons x xs))
  | p_trans : forall xs ys zs, Perm xs ys -> Perm ys zs -> Perm xs zs.

(** Two orders of one fold give one status: the falsifier of row 12 is
    refuted. *)
Theorem fold_perm : forall xs ys, Perm xs ys -> fold xs = fold ys.
Proof.
  intros xs ys p; induction p as [xs | xs ys x p IH | xs x y | xs ys zs p IHp q IHq].
  - reflexivity.
  - simpl; rewrite IH; reflexivity.
  - apply fold_swap.
  - rewrite IHp; exact IHq.
Qed.

Theorem fold_app_comm : forall xs ys, fold (app xs ys) = fold (app ys xs).
Proof. intros xs ys; rewrite !fold_app; apply join_comm. Qed.

Theorem fold_app_idem : forall xs, fold (app xs xs) = fold xs.
Proof. intros xs; rewrite fold_app; apply join_idem. Qed.

(** * S-1: an injective strict map into a local copy of MinMax *)

Inductive Grade : Set := fin (n : nat) | inf.

Fixpoint gmin (m n : nat) {struct m} : nat :=
  match m, n with
  | O, _ => O
  | S _, O => O
  | S m', S n' => S (gmin m' n')
  end.

Fixpoint gmax (m n : nat) {struct m} : nat :=
  match m, n with
  | O, n => n
  | S m', O => S m'
  | S m', S n' => S (gmax m' n')
  end.

(** Alternatives in MinMax: the minimum ("the better path"). *)
Definition oplus (g h : Grade) : Grade :=
  match g, h with
  | fin m, fin n => fin (gmin m n)
  | fin m, inf => fin m
  | inf, h => h
  end.

(** Sequence in MinMax: the maximum ("the worst hop"). *)
Definition otimes (g h : Grade) : Grade :=
  match g, h with
  | fin m, fin n => fin (gmax m n)
  | fin _, inf => inf
  | inf, _ => inf
  end.

Definition grade (t : Token) : Grade :=
  match t with
  | proven => fin 0
  | postulated => fin 1
  | tested => fin 2
  | argued => fin 3
  | open' => inf
  end.

Theorem grade_zero : grade open' = inf.
Proof. reflexivity. Qed.

Theorem grade_one : grade proven = fin 0.
Proof. reflexivity. Qed.

Theorem grade_join : forall a b, grade (join a b) = oplus (grade a) (grade b).
Proof. intros [] []; reflexivity. Qed.

Theorem grade_meet : forall a b, grade (meet a b) = otimes (grade a) (grade b).
Proof. intros [] []; reflexivity. Qed.

Theorem grade_injective : forall a b, grade a = grade b -> a = b.
Proof. intros [] [] H; first [reflexivity | discriminate H]. Qed.
