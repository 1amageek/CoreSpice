import Std

namespace Descriptor

variable {X V : Type}

/-- Refining by the tangent projection retains every genuine trajectory. -/
def step (eq : X → V → Prop) (tangent : (X → Prop) → X → V → Prop)
    (H : X → Prop) (x : X) := H x ∧ ∃ v, eq x v ∧ tangent H x v

def iterate (f : (X → Prop) → X → Prop) : Nat → X → Prop
  | 0 => fun _ => True
  | n+1 => f (iterate f n)

theorem refine (sol : X → Prop) (eq : X → V → Prop)
    (tangent : (X → Prop) → X → V → Prop)
    (necessary : ∀ H : X → Prop, (∀ x, sol x → H x) →
      ∀ x, sol x → ∃ v, eq x v ∧ tangent H x v)
    (n : Nat) : ∀ x, sol x → iterate (step eq tangent) n x := by
  induction n with
  | zero => exact fun _ _ => trivial
  | succ n ih =>
    intro x hx
    exact ⟨ih x hx, necessary _ ih x hx⟩

/-- Closure by elimination and realization by a tangent selector are separate premises. -/
theorem realization (sol H : X → Prop) (eq : X → V → Prop)
    (tangent : (X → Prop) → X → V → Prop)
    (necessary : ∀ x, sol x → H x)
    (fixed : ∀ x, H x → step eq tangent H x)
    (realize : ∀ x, H x → (∃ v, eq x v ∧ tangent H x v) → sol x) :
    ∀ x, H x ↔ sol x :=
  fun x => ⟨fun h => realize x h (fixed x h).2, necessary x⟩

/-- History filtering requires both losslessness and a bounded realization. -/
theorem entire (bounded constraint lossless : X → Prop)
    (consistent : ∀ x, bounded x → constraint x)
    (isometry : ∀ x, bounded x → lossless x)
    (witness : ∀ x, constraint x → lossless x → bounded x) :
    ∀ x, bounded x ↔ constraint x ∧ lossless x :=
  fun x => ⟨fun h => ⟨consistent x h, isometry x h⟩, fun h => witness x h.1 h.2⟩

end Descriptor

namespace Autonomous

/-- Time-independent zero-storage equations have the same cut set as the static roots. -/
theorem constantWitness {X T : Type} (root : X → Prop) (t : T) (x : X) :
    root x ↔ ∃ f : T → X, (∀ s, root (f s)) ∧ (∀ s, f s = x) := by
  constructor
  · intro h
    exact ⟨fun _ => x, fun _ => h, fun _ => rfl⟩
  · rintro ⟨f, hf, hx⟩
    exact hx t ▸ hf t

end Autonomous

namespace Knots

variable {X : Type}

/-- Total one-step coverage composes for any finite number of admitted cuts. -/
theorem forward (adm : Nat → X → Prop) (jump : Nat → X → X → Prop)
    (total : ∀ i x, adm i x → ∃ y, jump i x y ∧ adm (i+1) y)
    (n : Nat) (tail : X → Prop) (last : ∀ x, adm n x → tail x)
    (back : Nat → X → Prop) (terminal : ∀ x, tail x → back n x)
    (extend : ∀ i x y, i < n → jump i x y → back (i+1) y → back i x) :
    ∀ x, adm 0 x → back 0 x := by
  suffices h : ∀ k i, k+i = n → ∀ x, adm i x → back i x from h n 0 (by omega)
  intro k
  induction k with
  | zero =>
    intro i hi
    have he : i = n := by omega
    subst i
    exact fun x hx => terminal x (last x hx)
  | succ k ih =>
    intro i hi x hx
    obtain ⟨y,hj,hy⟩ := total i x hx
    exact extend i x y (by omega) hj (ih (i+1) (by omega) y hy)

end Knots

namespace Coupled
/-- Compose a modal energy estimate, a path estimate and a checked outward
enclosure, in any ordered scalar implementation. -/
theorem bound {S : Type} (le : S → S → Prop)
    (trans : ∀ a b c, le a b → le b c → le a c)
    (path : S → S) (mono : ∀ a b, le a b → le (path a) (path b))
    (energy modal deviation radius target : S)
    (filter : le energy modal) (edge : le deviation (path energy))
    (outward : le (path modal) radius) (fits : le radius target) : le deviation target :=
  trans _ _ _ edge (trans _ _ _ (mono _ _ filter) (trans _ _ _ outward fits))
end Coupled

namespace Escape
/-- An outward ray with a uniform nonzero rate contradicts finite
boundedness. The time increment here measures one unit of forced growth. -/
theorem noBound (distance : Nat → Nat) (bound : Nat)
    (grows : ∀ n, distance n + 1 ≤ distance (n+1))
    (bounded : ∀ n, distance n ≤ bound) : False := by
  have lower (n : Nat) : n ≤ distance n := by
    induction n with
    | zero => omega
    | succ n ih => have := grows n; omega
  have := lower (bound+1)
  have := bounded (bound+1)
  omega
end Escape

namespace Escape

/-- Conditional discrete consequence of the integrated charge estimate.
The interval argument supplies the one-step implication in the chosen time direction. -/
theorem separated (q : Nat → Nat) (threshold bound : Nat)
    (starts : threshold < q 0)
    (step : ∀ n, threshold < q n → q n + 1 ≤ q (n+1))
    (bounded : ∀ n, q n ≤ bound) : False := by
  have stays (n : Nat) : threshold < q n := by
    induction n with
    | zero => exact starts
    | succ n ih => have := step n ih; omega
  exact noBound q bound (fun n => step n (stays n)) bounded
end Escape
