import Init.Grind.Ordered.Ring

/-
Specification-derived algebra only. No implementation is imported.
The scalar is an arbitrary linearly ordered ring. Vector addition is an
abelian group. The norm laws, global affine law, and uniform residual estimate
are explicit assumptions; this file does not certify floating-point bounds.
-/
namespace ExteriorAlgebra
open Lean.Grind

variable {V P S : Type}
variable [AddCommGroup V]
variable [Ring S] [LE S] [LT S] [Std.LawfulOrderLT S]
variable [Std.IsLinearOrder S] [OrderedRing S]

def affine (J : V → V) (b : P → V) (p : P) (z : V) : V := J z + b p
def residual (J Y : V → V) (z : V) : V := z - Y (J z)

/-- Two roots at the same parameter coincide under a global residual contraction. -/
theorem affineRootUnique
    (J Y : V → V) (b : P → V) (norm : V → S) (q : S)
    (mapSub : ∀ x y, J (x - y) = J x - J y)
    (Yzero : Y 0 = 0)
    (positive : ∀ z, z ≠ 0 → 0 < norm z)
    (contraction : ∀ z, norm (residual J Y z) ≤ q * norm z)
    (strict : q < 1)
    (p : P) (x y : V)
    (hx : affine J b p x = 0) (hy : affine J b p y = 0) : x = y := by
  apply Classical.byContradiction
  intro different
  have jd : J x = J y :=
    (AddCommGroup.add_left_inj (b p)).mp (hx.trans hy.symm)
  have deltaNonzero : x - y ≠ 0 := by
    intro zero
    exact different (AddCommGroup.sub_eq_zero_iff.mp zero)
  have zeroJ : J (x - y) = 0 := by
    rw [mapSub, jd, AddCommGroup.sub_self]
  have fixed : residual J Y (x - y) = x - y := by
    rw [residual, zeroJ, Yzero, AddCommGroup.sub_eq_add_neg,
      AddCommGroup.neg_zero, AddCommMonoid.add_zero]
  have upper := contraction (x - y)
  rw [fixed] at upper
  have smaller : q * norm (x - y) < norm (x - y) := by
    simpa only [Semiring.one_mul] using
      (OrderedRing.mul_lt_mul_of_pos_right strict (positive _ deltaNonzero))
  exact Preorder.not_ge_of_lt smaller upper

omit [AddCommGroup V] in
/-- Existence in a checked subset plus global uniqueness gives exterior inclusion. -/
theorem allRootsInTarget
    (root : P → V → Prop) (requested : P → Prop)
    (checked target : P → V → Prop)
    (existsChecked : ∀ p, requested p → ∃ z, checked p z ∧ root p z)
    (checkedInside : ∀ p z, checked p z → target p z)
    (unique : ∀ p x y, root p x → root p y → x = y) :
    ∀ p, requested p → ∀ z, root p z → target p z := by
  intro p admitted z hz
  obtain ⟨w, hw, hroot⟩ := existsChecked p admitted
  have equal := unique p z w hz hroot
  rw [equal]
  exact checkedInside p w hw

omit [AddCommGroup V] in
/-- A finite target cover enters checked leaf boxes in the stated direction. -/
theorem targetCoveredByCheckedLeaves
    {I : Type} (leaves : List I) (target : V → Prop)
    (leaf checkedLeaf : I → V → Prop)
    (cover : ∀ z, target z → ∃ i, i ∈ leaves ∧ leaf i z)
    (leafInside : ∀ i, i ∈ leaves → ∀ z, leaf i z → checkedLeaf i z) :
    ∀ z, target z → ∃ i, i ∈ leaves ∧ checkedLeaf i z := by
  intro z hz
  obtain ⟨i, member, inside⟩ := cover z hz
  exact ⟨i, member, leafInside i member z inside⟩

omit [AddCommGroup V] in
/-- Behavioral composition needs independently established parameter-scope coverage. -/
theorem entireResponseComposition
    {Response : Type} (entire : Response → Prop)
    (parameter : Response → P) (state : Response → V)
    (requested : P → Prop) (root target : P → V → Prop)
    (scopeCoverage : ∀ response, entire response → requested (parameter response))
    (equation : ∀ response, entire response → root (parameter response) (state response))
    (exterior : ∀ p, requested p → ∀ z, root p z → target p z) :
    ∀ response, entire response → target (parameter response) (state response) := by
  intro response proof
  exact exterior (parameter response) (scopeCoverage response proof)
    (state response) (equation response proof)

/-- Individually bounded constant capacitor responses have no common upper bound. -/
theorem noCommonConstantBound : ¬ ∃ bound : S, ∀ constant : S, constant ≤ bound := by
  intro ⟨bound, upper⟩
  have strict : bound < bound + 1 := by
    have translated := OrderedAdd.add_lt_left (OrderedRing.zero_lt_one (R := S)) bound
    simpa only [AddCommMonoid.zero_add, AddCommMonoid.add_zero, AddCommMonoid.add_comm] using translated
  exact Preorder.not_ge_of_lt strict (upper (bound + 1))

#print axioms affineRootUnique
#print axioms allRootsInTarget
#print axioms targetCoveredByCheckedLeaves
#print axioms entireResponseComposition
#print axioms noCommonConstantBound
end ExteriorAlgebra
