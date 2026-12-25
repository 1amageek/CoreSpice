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
