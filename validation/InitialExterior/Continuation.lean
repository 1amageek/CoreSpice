import Std
namespace Continuation
theorem exactCut (startHi startLo durationHi durationLo nextHi nextLo : Int) :
    (startHi + startLo + durationHi + durationLo - nextHi - nextLo = 0) ↔
      (startHi + startLo) + (durationHi + durationLo) = nextHi + nextLo := by omega

theorem binReduction (x y : Int) (h : x % 18446744073709551616 = 0) :
    x + 18446744073709551616 * y = 0 ↔ x / 18446744073709551616 + y = 0 := by omega

theorem restrictHistory {History : Type} (allowed : Nat → History → Prop)
    (n : Nat) (same : ∀ i, i < n → allowed i = allowed (i+1))
    (x : History) (initial : allowed 0 x) :
    ∀ j, j ≤ n → allowed j x := by
  intro j
  induction j with
  | zero => exact fun _ => initial
  | succ k ih =>
    intro hk
    rw [← same k (by omega)]
    exact ih (by omega)
end Continuation
