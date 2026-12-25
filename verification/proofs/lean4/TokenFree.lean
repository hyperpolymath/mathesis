/-
SPDX-License-Identifier: MPL-2.0
Copyright (c) 2026 Jonathan D.A. Jewell (hyperpolymath) <j.d.a.jewell@open.ac.uk>

In what sense the seven values of experiment X-PF1 are free, Lean leg,
re-proved.

Source of truth: verification/proofs/agda/TokenFree.agda. This file restates
the same definitions, clause for clause, and proves the same theorems again;
it is not a translation. What that file says is not proved (the count of the
free bounded distributive lattice on two generators) is not proved here, and
`Lattice` is stated here too, not imported from a library.

Correspondence choices:
- The Agda file imports TokenLattice and TokenSeven. The Lean gate runs
  `lean` on one file and writes no `.olean`, so an `import` cannot be
  resolved. The first namespace below is instead a verbatim copy of the
  declarations of TokenSeven.lean that this file uses. From TokenLattice the
  Agda file uses only equality and its combinators, which are Lean's own.
- The fields of `Lattice` are `Carrier`, `meet`, `join`, `meet_comm`,
  `meet_assoc`, `join_comm`, `join_assoc`, `absorb_meet_join` and
  `absorb_join_meet`; the derived laws are `Lattice.meet_idem` and
  `Lattice.join_idem`.
- Agda's subscript 4 is a plain 4; its meet and join of four values are
  `meet4` and `join4`. Its iota is `iota`.
- Agda's module `Free` is a namespace whose declarations take the lattice and
  the two generators as their first arguments.
- `Shape` has values in `Type`, as in Agda, so `shape` is a `def`. `BHom` has
  only equations as fields, and is in `Prop` here.

Only Lean core is used: no `import`, no Mathlib, no `simp`, no `omega`.
-/

/-! ## Copied from TokenSeven.lean -/

namespace TokenSeven

inductive Seven where
  | open7 | mixed | argued7 | tested7 | both | postulated7 | proven7

def meet7 : Seven → Seven → Seven
  | .open7, .open7 => .open7
  | .open7, .mixed => .open7
  | .open7, .argued7 => .open7
  | .open7, .tested7 => .open7
  | .open7, .both => .open7
  | .open7, .postulated7 => .open7
  | .open7, .proven7 => .open7
  | .mixed, .open7 => .open7
  | .mixed, .mixed => .mixed
  | .mixed, .argued7 => .mixed
  | .mixed, .tested7 => .mixed
  | .mixed, .both => .mixed
  | .mixed, .postulated7 => .mixed
  | .mixed, .proven7 => .mixed
  | .argued7, .open7 => .open7
  | .argued7, .mixed => .mixed
  | .argued7, .argued7 => .argued7
  | .argued7, .tested7 => .mixed
  | .argued7, .both => .argued7
  | .argued7, .postulated7 => .argued7
  | .argued7, .proven7 => .argued7
  | .tested7, .open7 => .open7
  | .tested7, .mixed => .mixed
  | .tested7, .argued7 => .mixed
  | .tested7, .tested7 => .tested7
  | .tested7, .both => .tested7
  | .tested7, .postulated7 => .tested7
  | .tested7, .proven7 => .tested7
  | .both, .open7 => .open7
  | .both, .mixed => .mixed
  | .both, .argued7 => .argued7
  | .both, .tested7 => .tested7
  | .both, .both => .both
  | .both, .postulated7 => .both
  | .both, .proven7 => .both
  | .postulated7, .open7 => .open7
  | .postulated7, .mixed => .mixed
  | .postulated7, .argued7 => .argued7
  | .postulated7, .tested7 => .tested7
  | .postulated7, .both => .both
  | .postulated7, .postulated7 => .postulated7
  | .postulated7, .proven7 => .postulated7
  | .proven7, .open7 => .open7
  | .proven7, .mixed => .mixed
  | .proven7, .argued7 => .argued7
  | .proven7, .tested7 => .tested7
  | .proven7, .both => .both
  | .proven7, .postulated7 => .postulated7
  | .proven7, .proven7 => .proven7

def join7 : Seven → Seven → Seven
  | .open7, .open7 => .open7
  | .open7, .mixed => .mixed
  | .open7, .argued7 => .argued7
  | .open7, .tested7 => .tested7
  | .open7, .both => .both
  | .open7, .postulated7 => .postulated7
  | .open7, .proven7 => .proven7
  | .mixed, .open7 => .mixed
  | .mixed, .mixed => .mixed
  | .mixed, .argued7 => .argued7
  | .mixed, .tested7 => .tested7
  | .mixed, .both => .both
  | .mixed, .postulated7 => .postulated7
  | .mixed, .proven7 => .proven7
  | .argued7, .open7 => .argued7
  | .argued7, .mixed => .argued7
  | .argued7, .argued7 => .argued7
  | .argued7, .tested7 => .both
  | .argued7, .both => .both
  | .argued7, .postulated7 => .postulated7
  | .argued7, .proven7 => .proven7
  | .tested7, .open7 => .tested7
  | .tested7, .mixed => .tested7
  | .tested7, .argued7 => .both
  | .tested7, .tested7 => .tested7
  | .tested7, .both => .both
  | .tested7, .postulated7 => .postulated7
  | .tested7, .proven7 => .proven7
  | .both, .open7 => .both
  | .both, .mixed => .both
  | .both, .argued7 => .both
  | .both, .tested7 => .both
  | .both, .both => .both
  | .both, .postulated7 => .postulated7
  | .both, .proven7 => .proven7
  | .postulated7, .open7 => .postulated7
  | .postulated7, .mixed => .postulated7
  | .postulated7, .argued7 => .postulated7
  | .postulated7, .tested7 => .postulated7
  | .postulated7, .both => .postulated7
  | .postulated7, .postulated7 => .postulated7
  | .postulated7, .proven7 => .proven7
  | .proven7, .open7 => .proven7
  | .proven7, .mixed => .proven7
  | .proven7, .argued7 => .proven7
  | .proven7, .tested7 => .proven7
  | .proven7, .both => .proven7
  | .proven7, .postulated7 => .proven7
  | .proven7, .proven7 => .proven7

theorem meet7_zero (a : Seven) : meet7 .open7 a = .open7 := by cases a <;> rfl

end TokenSeven

namespace TokenFree

open TokenSeven

theorem cong2 {A B C : Type} (f : A → B → C) {a a' : A} {b b' : B}
    (h : a = a') (k : b = b') : f a b = f a' b' := by
  cases h; cases k; rfl

structure Lattice where
  Carrier : Type
  meet : Carrier → Carrier → Carrier
  join : Carrier → Carrier → Carrier
  meet_comm : ∀ a b, meet a b = meet b a
  meet_assoc : ∀ a b c, meet (meet a b) c = meet a (meet b c)
  join_comm : ∀ a b, join a b = join b a
  join_assoc : ∀ a b c, join (join a b) c = join a (join b c)
  absorb_meet_join : ∀ a b, meet a (join a b) = a
  absorb_join_meet : ∀ a b, join a (meet a b) = a

theorem Lattice.meet_idem (L : Lattice) (a : L.Carrier) : L.meet a a = a :=
  (congrArg (L.meet a) (L.absorb_join_meet a a).symm).trans
    (L.absorb_meet_join a (L.meet a a))

theorem Lattice.join_idem (L : Lattice) (a : L.Carrier) : L.join a a = a :=
  (congrArg (L.join a) (L.absorb_meet_join a a).symm).trans
    (L.absorb_join_meet a (L.join a a))

/-! ## The middle four values -/

/-- Mixed, argued, tested, both. -/
inductive Four where
  | m4 | a4 | t4 | b4

def meet4 : Four → Four → Four
  | .m4, .m4 => .m4
  | .m4, .a4 => .m4
  | .m4, .t4 => .m4
  | .m4, .b4 => .m4
  | .a4, .m4 => .m4
  | .a4, .a4 => .a4
  | .a4, .t4 => .m4
  | .a4, .b4 => .a4
  | .t4, .m4 => .m4
  | .t4, .a4 => .m4
  | .t4, .t4 => .t4
  | .t4, .b4 => .t4
  | .b4, .m4 => .m4
  | .b4, .a4 => .a4
  | .b4, .t4 => .t4
  | .b4, .b4 => .b4

def join4 : Four → Four → Four
  | .m4, .m4 => .m4
  | .m4, .a4 => .a4
  | .m4, .t4 => .t4
  | .m4, .b4 => .b4
  | .a4, .m4 => .a4
  | .a4, .a4 => .a4
  | .a4, .t4 => .b4
  | .a4, .b4 => .b4
  | .t4, .m4 => .t4
  | .t4, .a4 => .b4
  | .t4, .t4 => .t4
  | .t4, .b4 => .b4
  | .b4, .m4 => .b4
  | .b4, .a4 => .b4
  | .b4, .t4 => .b4
  | .b4, .b4 => .b4

theorem meet4_comm (a b : Four) : meet4 a b = meet4 b a := by
  cases a <;> cases b <;> rfl

theorem meet4_assoc (a b c : Four) : meet4 (meet4 a b) c = meet4 a (meet4 b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem join4_comm (a b : Four) : join4 a b = join4 b a := by
  cases a <;> cases b <;> rfl

theorem join4_assoc (a b c : Four) : join4 (join4 a b) c = join4 a (join4 b c) := by
  cases a <;> cases b <;> cases c <;> rfl

theorem absorb_meet4_join4 (a b : Four) : meet4 a (join4 a b) = a := by
  cases a <;> cases b <;> rfl

theorem absorb_join4_meet4 (a b : Four) : join4 a (meet4 a b) = a := by
  cases a <;> cases b <;> rfl

theorem meet4_distrib_join4 (a b c : Four) :
    meet4 a (join4 b c) = join4 (meet4 a b) (meet4 a c) := by
  cases a <;> cases b <;> cases c <;> rfl

def fourLattice : Lattice where
  Carrier := Four
  meet := meet4
  join := join4
  meet_comm := meet4_comm
  meet_assoc := meet4_assoc
  join_comm := join4_comm
  join_assoc := join4_assoc
  absorb_meet_join := absorb_meet4_join4
  absorb_join_meet := absorb_join4_meet4

/-! ## The universal property of Four -/

namespace Free

variable (L : Lattice) (x y : L.Carrier)

theorem l1 : L.meet (L.meet x y) x = L.meet x y :=
  (L.meet_comm (L.meet x y) x).trans
    ((L.meet_assoc x x y).symm.trans (congrArg (fun z => L.meet z y) (L.meet_idem x)))

theorem l2 : L.meet (L.meet x y) y = L.meet x y :=
  (L.meet_assoc x y y).trans (congrArg (L.meet x) (L.meet_idem y))

theorem l3 : L.meet (L.meet x y) (L.join x y) = L.meet x y :=
  (congrArg (fun z => L.meet z (L.join x y)) (L.meet_comm x y)).trans
    ((L.meet_assoc y x (L.join x y)).trans
      ((congrArg (L.meet y) (L.absorb_meet_join x y)).trans (L.meet_comm y x)))

theorem l4 : L.meet x (L.join x y) = x := L.absorb_meet_join x y

theorem l5 : L.meet y (L.join x y) = y :=
  (congrArg (L.meet y) (L.join_comm x y)).trans (L.absorb_meet_join y x)

theorem j1 : L.join (L.join x y) x = L.join x y :=
  (L.join_comm (L.join x y) x).trans
    ((L.join_assoc x x y).symm.trans (congrArg (fun z => L.join z y) (L.join_idem x)))

theorem j2 : L.join (L.join x y) y = L.join x y :=
  (L.join_assoc x y y).trans (congrArg (L.join x) (L.join_idem y))

theorem j3 : L.join (L.join x y) (L.meet x y) = L.join x y :=
  (congrArg (fun z => L.join z (L.meet x y)) (L.join_comm x y)).trans
    ((L.join_assoc y x (L.meet x y)).trans
      ((congrArg (L.join y) (L.absorb_join_meet x y)).trans (L.join_comm y x)))

theorem j4 : L.join x (L.meet x y) = x := L.absorb_join_meet x y

theorem j5 : L.join y (L.meet x y) = y :=
  (congrArg (L.join y) (L.meet_comm x y)).trans (L.absorb_join_meet y x)

def lift : Four → L.Carrier
  | .m4 => L.meet x y
  | .a4 => x
  | .t4 => y
  | .b4 => L.join x y

theorem lift_a : lift L x y .a4 = x := rfl

theorem lift_t : lift L x y .t4 = y := rfl

theorem lift_meet : ∀ f g : Four,
    lift L x y (meet4 f g) = L.meet (lift L x y f) (lift L x y g)
  | .m4, .m4 => (L.meet_idem (L.meet x y)).symm
  | .m4, .a4 => (l1 L x y).symm
  | .m4, .t4 => (l2 L x y).symm
  | .m4, .b4 => (l3 L x y).symm
  | .a4, .m4 => (l1 L x y).symm.trans (L.meet_comm (L.meet x y) x)
  | .a4, .a4 => (L.meet_idem x).symm
  | .a4, .t4 => rfl
  | .a4, .b4 => (l4 L x y).symm
  | .t4, .m4 => (l2 L x y).symm.trans (L.meet_comm (L.meet x y) y)
  | .t4, .a4 => L.meet_comm x y
  | .t4, .t4 => (L.meet_idem y).symm
  | .t4, .b4 => (l5 L x y).symm
  | .b4, .m4 => (l3 L x y).symm.trans (L.meet_comm (L.meet x y) (L.join x y))
  | .b4, .a4 => (l4 L x y).symm.trans (L.meet_comm x (L.join x y))
  | .b4, .t4 => (l5 L x y).symm.trans (L.meet_comm y (L.join x y))
  | .b4, .b4 => (L.meet_idem (L.join x y)).symm

theorem lift_join : ∀ f g : Four,
    lift L x y (join4 f g) = L.join (lift L x y f) (lift L x y g)
  | .m4, .m4 => (L.join_idem (L.meet x y)).symm
  | .m4, .a4 => (j4 L x y).symm.trans (L.join_comm x (L.meet x y))
  | .m4, .t4 => (j5 L x y).symm.trans (L.join_comm y (L.meet x y))
  | .m4, .b4 => (j3 L x y).symm.trans (L.join_comm (L.join x y) (L.meet x y))
  | .a4, .m4 => (j4 L x y).symm
  | .a4, .a4 => (L.join_idem x).symm
  | .a4, .t4 => rfl
  | .a4, .b4 => (j1 L x y).symm.trans (L.join_comm (L.join x y) x)
  | .t4, .m4 => (j5 L x y).symm
  | .t4, .a4 => L.join_comm x y
  | .t4, .t4 => (L.join_idem y).symm
  | .t4, .b4 => (j2 L x y).symm.trans (L.join_comm (L.join x y) y)
  | .b4, .m4 => (j3 L x y).symm
  | .b4, .a4 => (j1 L x y).symm
  | .b4, .t4 => (j2 L x y).symm
  | .b4, .b4 => (L.join_idem (L.join x y)).symm

/-- Any map that preserves meet and join and agrees on the two generators is
    `lift`. -/
theorem unique (G : Four → L.Carrier)
    (Gm : ∀ f g, G (meet4 f g) = L.meet (G f) (G g))
    (Gj : ∀ f g, G (join4 f g) = L.join (G f) (G g))
    (ga : G .a4 = x) (gt : G .t4 = y) : ∀ f, G f = lift L x y f
  | .m4 => (Gm .a4 .t4).trans (cong2 L.meet ga gt)
  | .a4 => ga
  | .t4 => gt
  | .b4 => (Gj .a4 .t4).trans (cong2 L.join ga gt)

end Free

/-! ## Four inside Seven -/

def iota : Four → Seven
  | .m4 => .mixed
  | .a4 => .argued7
  | .t4 => .tested7
  | .b4 => .both

theorem iota_meet (a b : Four) : iota (meet4 a b) = meet7 (iota a) (iota b) := by
  cases a <;> cases b <;> rfl

theorem iota_join (a b : Four) : iota (join4 a b) = join7 (iota a) (iota b) := by
  cases a <;> cases b <;> rfl

theorem iota_injective (a b : Four) (h : iota a = iota b) : a = b := by
  cases a <;> cases b <;>
    first | exact Eq.refl _ | exact Seven.noConfusion h

inductive Shape : Seven → Type where
  | bottom : Shape .open7
  | middle (f : Four) : Shape (iota f)
  | top_1 : Shape .postulated7
  | top_2 : Shape .proven7

def shape : (s : Seven) → Shape s
  | .open7 => .bottom
  | .mixed => .middle .m4
  | .argued7 => .middle .a4
  | .tested7 => .middle .t4
  | .both => .middle .b4
  | .postulated7 => .top_1
  | .proven7 => .top_2

theorem bottom_below_middle (f : Four) : meet7 .open7 (iota f) = .open7 :=
  meet7_zero (iota f)

theorem middle_below_top (f : Four) : meet7 (iota f) .postulated7 = iota f := by
  cases f <;> rfl

theorem top_chain : meet7 .postulated7 .proven7 = .postulated7 := rfl

/-! ## Seven is not the free bounded distributive lattice on two generators -/

structure BHom (h : Seven → Seven) : Prop where
  pres_meet : ∀ a b, h (meet7 a b) = meet7 (h a) (h b)
  pres_join : ∀ a b, h (join7 a b) = join7 (h a) (h b)
  pres_zero : h .open7 = .open7
  pres_one : h .proven7 = .proven7
  gen_a : h .argued7 = .argued7
  gen_t : h .tested7 = .tested7

/-- Merge the two members of the top chain. -/
def collapse : Seven → Seven
  | .postulated7 => .proven7
  | .open7 => .open7
  | .mixed => .mixed
  | .argued7 => .argued7
  | .tested7 => .tested7
  | .both => .both
  | .proven7 => .proven7

theorem collapse_meet (a b : Seven) :
    collapse (meet7 a b) = meet7 (collapse a) (collapse b) := by
  cases a <;> cases b <;> rfl

theorem collapse_join (a b : Seven) :
    collapse (join7 a b) = join7 (collapse a) (collapse b) := by
  cases a <;> cases b <;> rfl

theorem id_BHom : BHom (fun s => s) :=
  ⟨fun _ _ => rfl, fun _ _ => rfl, rfl, rfl, rfl, rfl⟩

theorem collapse_BHom : BHom collapse :=
  ⟨collapse_meet, collapse_join, rfl, rfl, rfl, rfl⟩

theorem postulated_ne_proven : Seven.postulated7 = .proven7 → False :=
  fun h => Seven.noConfusion h

/-- Two bound-preserving maps that fix both generators need not be equal. -/
theorem not_unique
    (u : ∀ h k : Seven → Seven, BHom h → BHom k → ∀ s, h s = k s) : False :=
  postulated_ne_proven
    (u (fun s => s) collapse id_BHom collapse_BHom .postulated7)

end TokenFree
