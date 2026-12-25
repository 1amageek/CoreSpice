import Std
namespace Boundaries

/-- Both half-spaces for every coordinate suffice even when they overlap. -/
theorem containment {X : Type} (root : X → Prop) (n : Nat)
    (inside left right : Fin n → X → Prop)
    (cover : ∀ i x, inside i x ∨ left i x ∨ right i x)
    (reject : ∀ i x, left i x ∨ right i x → ¬root x) :
    ∀ x, root x → ∀ i, inside i x := by
  intro x hx i
  exact (cover i x).resolve_right (fun outside => reject i x outside hx)

/-- All included and residual cells preserve the original solution set. -/
theorem keepUnresolved {X : Type} (root covered excluded : X → Prop)
    (partition : ∀ x, covered x ∨ excluded x)
    (proof : ∀ x, excluded x → ¬ root x) :
    ∀ x, root x ↔ covered x ∧ root x := by
  intro x
  exact ⟨fun h => ⟨(partition x).resolve_right (fun e => proof x e h), h⟩, And.right⟩

theorem projection {X Y : Type} (lift : Y → X) (project : X → Y)
    (original : X → Prop) (reduced : Y → Prop)
    (complete : ∀ x, original x → reduced (project x) ∧ lift (project x) = x)
    (sound : ∀ y, reduced y → original (lift y)) :
    ∀ x, original x ↔ ∃ y, reduced y ∧ lift y = x := by
  intro x
  constructor
  · exact fun hx => ⟨project x, complete x hx⟩
  · rintro ⟨y, hy, rfl⟩
    exact sound y hy
end Boundaries
