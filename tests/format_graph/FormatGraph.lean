-- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-- Mirrors the maximum per (project, format), status precedence and slug dimensions.
namespace FormatGraph

def joinRank (left right : Nat) := max left right
def gate (hold stage test : Nat) :=
  if hold ≠ 0 then 76 else if stage ≠ 0 ∨ test ≠ 0 then 78 else 0

theorem order (a b : Nat) : joinRank a b = joinRank b a := Nat.max_comm a b
theorem repeated (a : Nat) : joinRank a a = a := Nat.max_self a
theorem fold (a b c : Nat) : joinRank a (joinRank b c) = joinRank (joinRank a b) c :=
  (Nat.max_assoc a b c).symm

theorem holdWins (a : Nat) (h : a ≤ 4) : joinRank a 4 = 4 ∧ joinRank 4 a = 4 := by
  unfold joinRank
  omega

theorem noEarlyExit (h s t : Nat) : gate h s t = 0 ↔ h = 0 ∧ s = 0 ∧ t = 0 := by
  unfold gate
  split
  · omega
  · split <;> omega

theorem holdCannotClear (h s t : Nat) (p : 0 < h) : gate h s t = 76 := by
  simp [gate, Nat.ne_of_gt p]

theorem capacity (i j : Nat) (hi : i < 4096) (hj : j < 40) : i * 40 + j < 163840 := by omega
theorem slugFits (n : Nat) (h : n ≤ 118) : 4 + n ≤ 128 := by omega
theorem oriented : (1 : Nat) < 2 ∧ (0 : Nat) ≤ 8192 * (2-1) := by decide
theorem wrong : ¬ gate 1 0 0 = 0 := by decide

#print axioms order
#print axioms repeated
#print axioms fold
#print axioms holdWins
#print axioms noEarlyExit
#print axioms holdCannotClear
#print axioms capacity
#print axioms slugFits
#print axioms oriented
#print axioms wrong
end FormatGraph
