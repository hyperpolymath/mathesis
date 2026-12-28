(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** Trust expressions, Rocq leg, re-proved.

    Source of truth: verification/proofs/agda/TrustExpression.agda. This file
    restates the same definitions and proves the same theorems again; it is
    not a translation. What that file says is not proved is not proved here.

    Correspondence choices:
    - Agda's [_and_], [_or_] and [not] are the prelude's [andb], [orb] and
      [negb]; the lemmas about them are proved here.
    - Agda's order on Bool, [a ≡ true → b ≡ true], is [a = true -> b = true]
      in [Prop]; [Preorder], [IsLattice] and [DistributiveLattice] are
      records in [Prop].
    - Agda's module [Decide] is a section, so after it [check], [Critical]
      and their theorems take the atoms' type and its [DecEq] first.
    - [InEvery] quantifies over [OrderedAlgebra], whose carrier is a [Set].
    - Agda's module [FromEquations] is the section [FromEquations];
      [Tokens.lattice] and [Sevens.lattice] are [tokens_lattice] and
      [sevens_lattice].
    - The naturals' [max] and [plus] are [cmax] and [gplus], defined here.
    - The prelude's tactics replace Agda's [everyAssumption] and [all₃].

    The import cone is this file, TokenMonotone, TokenSeven, TokenLattice and
    the prelude. *)

Require Import TokenLattice.
Require Import TokenMonotone.
Require Import TokenSeven.

(** * The hypotheses *)

Record Preorder (A : OrderedAlgebra) : Prop := {
  prec_refl : forall a, prec A a a;
  prec_trans : forall a b c, prec A a b -> prec A b c -> prec A a c
}.

Record IsLattice (A : OrderedAlgebra) : Prop := {
  upper_l : forall a b, prec A a (oplus A a b);
  upper_r : forall a b, prec A b (oplus A a b);
  least : forall a b c, prec A a c -> prec A b c -> prec A (oplus A a b) c;
  lower_l : forall a b, prec A (otimes A a b) a;
  lower_r : forall a b, prec A (otimes A a b) b;
  greatest : forall a b c, prec A c a -> prec A c b -> prec A c (otimes A a b)
}.

Record DistributiveLattice (A : OrderedAlgebra) : Prop := {
  isLattice : IsLattice A;
  distrib : forall a b c,
    prec A (otimes A a (oplus A b c)) (oplus A (otimes A a b) (otimes A a c))
}.

(** * Scenarios: evaluation in the two truth values *)

Theorem and_intro : forall a b, a = true -> b = true -> andb a b = true.
Proof. intros [] []; simpl; auto. Qed.

Theorem and_left : forall a b, andb a b = true -> a = true.
Proof. intros [] []; simpl; auto. Qed.

Theorem and_right : forall a b, andb a b = true -> b = true.
Proof. intros [] []; simpl; auto. Qed.

Theorem or_left : forall a b, a = true -> orb a b = true.
Proof. intros [] []; simpl; auto. Qed.

Theorem or_right : forall a b, b = true -> orb a b = true.
Proof. intros [] []; simpl; auto. Qed.

Theorem or_elim : forall a b (C : Prop), orb a b = true ->
  (a = true -> C) -> (b = true -> C) -> C.
Proof. intros [] b C p f g; [exact (f eq_refl) | exact (g p)]. Qed.

Definition boolAlgebra : OrderedAlgebra.
Proof.
  refine {| Carrier := bool; prec := fun a b => a = true -> b = true;
            oplus := orb; otimes := andb |}.
  - intros a b c d f g p.
    apply (or_elim _ _ _ p); intro q; [apply or_left | apply or_right]; auto.
  - intros a b c d f g p.
    apply and_intro; [apply f, (and_left _ _ p) | apply g, (and_right _ _ p)].
Defined.

Theorem boolPreorder : Preorder boolAlgebra.
Proof. split; simpl; auto. Qed.

Theorem boolLattice : DistributiveLattice boolAlgebra.
Proof.
  split; [split |]; simpl.
  - apply or_left.
  - apply or_right.
  - intros a b c f g p; exact (or_elim _ _ _ p f g).
  - apply and_left.
  - apply and_right.
  - intros a b c f g p; apply and_intro; auto.
  - intros [] b c p; exact p.
Qed.

Definition grade_of (A : OrderedAlgebra) {V : Set} := @eval A V.

Definition holds {V : Set} (nu : V -> bool) (e : Expr V) : bool :=
  grade_of boolAlgebra nu e.

Theorem holds_mono : forall (V : Set) (nu mu : V -> bool),
  (forall v, nu v = true -> mu v = true) ->
  forall e, holds nu e = true -> holds mu e = true.
Proof. intros V nu mu H e; exact (eval_mono boolAlgebra nu mu H e). Qed.

Definition Entails {V : Set} (e f : Expr V) : Prop :=
  forall nu : V -> bool, holds nu e = true -> holds nu f = true.

Definition GradedBelow (A : OrderedAlgebra) {V : Set} (e f : Expr V) : Prop :=
  forall rho : V -> Carrier A, prec A (grade_of A rho e) (grade_of A rho f).

Definition InEvery {V : Set} (e f : Expr V) : Prop :=
  forall A : OrderedAlgebra, Preorder A -> DistributiveLattice A ->
  GradedBelow A e f.

(** * Atoms with a decidable equality *)

Record DecEq (V : Set) : Set := {
  eqb : V -> V -> bool;
  eqb_refl : forall v, eqb v v = true;
  eqb_true : forall v w, eqb v w = true -> v = w
}.

Inductive Clause (V : Set) : Set :=
  | one : V -> Clause V
  | both_of : Clause V -> Clause V -> Clause V.

Arguments one {V} v.
Arguments both_of {V} C D.

Fixpoint every {V : Set} (e : Expr V) (k : Clause V -> bool) : bool :=
  match e with
  | atom v => k (one v)
  | alt e f => andb (every e k) (every f k)
  | seq e f => every e (fun C => every f (fun D => k (both_of C D)))
  end.

Section Decide.
  Context {V : Set}.
  Variable E : DecEq V.

  Fixpoint only (C : Clause V) (v : V) : bool :=
    match C with
    | one w => eqb V E w v
    | both_of C D => orb (only C v) (only D v)
    end.

  Definition check (e f : Expr V) : bool :=
    every e (fun C => holds (only C) f).

  Theorem every_intro : forall e (k : Clause V -> bool),
    (forall C, holds (only C) e = true -> k C = true) -> every e k = true.
  Proof.
    induction e as [v | e IHe f IHf | e IHe f IHf]; simpl; intros k h.
    - apply h; apply (eqb_refl V E).
    - apply and_intro; [apply IHe | apply IHf]; intros C p; apply h.
      + exact (or_left _ _ p).
      + exact (or_right _ _ p).
    - apply IHe; intros C p; apply IHf; intros D q; apply h.
      apply and_intro.
      + refine (holds_mono V (only C) _ _ e p); intros v; apply or_left.
      + refine (holds_mono V (only D) _ _ f q); intros v; apply or_right.
  Qed.

  Theorem entails_check : forall e f : Expr V, Entails e f -> check e f = true.
  Proof. intros e f h; apply every_intro; intros C; apply h. Qed.

  Section Sound.
    Variable A : OrderedAlgebra.
    Variable P : Preorder A.
    Variable L : DistributiveLattice A.
    Variable rho : V -> Carrier A.

    Let LL : IsLattice A := isLattice A L.
    Let ev : Expr V -> Carrier A := grade_of A rho.

    Fixpoint meets (C : Clause V) : Carrier A :=
      match C with
      | one v => rho v
      | both_of C D => otimes A (meets C) (meets D)
      end.

    Theorem meets_lower : forall C v, only C v = true -> prec A (meets C) (rho v).
    Proof.
      induction C as [w | C IHC D IHD]; simpl; intros v p.
      - rewrite (eqb_true V E w v p); apply (prec_refl A P).
      - apply (or_elim _ _ _ p); intro q.
        + exact (prec_trans A P _ _ _ (lower_l A LL _ _) (IHC v q)).
        + exact (prec_trans A P _ _ _ (lower_r A LL _ _) (IHD v q)).
    Qed.

    Theorem clause_below : forall C f, holds (only C) f = true ->
      prec A (meets C) (ev f).
    Proof.
      intros C; induction f as [v | f IHf g IHg | f IHf g IHg]; simpl; intros p.
      - exact (meets_lower C v p).
      - apply (or_elim _ _ _ p); intro q.
        + exact (prec_trans A P _ _ _ (IHf q) (upper_l A LL _ _)).
        + exact (prec_trans A P _ _ _ (IHg q) (upper_r A LL _ _)).
      - apply (greatest A LL).
        + exact (IHf (and_left _ _ p)).
        + exact (IHg (and_right _ _ p)).
    Qed.

    Theorem otimes_swap : forall a b, prec A (otimes A a b) (otimes A b a).
    Proof.
      intros a b; apply (greatest A LL); [apply (lower_r A LL) | apply (lower_l A LL)].
    Qed.

    Theorem every_elim : forall e (k : Clause V -> bool) z x,
      every e k = true ->
      (forall C, k C = true -> prec A (otimes A (meets C) z) x) ->
      prec A (otimes A (ev e) z) x.
    Proof.
      assert (T := prec_trans A P). assert (R := prec_refl A P).
      assert (Ll := lower_l A LL). assert (Lr := lower_r A LL).
      assert (G := greatest A LL).
      induction e as [v | e IHe f IHf | e IHe f IHf]; simpl; intros k z x p h.
      - exact (h (one v) p).
      - apply (T _ _ _ (otimes_swap _ z)).
        apply (T _ _ _ (distrib A L z (ev e) (ev f))).
        apply (least A LL); apply (T _ _ _ (otimes_swap z _)).
        + exact (IHe k z x (and_left _ _ p) h).
        + exact (IHf k z x (and_right _ _ p) h).
      - apply (T _ (otimes A (ev e) (otimes A (ev f) z))).
        { apply G.
          - exact (T _ _ _ (Ll _ _) (Ll _ _)).
          - exact (otimes_mono A _ _ _ _ (Lr _ _) (R z)). }
        apply (IHe _ _ _ p); intros C q.
        apply (T _ (otimes A (ev f) (otimes A (meets C) z))).
        { apply G.
          - exact (T _ _ _ (Lr _ _) (Ll _ _)).
          - exact (otimes_mono A _ _ _ _ (R _) (Lr _ _)). }
        apply (IHf _ _ _ q); intros D r.
        apply (T _ (otimes A (otimes A (meets C) (meets D)) z)).
        { apply G.
          - apply G; [exact (T _ _ _ (Lr _ _) (Ll _ _)) | exact (Ll _ _)].
          - exact (T _ _ _ (Lr _ _) (Lr _ _)). }
        exact (h (both_of C D) r).
    Qed.

    Theorem check_sound : forall e f, check e f = true -> prec A (ev e) (ev f).
    Proof.
      intros e f p.
      apply (prec_trans A P _ (otimes A (ev e) (ev e))).
      - apply (greatest A LL); apply (prec_refl A P).
      - apply (every_elim e _ _ _ p); intros C q.
        exact (prec_trans A P _ _ _ (lower_l A LL _ _) (clause_below C f q)).
    Qed.
  End Sound.

  Theorem check_every : forall e f : Expr V, check e f = true -> InEvery e f.
  Proof. intros e f p A P L rho; exact (check_sound A P L rho e f p). Qed.

  Theorem every_entails : forall e f : Expr V, InEvery e f -> Entails e f.
  Proof. intros e f h; exact (h boolAlgebra boolPreorder boolLattice). Qed.

  Theorem entails_every : forall e f : Expr V, Entails e f -> InEvery e f.
  Proof. intros e f h; apply check_every, entails_check, h. Qed.

  (** ** Critical assumptions: single points of failure *)

  Definition except (a v : V) : bool := negb (eqb V E a v).

  Definition Critical (a : V) (e : Expr V) : Prop := holds (except a) e = false.

  Theorem critical_entails : forall (a : V) (e : Expr V),
    Critical a e -> Entails e (atom a).
  Proof.
    unfold Critical; intros a e c nu p; simpl.
    destruct (nu a) eqn:na; [reflexivity |].
    rewrite <- c; refine (holds_mono V nu (except a) _ e p).
    intros v q; unfold except; destruct (eqb V E a v) eqn:r; [| reflexivity].
    rewrite <- (eqb_true V E a v r), na in q; discriminate q.
  Qed.

  Theorem critical_below : forall (a : V) (e : Expr V),
    Critical a e -> InEvery e (atom a).
  Proof. intros a e c; apply entails_every, critical_entails, c. Qed.

  Theorem below_critical : forall (a : V) (e : Expr V),
    InEvery e (atom a) -> Critical a e.
  Proof.
    unfold Critical; intros a e h.
    destruct (holds (except a) e) eqn:r; [| reflexivity].
    assert (q := every_entails e (atom a) h (except a) r); simpl in q.
    unfold except in q; rewrite (eqb_refl V E a) in q; discriminate q.
  Qed.

  Theorem critical_alt : forall a e f,
    Critical a e -> Critical a f -> Critical a (alt e f).
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f c d; rewrite c, d; reflexivity.
  Qed.

  Theorem critical_alt_l : forall a e f, Critical a (alt e f) -> Critical a e.
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f.
    destruct (eval boolAlgebra (except a) e); simpl; auto.
  Qed.

  Theorem critical_alt_r : forall a e f, Critical a (alt e f) -> Critical a f.
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f.
    destruct (eval boolAlgebra (except a) e); simpl; [discriminate | auto].
  Qed.

  Theorem critical_seq_l : forall a e f, Critical a e -> Critical a (seq e f).
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f c; rewrite c; reflexivity.
  Qed.

  Theorem critical_seq_r : forall a e f, Critical a f -> Critical a (seq e f).
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f c; rewrite c.
    destruct (eval boolAlgebra (except a) e); reflexivity.
  Qed.

  Theorem critical_seq : forall a e f,
    Critical a (seq e f) -> Critical a e \/ Critical a f.
  Proof.
    unfold Critical, holds, grade_of; simpl; intros a e f.
    destruct (eval boolAlgebra (except a) e); simpl; auto.
  Qed.
End Decide.

(** * The converse: only distributive lattices are determined by scenarios *)

Fixpoint eqNat (m n : nat) : bool :=
  match m, n with
  | O, O => true
  | S m, S n => eqNat m n
  | _, _ => false
  end.

Definition natDecEq : DecEq nat.
Proof.
  refine {| eqb := eqNat |}.
  - induction v as [| v IH]; [reflexivity | exact IH].
  - induction v as [| v IH]; intros [| w]; simpl; intros p;
      [reflexivity | discriminate p | discriminate p |].
    rewrite (IH w p); reflexivity.
Defined.

Definition ScenarioComplete (A : OrderedAlgebra) : Prop :=
  forall e f : Expr nat, Entails e f -> GradedBelow A e f.

Theorem lattice_complete : forall A, Preorder A -> DistributiveLattice A ->
  ScenarioComplete A.
Proof. intros A P L e f h; exact (entails_every natDecEq e f h A P L). Qed.

Definition three (A : OrderedAlgebra) (a b c : Carrier A) (n : nat) : Carrier A :=
  match n with O => a | S O => b | _ => c end.

Theorem complete_lattice : forall A, Preorder A -> ScenarioComplete A ->
  DistributiveLattice A.
Proof.
  intros A P C.
  pose (x := atom 0); pose (y := atom 1); pose (z := atom 2).
  split; [split |].
  - intros a b; refine (C x (alt x y) _ (three A a b b)).
    intros nu; apply or_left.
  - intros a b; refine (C y (alt x y) _ (three A a b b)).
    intros nu; apply or_right.
  - intros a b c p q.
    apply (prec_trans A P _ _ _ (oplus_mono A _ _ _ _ p q)).
    refine (C (alt x x) x _ (three A c c c)).
    intros nu r; exact (or_elim _ _ _ r (fun s => s) (fun s => s)).
  - intros a b; refine (C (seq x y) x _ (three A a b b)).
    intros nu; apply and_left.
  - intros a b; refine (C (seq x y) y _ (three A a b b)).
    intros nu; apply and_right.
  - intros a b c p q.
    refine (prec_trans A P _ _ _ _ (otimes_mono A _ _ _ _ p q)).
    refine (C x (seq x x) _ (three A c c c)).
    intros nu r; exact (and_intro _ _ r r).
  - intros a b c.
    refine (C (seq x (alt y z)) (alt (seq x y) (seq x z)) _ (three A a b c)).
    intros nu; exact (distrib boolAlgebra boolLattice (nu 0) (nu 1) (nu 2)).
Qed.

(** * The tokens and the seven values are distributive lattices *)

Section FromEquations.
  Variable A : Set.
  Variables m j : A -> A -> A.
  Hypothesis m_comm : forall a b, m a b = m b a.
  Hypothesis m_assoc : forall a b c, m (m a b) c = m a (m b c).
  Hypothesis m_idem : forall a, m a a = a.
  Hypothesis j_comm : forall a b, j a b = j b a.
  Hypothesis absorb : forall a b, m a (j a b) = a.
  Hypothesis m_distr : forall a b c, m a (j b c) = j (m a b) (m a c).

  Definition below_eq (a b : A) : Prop := m a b = a.

  Theorem eq_trans' : forall a b c, below_eq a b -> below_eq b c -> below_eq a c.
  Proof.
    unfold below_eq; intros a b c p q.
    exact (eq_trans (f_equal (fun w => m w c) (eq_sym p))
      (eq_trans (m_assoc a b c) (eq_trans (f_equal (m a) q) p))).
  Qed.

  Theorem eq_lower_l : forall a b, below_eq (m a b) a.
  Proof.
    unfold below_eq; intros a b; rewrite m_comm, <- m_assoc, m_idem; reflexivity.
  Qed.

  Theorem eq_lower_r : forall a b, below_eq (m a b) b.
  Proof. unfold below_eq; intros a b; rewrite m_assoc, m_idem; reflexivity. Qed.

  Theorem eq_greatest : forall a b c, below_eq c a -> below_eq c b ->
    below_eq c (m a b).
  Proof.
    unfold below_eq; intros a b c p q; rewrite <- m_assoc, p; exact q.
  Qed.

  Theorem eq_upper_r : forall a b, below_eq b (j a b).
  Proof. unfold below_eq; intros a b; rewrite j_comm; apply absorb. Qed.

  Theorem eq_least : forall a b c, below_eq a c -> below_eq b c ->
    below_eq (j a b) c.
  Proof.
    unfold below_eq; intros a b c p q.
    rewrite m_comm, m_distr, (m_comm c a), (m_comm c b), p, q; reflexivity.
  Qed.

  Definition eq_algebra : OrderedAlgebra.
  Proof.
    refine {| Carrier := A; prec := below_eq; oplus := j; otimes := m |}.
    - intros a b c d p q; apply eq_least.
      + exact (eq_trans' _ _ _ p (absorb b d)).
      + exact (eq_trans' _ _ _ q (eq_upper_r b d)).
    - intros a b c d p q; apply eq_greatest.
      + exact (eq_trans' _ _ _ (eq_lower_l a c) p).
      + exact (eq_trans' _ _ _ (eq_lower_r a c) q).
  Defined.

  Theorem eq_preorder : Preorder eq_algebra.
  Proof. split; [exact m_idem | exact eq_trans']. Qed.

  Theorem eq_lattice : DistributiveLattice eq_algebra.
  Proof.
    split; [split |]; simpl.
    - exact absorb.
    - exact eq_upper_r.
    - exact eq_least.
    - exact eq_lower_l.
    - exact eq_lower_r.
    - exact eq_greatest.
    - unfold below_eq; intros a b c; rewrite <- (m_distr a b c); apply m_idem.
  Qed.
End FromEquations.

Definition tokens_algebra : OrderedAlgebra :=
  eq_algebra Token meet join meet_comm meet_assoc meet_idem join_comm
    absorb_meet_join meet_distrib_join.

Definition tokens_lattice : DistributiveLattice tokens_algebra :=
  eq_lattice Token meet join meet_comm meet_assoc meet_idem join_comm
    absorb_meet_join meet_distrib_join.

Definition sevens_algebra : OrderedAlgebra :=
  eq_algebra Seven meet7 join7 meet7_comm meet7_assoc meet7_idem join7_comm
    absorb_meet7_join7 meet7_distrib_join7.

Definition sevens_preorder : Preorder sevens_algebra :=
  eq_preorder Seven meet7 join7 meet7_comm meet7_assoc meet7_idem join7_comm
    absorb_meet7_join7 meet7_distrib_join7.

Definition sevens_lattice : DistributiveLattice sevens_algebra :=
  eq_lattice Seven meet7 join7 meet7_comm meet7_assoc meet7_idem join7_comm
    absorb_meet7_join7 meet7_distrib_join7.

Theorem tokenPreorder : Preorder tokenAlgebra.
Proof.
  exact (let (r, t) := eq_preorder Token meet join meet_comm meet_assoc
           meet_idem join_comm absorb_meet_join meet_distrib_join in
         Build_Preorder tokenAlgebra r t).
Qed.

Theorem tokenLattice : DistributiveLattice tokenAlgebra.
Proof.
  destruct tokens_lattice as [[a b c d e f] g].
  exact (Build_DistributiveLattice tokenAlgebra
           (Build_IsLattice tokenAlgebra a b c d e f) g).
Qed.

(** * Q-1.2 and Q-2.5: three arrangements of recheck legs for one theorem *)

Inductive Assumption : Set :=
  agda | rocq | lean | rocq_bridge | lean_bridge | reader.

Definition same (a b : Assumption) : bool :=
  match a, b with
  | agda, agda | rocq, rocq | lean, lean | rocq_bridge, rocq_bridge
  | lean_bridge, lean_bridge | reader, reader => true
  | _, _ => false
  end.

Definition assumptionDecEq : DecEq Assumption.
Proof.
  refine {| eqb := same |}.
  - intros []; reflexivity.
  - intros [] []; simpl; intros p; first [reflexivity | discriminate p].
Defined.

Definition rechecks : Expr Assumption :=
  alt (seq (atom rocq) (atom reader)) (seq (atom lean) (atom reader)).
Definition shared : Expr Assumption := alt (atom agda) rechecks.
Definition separate : Expr Assumption :=
  alt (atom agda) (alt (seq (atom rocq) (atom rocq_bridge))
                       (seq (atom lean) (atom lean_bridge))).
Definition factored : Expr Assumption :=
  seq (alt (atom rocq) (atom lean)) (atom reader).

Theorem reader_bounds : InEvery rechecks (atom reader).
Proof. apply (critical_below assumptionDecEq); reflexivity. Qed.

Theorem token_reader_bounds : forall rho : Assumption -> Token,
  le (grade_of tokenAlgebra rho rechecks) (rho reader).
Proof. exact (reader_bounds tokenAlgebra tokenPreorder tokenLattice). Qed.

Theorem rechecks_factor : InEvery rechecks factored.
Proof. apply (check_every assumptionDecEq); reflexivity. Qed.

Theorem rechecks_factor' : InEvery factored rechecks.
Proof. apply (check_every assumptionDecEq); reflexivity. Qed.

Theorem recheck_adds : InEvery (atom agda) shared.
Proof. apply (check_every assumptionDecEq); reflexivity. Qed.

Theorem shared_nle_separate : InEvery shared separate -> False.
Proof.
  intros h; assert (p := entails_check assumptionDecEq _ _ (every_entails _ _ h)).
  discriminate p.
Qed.

Theorem separate_nle_shared : InEvery separate shared -> False.
Proof.
  intros h; assert (p := entails_check assumptionDecEq _ _ (every_entails _ _ h)).
  discriminate p.
Qed.

Theorem shared_no_single : forall a, Critical assumptionDecEq a shared -> False.
Proof. intros [] p; discriminate p. Qed.

Definition except2 (a b v : Assumption) : bool :=
  andb (except assumptionDecEq a v) (except assumptionDecEq b v).

Theorem shared_falls_to_two : holds (except2 agda reader) shared = false.
Proof. reflexivity. Qed.

Theorem separate_stands_after_two : forall a b,
  holds (except2 a b) separate = true.
Proof. intros [] []; reflexivity. Qed.

(** * Both hypotheses on the algebra are needed *)

Fixpoint leq (m n : nat) : bool :=
  match m, n with
  | O, _ => true
  | S _, O => false
  | S m, S n => leq m n
  end.

Fixpoint gplus (m n : nat) : nat :=
  match m with O => n | S m => S (gplus m n) end.

Fixpoint cmax (m n : nat) : nat :=
  match m, n with
  | O, n => n
  | S m, O => S m
  | S m, S n => S (cmax m n)
  end.

Theorem leq_refl : forall m, leq m m = true.
Proof. induction m; simpl; auto. Qed.

Theorem leq_trans : forall a b c, leq a b = true -> leq b c = true -> leq a c = true.
Proof.
  induction a as [| a IH]; intros [| b] [| c]; simpl; intros;
    first [discriminate | reflexivity | assumption | eapply IH; eassumption].
Qed.

Theorem leq_suc : forall m n, leq m n = true -> leq m (S n) = true.
Proof.
  induction m as [| m IH]; intros [| n]; simpl; intros;
    first [discriminate | reflexivity | assumption | eapply IH; eassumption].
Qed.

Theorem gplus_mono : forall a b c d, leq a b = true -> leq c d = true ->
  leq (gplus a c) (gplus b d) = true.
Proof.
  induction a as [| a IH]; intros b c d p q.
  - induction b as [| b IHb]; [exact q |].
    exact (leq_suc c (gplus b d) (IHb eq_refl)).
  - destruct b as [| b]; [discriminate p | exact (IH b c d p q)].
Qed.

Theorem cmax_upper_l : forall m n, leq m (cmax m n) = true.
Proof.
  induction m as [| m IH]; intros [| n]; simpl; auto; apply leq_refl.
Qed.

Theorem cmax_upper_r : forall m n, leq n (cmax m n) = true.
Proof.
  induction m as [| m IH]; intros [| n]; simpl; auto; apply leq_refl.
Qed.

Theorem cmax_least : forall m n k, leq m k = true -> leq n k = true ->
  leq (cmax m n) k = true.
Proof.
  induction m as [| m IH]; intros [| n] [| k]; simpl; intros;
    first [discriminate | reflexivity | assumption | eapply IH; eassumption].
Qed.

Definition costAlgebra : OrderedAlgebra.
Proof.
  refine {| Carrier := nat; prec := fun a b => leq a b = true;
            oplus := cmax; otimes := gplus |}.
  - intros a b c d p q; apply cmax_least.
    + exact (leq_trans _ _ _ p (cmax_upper_l b d)).
    + exact (leq_trans _ _ _ q (cmax_upper_r b d)).
  - exact gplus_mono.
Defined.

Theorem costPreorder : Preorder costAlgebra.
Proof. split; [exact leq_refl | exact leq_trans]. Qed.

Theorem gplus_distrib_cmax : forall a b c,
  gplus a (cmax b c) = cmax (gplus a b) (gplus a c).
Proof.
  induction a as [| a IH]; intros b c; simpl; [reflexivity | rewrite IH; reflexivity].
Qed.

Theorem cost_not_complete : ScenarioComplete costAlgebra -> False.
Proof.
  intros C.
  assert (p := C (seq (atom 0) (atom 0)) (atom 0)
                 (fun nu => and_left (nu 0) (nu 0)) (fun _ => 1)).
  discriminate p.
Qed.

(** The diamond: a bottom, three incomparable members and a top. *)
Inductive M3 : Set := bot | p1 | p2 | p3 | top.

Definition below3 (a b : M3) : bool :=
  match a, b with
  | bot, _ => true
  | _, top => true
  | p1, p1 | p2, p2 | p3, p3 => true
  | _, _ => false
  end.

Definition meet3 (a b : M3) : M3 :=
  match a, b with
  | top, b => b
  | a, top => a
  | p1, p1 => p1 | p2, p2 => p2 | p3, p3 => p3
  | _, _ => bot
  end.

Definition join3 (a b : M3) : M3 :=
  match a, b with
  | bot, b => b
  | a, bot => a
  | p1, p1 => p1 | p2, p2 => p2 | p3, p3 => p3
  | _, _ => top
  end.

Theorem m3_trans : forall a b c, below3 a b = true -> below3 b c = true ->
  below3 a c = true.
Proof. intros [] [] []; simpl; auto. Qed.

Theorem m3_least : forall a b c, below3 a c = true -> below3 b c = true ->
  below3 (join3 a b) c = true.
Proof. intros [] [] []; simpl; auto. Qed.

Theorem m3_greatest : forall a b c, below3 c a = true -> below3 c b = true ->
  below3 c (meet3 a b) = true.
Proof. intros [] [] []; simpl; auto. Qed.

Definition m3Algebra : OrderedAlgebra.
Proof.
  refine {| Carrier := M3; prec := fun a b => below3 a b = true;
            oplus := join3; otimes := meet3 |}.
  - intros a b c d p q; apply m3_least.
    + apply (m3_trans a b _ p); destruct b, d; reflexivity.
    + apply (m3_trans c d _ q); destruct b, d; reflexivity.
  - intros a b c d p q; apply m3_greatest.
    + refine (m3_trans _ a b _ p); destruct a, c; reflexivity.
    + refine (m3_trans _ c d _ q); destruct a, c; reflexivity.
Defined.

Theorem m3Preorder : Preorder m3Algebra.
Proof. split; [intros []; reflexivity | exact m3_trans]. Qed.

Theorem m3Lattice : IsLattice m3Algebra.
Proof.
  split; simpl.
  - intros [] []; reflexivity.
  - intros [] []; reflexivity.
  - exact m3_least.
  - intros [] []; reflexivity.
  - intros [] []; reflexivity.
  - exact m3_greatest.
Qed.

Theorem m3_not_complete : ScenarioComplete m3Algebra -> False.
Proof.
  intros C.
  assert (p := distrib _ (complete_lattice m3Algebra m3Preorder C) p1 p2 p3).
  discriminate p.
Qed.
