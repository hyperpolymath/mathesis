(* SPDX-License-Identifier: MPL-2.0 *)
(* Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk> *)

(** When a threshold gate can be moved from a composite to its parts, Rocq
    leg, re-proved.

    Source of truth: verification/proofs/agda/TrustGate.agda. This file
    restates the same definitions and proves the same theorems again; it is
    not a translation. What that file says is not proved is not proved here.

    Correspondence choices:
    - Agda's modules [Gate] and [Gates] are a record and a section, so
      [JoinPrime] and [CommutesWith] take the algebra and the gate, and the
      theorems also take the preorder and the lattice.
    - Agda's codes into the naturals and its exhaustive checks [allT] and
      [allS] are replaced by case analysis; the equality tests [eqT] and
      [eqS] are defined through the same codes.

    The import cone is this file, TrustExpression, TokenMonotone, TokenSeven,
    TokenLattice and the prelude. *)

Require Import TokenLattice.
Require Import TokenMonotone.
Require Import TokenSeven.
Require Import TrustExpression.

Record Gate (A : OrderedAlgebra) : Type := {
  threshold : Carrier A;
  passes : Carrier A -> bool;
  passes_above : forall x, passes x = true -> prec A threshold x;
  above_passes : forall x, prec A threshold x -> passes x = true
}.

Definition JoinPrime (A : OrderedAlgebra) (G : Gate A) : Prop :=
  forall x y, passes A G (oplus A x y) = true ->
  orb (passes A G x) (passes A G y) = true.

(** Grading the whole and then gating agrees with gating the parts. *)
Definition CommutesWith (A : OrderedAlgebra) (G : Gate A) {V : Set}
    (e : Expr V) : Prop :=
  forall rho : V -> Carrier A,
  passes A G (grade_of A rho e) = holds (fun v => passes A G (rho v)) e.

Theorem same_truth : forall a b : bool,
  (a = true -> b = true) -> (b = true -> a = true) -> a = b.
Proof.
  intros [] [] f g; try reflexivity;
    [symmetry; exact (f eq_refl) | exact (g eq_refl)].
Qed.

Section Gates.
  Variable A : OrderedAlgebra.
  Variable P : Preorder A.
  Variable L : IsLattice A.
  Variable G : Gate A.

  Theorem passes_mono : forall x y, prec A x y ->
    passes A G x = true -> passes A G y = true.
  Proof.
    intros x y le p; apply above_passes.
    exact (prec_trans A P _ _ _ (passes_above A G x p) le).
  Qed.

  Theorem passes_seq : forall x y,
    passes A G (otimes A x y) = andb (passes A G x) (passes A G y).
  Proof.
    intros x y; apply same_truth; intros p.
    - apply and_intro.
      + exact (passes_mono _ x (lower_l A L x y) p).
      + exact (passes_mono _ y (lower_r A L x y) p).
    - apply above_passes, (greatest A L); apply passes_above.
      + exact (and_left _ _ p).
      + exact (and_right _ _ p).
  Qed.

  Theorem passes_alt : forall x y, orb (passes A G x) (passes A G y) = true ->
    passes A G (oplus A x y) = true.
  Proof.
    intros x y p; apply (or_elim _ _ _ p).
    - exact (passes_mono x _ (upper_l A L x y)).
    - exact (passes_mono y _ (upper_r A L x y)).
  Qed.

  Section Expression.
    Context {V : Set}.
    Variable rho : V -> Carrier A.

    Theorem parts_whole : forall e,
      holds (fun v => passes A G (rho v)) e = true ->
      passes A G (grade_of A rho e) = true.
    Proof.
      induction e as [v | e IHe f IHf | e IHe f IHf]; simpl; intros p.
      - exact p.
      - apply passes_alt; apply (or_elim _ _ _ p); intro q.
        + exact (or_left _ _ (IHe q)).
        + exact (or_right _ _ (IHf q)).
      - rewrite passes_seq; apply and_intro.
        + exact (IHe (and_left _ _ p)).
        + exact (IHf (and_right _ _ p)).
    Qed.

    Theorem whole_parts : JoinPrime A G -> forall e,
      passes A G (grade_of A rho e) = true ->
      holds (fun v => passes A G (rho v)) e = true.
    Proof.
      intros J; induction e as [v | e IHe f IHf | e IHe f IHf]; simpl; intros p.
      - exact p.
      - apply (or_elim _ _ _ (J _ _ p)); intro q.
        + exact (or_left _ _ (IHe q)).
        + exact (or_right _ _ (IHf q)).
      - rewrite passes_seq in p; apply and_intro.
        + exact (IHe (and_left _ _ p)).
        + exact (IHf (and_right _ _ p)).
    Qed.
  End Expression.

  Theorem prime_commutes : JoinPrime A G -> forall (V : Set) (e : Expr V),
    CommutesWith A G e.
  Proof.
    intros J V e rho; apply same_truth.
    - exact (whole_parts rho J e).
    - exact (parts_whole rho e).
  Qed.

  Theorem commutes_prime :
    CommutesWith A G (alt (atom true) (atom false)) -> JoinPrime A G.
  Proof.
    intros h x y p.
    exact (eq_trans (eq_sym (h (fun b : bool => if b then x else y))) p).
  Qed.
End Gates.

(** * The gates on the five tokens *)

Definition codeT (t : Token) : nat :=
  match t with
  | open' => 0 | argued => 1 | tested => 2 | postulated => 3 | proven => 4
  end.

Definition eqT (a b : Token) : bool := eqNat (codeT a) (codeT b).

Theorem eqT_true : forall a b, eqT a b = true -> a = b.
Proof. intros [] []; intros p; first [reflexivity | discriminate p]. Qed.

Theorem eqT_refl : forall a b, a = b -> eqT a b = true.
Proof. intros a b p; rewrite p; destruct b; reflexivity. Qed.

Definition tokenGate (t : Token) : Gate tokenAlgebra :=
  {| threshold := (t : Carrier tokenAlgebra);
     passes := fun x : Carrier tokenAlgebra => eqT (meet t x) t;
     passes_above := fun x => eqT_true (meet t x) t;
     above_passes := fun x => eqT_refl (meet t x) t |}.

Theorem token_gates_prime : forall t, JoinPrime tokenAlgebra (tokenGate t).
Proof.
  intros t x y; destruct t, x, y; simpl; intros p;
    first [reflexivity | discriminate p].
Qed.

Theorem token_gates_commute : forall t (V : Set) (e : Expr V),
  CommutesWith tokenAlgebra (tokenGate t) e.
Proof.
  intros t; apply (prime_commutes tokenAlgebra tokenPreorder
    (isLattice _ tokenLattice)); apply token_gates_prime.
Qed.

(** * The gates on the seven values *)

Definition codeS (t : Seven) : nat :=
  match t with
  | open7 => 0 | mixed => 1 | argued7 => 2 | tested7 => 3 | both => 4
  | postulated7 => 5 | proven7 => 6
  end.

Definition eqS (a b : Seven) : bool := eqNat (codeS a) (codeS b).

Theorem eqS_true : forall a b, eqS a b = true -> a = b.
Proof. intros [] []; intros p; first [reflexivity | discriminate p]. Qed.

Theorem eqS_refl : forall a b, a = b -> eqS a b = true.
Proof. intros a b p; rewrite p; destruct b; reflexivity. Qed.

Definition sevenGate (t : Seven) : Gate sevens_algebra :=
  {| threshold := (t : Carrier sevens_algebra);
     passes := fun x : Carrier sevens_algebra => eqS (meet7 t x) t;
     passes_above := fun x => eqS_true (meet7 t x) t;
     above_passes := fun x => eqS_refl (meet7 t x) t |}.

Theorem seven_gates_prime : forall t, (t = both -> False) ->
  JoinPrime sevens_algebra (sevenGate t).
Proof.
  intros t n x y; destruct t; try (destruct (n eq_refl));
    destruct x, y; simpl; intros p; first [reflexivity | discriminate p].
Qed.

Theorem seven_gates_commute : forall t, (t = both -> False) ->
  forall (V : Set) (e : Expr V), CommutesWith sevens_algebra (sevenGate t) e.
Proof.
  intros t n; apply (prime_commutes sevens_algebra sevens_preorder
    (isLattice _ sevens_lattice)); apply seven_gates_prime, n.
Qed.

Theorem both_not_prime : JoinPrime sevens_algebra (sevenGate both) -> False.
Proof. intros J; assert (p := J argued7 tested7 eq_refl); discriminate p. Qed.

Definition attempts : Expr bool := alt (atom true) (atom false).

Definition kinds (b : bool) : Seven := if b then argued7 else tested7.

Theorem both_counterexample :
  CommutesWith sevens_algebra (sevenGate both) attempts -> False.
Proof. intros h; assert (p := h kinds); discriminate p. Qed.

Theorem both_splits : forall x : Seven,
  passes _ (sevenGate both) x =
  andb (passes _ (sevenGate argued7) x) (passes _ (sevenGate tested7) x).
Proof. intros []; reflexivity. Qed.

Theorem both_from_parts : forall (V : Set) (e : Expr V) (rho : V -> Seven),
  passes _ (sevenGate both) (grade_of sevens_algebra rho e) =
  andb (holds (fun v => passes _ (sevenGate argued7) (rho v)) e)
       (holds (fun v => passes _ (sevenGate tested7) (rho v)) e).
Proof.
  intros V e rho.
  rewrite <- (seven_gates_commute argued7 (fun p => eq_ind argued7
    (fun s => match s with argued7 => True | _ => False end) I both p) V e rho).
  rewrite <- (seven_gates_commute tested7 (fun p => eq_ind tested7
    (fun s => match s with tested7 => True | _ => False end) I both p) V e rho).
  apply both_splits.
Qed.

(** * A gate on the tokens is a gate on the seven values *)

Definition floor (t : Token) : Seven :=
  match t with
  | open' => open7 | argued => mixed | tested => tested7
  | postulated => postulated7 | proven => proven7
  end.

Theorem floor_ne_both : forall t, floor t = both -> False.
Proof. intros [] p; discriminate p. Qed.

Theorem chain_gate : forall t (x : Seven),
  passes _ (tokenGate t) (chain x) = passes _ (sevenGate (floor t)) x.
Proof. intros [] []; reflexivity. Qed.

Theorem chain_gate_commutes : forall t (V : Set) (e : Expr V),
  CommutesWith sevens_algebra (sevenGate (floor t)) e.
Proof. intros t; apply seven_gates_commute, floor_ne_both. Qed.
