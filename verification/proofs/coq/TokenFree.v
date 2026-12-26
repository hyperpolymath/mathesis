(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** In what sense the seven values of experiment X-PF1 are free, Rocq leg,
    re-proved.

    Source of truth: verification/proofs/agda/TokenFree.agda. This file
    restates the same definitions, clause for clause, and proves the same
    theorems again; it is not a translation. What that file says is not
    proved (the count of the free bounded distributive lattice on two
    generators) is not proved here, and [Lattice] is stated here too, not
    imported from a library.

    Correspondence choices:
    - The fields of [Lattice] are [Carrier], [lmeet], [ljoin], [lmeet_comm],
      [lmeet_assoc], [ljoin_comm], [ljoin_assoc], [labsorb_meet_join] and
      [labsorb_join_meet]; the derived laws are [lmeet_idem], [ljoin_idem].
    - Agda's subscript 4 is a plain 4; its meet and join of four values are
      [meet4] and [join4]. Its iota is [iota], and [top₁], [top₂] are
      [top_1], [top_2].
    - Agda's module [Free] is a section, so after it every name in it takes
      the lattice and the two generators as its first arguments.
    - [Shape] has values in [Set], as in Agda, so [shape] computes. [BHom]
      has only equations as fields, and is in [Prop] here.

    The import cone is this file, TokenSeven, TokenLattice and the prelude. *)

Require Import TokenLattice.
Require Import TokenSeven.

Theorem cong2 : forall (A B C : Set) (f : A -> B -> C) (a a' : A) (b b' : B),
  a = a' -> b = b' -> f a b = f a' b'.
Proof. intros A B C f a a' b b' [] []; reflexivity. Qed.

Record Lattice : Type := {
  Carrier : Set;
  lmeet : Carrier -> Carrier -> Carrier;
  ljoin : Carrier -> Carrier -> Carrier;
  lmeet_comm : forall a b, lmeet a b = lmeet b a;
  lmeet_assoc : forall a b c, lmeet (lmeet a b) c = lmeet a (lmeet b c);
  ljoin_comm : forall a b, ljoin a b = ljoin b a;
  ljoin_assoc : forall a b c, ljoin (ljoin a b) c = ljoin a (ljoin b c);
  labsorb_meet_join : forall a b, lmeet a (ljoin a b) = a;
  labsorb_join_meet : forall a b, ljoin a (lmeet a b) = a
}.

Theorem lmeet_idem : forall (L : Lattice) (a : Carrier L), lmeet L a a = a.
Proof.
  intros L a.
  exact (eq_trans (f_equal (lmeet L a) (eq_sym (labsorb_join_meet L a a)))
                  (labsorb_meet_join L a (lmeet L a a))).
Qed.

Theorem ljoin_idem : forall (L : Lattice) (a : Carrier L), ljoin L a a = a.
Proof.
  intros L a.
  exact (eq_trans (f_equal (ljoin L a) (eq_sym (labsorb_meet_join L a a)))
                  (labsorb_join_meet L a (ljoin L a a))).
Qed.

(** The middle four values: mixed, argued, tested, both. *)
Inductive Four : Set := m4 | a4 | t4 | b4.

Definition meet4 (a b : Four) : Four :=
  match a, b with
  | m4, m4 => m4
  | m4, a4 => m4
  | m4, t4 => m4
  | m4, b4 => m4
  | a4, m4 => m4
  | a4, a4 => a4
  | a4, t4 => m4
  | a4, b4 => a4
  | t4, m4 => m4
  | t4, a4 => m4
  | t4, t4 => t4
  | t4, b4 => t4
  | b4, m4 => m4
  | b4, a4 => a4
  | b4, t4 => t4
  | b4, b4 => b4
  end.

Definition join4 (a b : Four) : Four :=
  match a, b with
  | m4, m4 => m4
  | m4, a4 => a4
  | m4, t4 => t4
  | m4, b4 => b4
  | a4, m4 => a4
  | a4, a4 => a4
  | a4, t4 => b4
  | a4, b4 => b4
  | t4, m4 => t4
  | t4, a4 => b4
  | t4, t4 => t4
  | t4, b4 => b4
  | b4, m4 => b4
  | b4, a4 => b4
  | b4, t4 => b4
  | b4, b4 => b4
  end.

Theorem meet4_comm : forall a b, meet4 a b = meet4 b a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet4_assoc : forall a b c, meet4 (meet4 a b) c = meet4 a (meet4 b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem join4_comm : forall a b, join4 a b = join4 b a.
Proof. intros [] []; reflexivity. Qed.

Theorem join4_assoc : forall a b c, join4 (join4 a b) c = join4 a (join4 b c).
Proof. intros [] [] []; reflexivity. Qed.

Theorem absorb_meet4_join4 : forall a b, meet4 a (join4 a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem absorb_join4_meet4 : forall a b, join4 a (meet4 a b) = a.
Proof. intros [] []; reflexivity. Qed.

Theorem meet4_distrib_join4 :
  forall a b c, meet4 a (join4 b c) = join4 (meet4 a b) (meet4 a c).
Proof. intros [] [] []; reflexivity. Qed.

Definition fourLattice : Lattice := {|
  Carrier := Four;
  lmeet := meet4;
  ljoin := join4;
  lmeet_comm := meet4_comm;
  lmeet_assoc := meet4_assoc;
  ljoin_comm := join4_comm;
  ljoin_assoc := join4_assoc;
  labsorb_meet_join := absorb_meet4_join4;
  labsorb_join_meet := absorb_join4_meet4
|}.

(** * The universal property of Four *)

Section Free.
  Variable L : Lattice.
  Variables x y : Carrier L.

  Local Notation "a * b" := (lmeet L a b).
  Local Notation "a + b" := (ljoin L a b).

  Theorem l1 : (x * y) * x = x * y.
  Proof.
    rewrite (lmeet_comm L (x * y) x), <- (lmeet_assoc L x x y), (lmeet_idem L x).
    reflexivity.
  Qed.

  Theorem l2 : (x * y) * y = x * y.
  Proof. rewrite (lmeet_assoc L x y y), (lmeet_idem L y). reflexivity. Qed.

  Theorem l3 : (x * y) * (x + y) = x * y.
  Proof.
    rewrite (lmeet_comm L x y), (lmeet_assoc L y x (x + y)),
      (labsorb_meet_join L x y).
    reflexivity.
  Qed.

  Theorem l4 : x * (x + y) = x.
  Proof. exact (labsorb_meet_join L x y). Qed.

  Theorem l5 : y * (x + y) = y.
  Proof. rewrite (ljoin_comm L x y). exact (labsorb_meet_join L y x). Qed.

  Theorem j1 : (x + y) + x = x + y.
  Proof.
    rewrite (ljoin_comm L (x + y) x), <- (ljoin_assoc L x x y), (ljoin_idem L x).
    reflexivity.
  Qed.

  Theorem j2 : (x + y) + y = x + y.
  Proof. rewrite (ljoin_assoc L x y y), (ljoin_idem L y). reflexivity. Qed.

  Theorem j3 : (x + y) + (x * y) = x + y.
  Proof.
    rewrite (ljoin_comm L x y), (ljoin_assoc L y x (x * y)),
      (labsorb_join_meet L x y).
    reflexivity.
  Qed.

  Theorem j4 : x + (x * y) = x.
  Proof. exact (labsorb_join_meet L x y). Qed.

  Theorem j5 : y + (x * y) = y.
  Proof. rewrite (lmeet_comm L x y). exact (labsorb_join_meet L y x). Qed.

  Definition lift (f : Four) : Carrier L :=
    match f with
    | m4 => x * y
    | a4 => x
    | t4 => y
    | b4 => x + y
    end.

  Theorem lift_a : lift a4 = x.
  Proof. reflexivity. Qed.

  Theorem lift_t : lift t4 = y.
  Proof. reflexivity. Qed.

  Theorem lift_meet : forall f g, lift (meet4 f g) = lift f * lift g.
  Proof.
    intros [] []; simpl; symmetry;
      first [ reflexivity | apply (lmeet_idem L)
            | exact l1 | exact l2 | exact l3 | exact l4 | exact l5
            | rewrite (lmeet_comm L);
              first [ reflexivity | exact l1 | exact l2 | exact l3
                    | exact l4 | exact l5 ] ].
  Qed.

  Theorem lift_join : forall f g, lift (join4 f g) = lift f + lift g.
  Proof.
    intros [] []; simpl; symmetry;
      first [ reflexivity | apply (ljoin_idem L)
            | exact j1 | exact j2 | exact j3 | exact j4 | exact j5
            | rewrite (ljoin_comm L);
              first [ reflexivity | exact j1 | exact j2 | exact j3
                    | exact j4 | exact j5 ] ].
  Qed.

  (** Any map that preserves meet and join and agrees on the two generators
      is [lift]. *)
  Theorem unique : forall G : Four -> Carrier L,
    (forall f g, G (meet4 f g) = G f * G g) ->
    (forall f g, G (join4 f g) = G f + G g) ->
    G a4 = x -> G t4 = y ->
    forall f, G f = lift f.
  Proof.
    intros G Gm Gj ga gt [].
    - exact (eq_trans (Gm a4 t4) (cong2 _ _ _ (lmeet L) _ _ _ _ ga gt)).
    - exact ga.
    - exact gt.
    - exact (eq_trans (Gj a4 t4) (cong2 _ _ _ (ljoin L) _ _ _ _ ga gt)).
  Qed.
End Free.

(** * Four inside Seven *)

Definition iota (f : Four) : Seven :=
  match f with
  | m4 => mixed
  | a4 => argued7
  | t4 => tested7
  | b4 => both
  end.

Theorem iota_meet : forall a b, iota (meet4 a b) = meet7 (iota a) (iota b).
Proof. intros [] []; reflexivity. Qed.

Theorem iota_join : forall a b, iota (join4 a b) = join7 (iota a) (iota b).
Proof. intros [] []; reflexivity. Qed.

Theorem iota_injective : forall a b, iota a = iota b -> a = b.
Proof. intros [] [] H; first [reflexivity | discriminate H]. Qed.

Inductive Shape : Seven -> Set :=
  | bottom : Shape open7
  | middle : forall f, Shape (iota f)
  | top_1 : Shape postulated7
  | top_2 : Shape proven7.

Definition shape (s : Seven) : Shape s :=
  match s with
  | open7 => bottom
  | mixed => middle m4
  | argued7 => middle a4
  | tested7 => middle t4
  | both => middle b4
  | postulated7 => top_1
  | proven7 => top_2
  end.

Theorem bottom_below_middle : forall f, meet7 open7 (iota f) = open7.
Proof. intros f. exact (meet7_zero (iota f)). Qed.

Theorem middle_below_top : forall f, meet7 (iota f) postulated7 = iota f.
Proof. intros []; reflexivity. Qed.

Theorem top_chain : meet7 postulated7 proven7 = postulated7.
Proof. reflexivity. Qed.

(** * Seven is not the free bounded distributive lattice on two generators *)

Record BHom (h : Seven -> Seven) : Prop := {
  pres_meet : forall a b, h (meet7 a b) = meet7 (h a) (h b);
  pres_join : forall a b, h (join7 a b) = join7 (h a) (h b);
  pres_zero : h open7 = open7;
  pres_one : h proven7 = proven7;
  gen_a : h argued7 = argued7;
  gen_t : h tested7 = tested7
}.

(** Merge the two members of the top chain. *)
Definition collapse (s : Seven) : Seven :=
  match s with
  | postulated7 => proven7
  | open7 => open7
  | mixed => mixed
  | argued7 => argued7
  | tested7 => tested7
  | both => both
  | proven7 => proven7
  end.

Theorem collapse_meet :
  forall a b, collapse (meet7 a b) = meet7 (collapse a) (collapse b).
Proof. intros [] []; reflexivity. Qed.

Theorem collapse_join :
  forall a b, collapse (join7 a b) = join7 (collapse a) (collapse b).
Proof. intros [] []; reflexivity. Qed.

Theorem id_BHom : BHom (fun s => s).
Proof. constructor; reflexivity. Qed.

Theorem collapse_BHom : BHom collapse.
Proof.
  constructor;
    first [exact collapse_meet | exact collapse_join | reflexivity].
Qed.

Theorem postulated_ne_proven : postulated7 = proven7 -> False.
Proof. discriminate. Qed.

(** Two bound-preserving maps that fix both generators need not be equal. *)
Theorem not_unique :
  (forall h k : Seven -> Seven, BHom h -> BHom k -> forall s, h s = k s) ->
  False.
Proof.
  intros u.
  exact (postulated_ne_proven
           (u (fun s => s) collapse id_BHom collapse_BHom postulated7)).
Qed.
