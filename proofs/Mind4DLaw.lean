/-
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
Mind4DLaw.lean -- Formal Mathematical Core for the OM4D01 Hybrid 4D Causal Cone +
Discrete Z_4 Gauge Holonomy Model (`omega-mind4d`).

Model-to-System Link:
  - Source specification: `spec/OM4D01.md` (locked constants and invariants):
    * Node kinds: 0..6 (`idea`, `note`, `paper`, `repo`, `cortex-circuit`, `receipt`, `discovery`)
    * Edge types: 0..5 (`supports`, `contradicts`, `depends-on`, `supersedes`, `proves`, `interferes-with`)
    * 4D coordinates: `(x_topic, y_mech, z_evid : Int, t_causal : Nat)` with 3D Manhattan distance
      `d3(u, v) = |x_v - x_u| + |y_v - y_u| + |z_v - z_u|` and lightcone constant `C_CONE = 8192`
    * Strict causal lightcone (`depends-on`, `supersedes`): `t_src < t_dst ∧ d3(src, dst) <= C_CONE * (t_dst - t_src)`
    * Hybrid causal DAG (`proves`, `interferes-with`): `t_src <= t_dst`, lightcone when `dt > 0`, acyclic DAG
    * Supersedes uniqueness: `outdeg_supersedes(src) <= 1` and `t_src < t_dst` -> unique active terminal tip
    * Discrete gauge group: `Z_4 = Fin 4` (`+ mod 4`, reverse traversal `(4 - g) mod 4`), default gauges
      `supports=0, contradicts=2, depends-on=0, supersedes=1, proves=0, interferes-with=1`
    * Castagnoli CRC-32C: reflected polynomial `0x82F63B78`, init/xorout `0xFFFFFFFF`,
      standard check value `"123456789" -> 0xE3069283`
    * Binary slab framing: `64 + 64 * N + 48 * E + S`
  - Scope: Proves invariants of the formal OM4D01 mathematical model above. Runtime CLI/slab parity
    and live HTTP checks are verified separately by `tests/test_core.sh` and `verifier`.

Audit floor: Standalone core Lean 4.36.0, ZERO `sorry`, ZERO `native_decide`,
standard core axioms only (`propext`, `Classical.choice`, `Quot.sound`),
and 7 broken-model negative controls (`neg_ctrl_*`).
-/

section Mind4DLaw

-- ============================================================
-- 1. OM4D01 Domain Constants, Coordinates & 4D Lightcone Metric
-- ============================================================

def C_CONE : Nat := 8192

inductive NodeKind where
  | idea
  | note
  | paper
  | repo
  | cortexCircuit
  | receipt
  | discovery
  deriving DecidableEq

def NodeKind.toCode : NodeKind → Nat
  | .idea          => 0
  | .note          => 1
  | .paper         => 2
  | .repo          => 3
  | .cortexCircuit => 4
  | .receipt       => 5
  | .discovery     => 6

theorem nodeKind_toCode_injective (a b : NodeKind) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [NodeKind.toCode] at h ⊢

inductive RelType where
  | supports
  | contradicts
  | dependsOn
  | supersedes
  | proves
  | interferesWith
  deriving DecidableEq

def RelType.toCode : RelType → Nat
  | .supports       => 0
  | .contradicts    => 1
  | .dependsOn      => 2
  | .supersedes     => 3
  | .proves         => 4
  | .interferesWith => 5

def RelType.isCausal : RelType → Bool
  | .supports       => false
  | .contradicts    => false
  | .dependsOn      => true
  | .supersedes     => true
  | .proves         => true
  | .interferesWith => true

def RelType.isStrictCausal : RelType → Bool
  | .dependsOn  => true
  | .supersedes => true
  | _           => false

abbrev Z4 := Fin 4

def RelType.defaultGauge : RelType → Z4
  | .supports       => 0
  | .contradicts    => 2
  | .dependsOn      => 0
  | .supersedes     => 1
  | .proves         => 0
  | .interferesWith => 1

theorem relType_toCode_injective (a b : RelType) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [RelType.toCode] at h ⊢

structure Coord4D where
  x : Int
  y : Int
  z : Int
  t : Nat
  deriving DecidableEq

/-- 3D spatial Manhattan distance `d3(u, v) = |x_v - x_u| + |y_v - y_u| + |z_v - z_u|`. -/
def d3 (u v : Coord4D) : Nat :=
  (v.x - u.x).natAbs + (v.y - u.y).natAbs + (v.z - u.z).natAbs

private theorem natAbs_sub_symm (a b : Int) : (b - a).natAbs = (a - b).natAbs := by
  have h : b - a = -(a - b) := by omega
  rw [h, Int.natAbs_neg]

private theorem natAbs_sub_triangle (a b c : Int) :
    (c - a).natAbs ≤ (b - a).natAbs + (c - b).natAbs := by
  have h : c - a = (b - a) + (c - b) := by omega
  rw [h]
  exact Int.natAbs_add_le (b - a) (c - b)

theorem d3_self (u : Coord4D) : d3 u u = 0 := by
  simp [d3]

theorem d3_symm (u v : Coord4D) : d3 u v = d3 v u := by
  simp only [d3]
  rw [natAbs_sub_symm u.x v.x, natAbs_sub_symm u.y v.y, natAbs_sub_symm u.z v.z]

theorem d3_triangle (u v w : Coord4D) : d3 u w ≤ d3 u v + d3 v w := by
  simp only [d3]
  have hx := natAbs_sub_triangle u.x v.x w.x
  have hy := natAbs_sub_triangle u.y v.y w.y
  have hz := natAbs_sub_triangle u.z v.z w.z
  omega

/-- Strict OM4D01 causal lightcone (`depends-on`, `supersedes`). -/
def StrictLightcone (c : Nat) (u v : Coord4D) : Prop :=
  u.t < v.t ∧ d3 u v ≤ c * (v.t - u.t)

/-- Hybrid OM4D01 causal lightcone (`proves`, `interferes-with`). -/
def CausalLightcone (c : Nat) (u v : Coord4D) : Prop :=
  u.t ≤ v.t ∧ (u.t < v.t → d3 u v ≤ c * (v.t - u.t))

theorem strictLightcone_irrefl (c : Nat) (u : Coord4D) : ¬ StrictLightcone c u u := by
  intro ⟨hlt, _⟩
  exact Nat.lt_irrefl u.t hlt

theorem strictLightcone_trans (c : Nat) (u v w : Coord4D)
    (huv : StrictLightcone c u v) (hvw : StrictLightcone c v w) :
    StrictLightcone c u w := by
  rcases huv with ⟨ht1, hd1⟩
  rcases hvw with ⟨ht2, hd2⟩
  refine ⟨Nat.lt_trans ht1 ht2, ?_⟩
  have htri := d3_triangle u v w
  have hdt : (v.t - u.t) + (w.t - v.t) = w.t - u.t := by omega
  have hmul : c * (v.t - u.t) + c * (w.t - v.t) = c * (w.t - u.t) := by
    rw [← Nat.mul_add, hdt]
  omega

theorem strictLightcone_asym (c : Nat) (u v : Coord4D)
    (huv : StrictLightcone c u v) : ¬ StrictLightcone c v u := by
  intro hvu
  exact strictLightcone_irrefl c u (strictLightcone_trans c u v u huv hvu)

theorem strictLightcone_implies_causal (c : Nat) (u v : Coord4D)
    (h : StrictLightcone c u v) : CausalLightcone c u v :=
  ⟨Nat.le_of_lt h.1, fun _ => h.2⟩

-- ============================================================
-- 2. Causal Acyclicity, Backward Well-Foundedness & Forward Cone
-- ============================================================

/-- Non-empty directed path (`>= 1` edge). -/
inductive ReachPlus {V : Type} (R : V → V → Prop) : V → V → Prop where
  | single {u v : V} : R u v → ReachPlus R u v
  | step   {u v w : V} : R u v → ReachPlus R v w → ReachPlus R u w

/-- Reflexive-transitive closure (`>= 0` edges); defines the forward causal impact cone. -/
inductive ReachStar {V : Type} (R : V → V → Prop) : V → V → Prop where
  | refl (u : V) : ReachStar R u u
  | step {u v w : V} : R u v → ReachStar R v w → ReachStar R u w

def ForwardCone {V : Type} (R : V → V → Prop) (src dst : V) : Prop :=
  ReachStar R src dst

theorem reachPlus_trans {V : Type} {R : V → V → Prop} {u v w : V}
    (h1 : ReachPlus R u v) (h2 : ReachPlus R v w) : ReachPlus R u w := by
  induction h1 with
  | single huv => exact ReachPlus.step huv h2
  | step huv _ ih => exact ReachPlus.step huv (ih h2)

theorem reachStar_trans {V : Type} {R : V → V → Prop} {u v w : V}
    (h1 : ReachStar R u v) (h2 : ReachStar R v w) : ReachStar R u w := by
  induction h1 with
  | refl _ => exact h2
  | step huv _ ih => exact ReachStar.step huv (ih h2)

theorem reachPlus_of_reachStar_step {V : Type} {R : V → V → Prop} {u v w : V}
    (h1 : ReachStar R u v) (h2 : R v w) : ReachPlus R u w := by
  induction h1 with
  | refl _ => exact ReachPlus.single h2
  | step huv _ ih => exact ReachPlus.step huv (ih h2)

/-- Every non-empty path of strict-lightcone edges remains strictly inside the lightcone. -/
theorem reachPlus_strictLightcone {V : Type} {R : V → V → Prop} (pos : V → Coord4D) (c : Nat)
    (hCone : ∀ u v, R u v → StrictLightcone c (pos u) (pos v))
    {u v : V} (hPath : ReachPlus R u v) :
    StrictLightcone c (pos u) (pos v) := by
  induction hPath with
  | single huv => exact hCone _ _ huv
  | step huv _ ih => exact strictLightcone_trans c _ _ _ (hCone _ _ huv) ih

/-- Strict lightcone ordering guarantees zero directed causal cycles of any length. -/
theorem strict_lightcone_acyclic {V : Type} {R : V → V → Prop} (pos : V → Coord4D) (c : Nat)
    (hCone : ∀ u v, R u v → StrictLightcone c (pos u) (pos v)) :
    ∀ u, ¬ ReachPlus R u u := by
  intro u hcyc
  exact strictLightcone_irrefl c (pos u) (reachPlus_strictLightcone pos c hCone hcyc)

/-- Strict temporal ordering `t_src < t_dst` alone guarantees zero directed cycles. -/
theorem strict_t_acyclic {V : Type} {R : V → V → Prop} (t : V → Nat)
    (hT : ∀ u v, R u v → t u < t v) :
    ∀ u, ¬ ReachPlus R u u := by
  have hmono : ∀ {a b : V}, ReachPlus R a b → t a < t b := by
    intro a b hp
    induction hp with
    | single hab => exact hT _ _ hab
    | step hab _ ih => exact Nat.lt_trans (hT _ _ hab) ih
  intro u hcyc
  exact Nat.lt_irrefl (t u) (hmono hcyc)

/-- Lexicographic causal order for the hybrid OM4D01 DAG:
    strict epoch advance `t_src < t_dst`, or same-epoch `proves`/`interferes-with`
    ordered by a DAG topological rank `rank u < rank v`. -/
def LexCausalOrder {V : Type} (pos : V → Coord4D) (rank : V → Nat) (u v : V) : Prop :=
  (pos u).t < (pos v).t ∨ ((pos u).t = (pos v).t ∧ rank u < rank v)

theorem lexCausalOrder_trans {V : Type} (pos : V → Coord4D) (rank : V → Nat) {u v w : V}
    (h1 : LexCausalOrder pos rank u v) (h2 : LexCausalOrder pos rank v w) :
    LexCausalOrder pos rank u w := by
  rcases h1 with ht1 | ⟨heq1, hr1⟩
  · rcases h2 with ht2 | ⟨heq2, _⟩
    · exact Or.inl (Nat.lt_trans ht1 ht2)
    · exact Or.inl (heq2 ▸ ht1)
  · rcases h2 with ht2 | ⟨heq2, hr2⟩
    · exact Or.inl (heq1.symm ▸ ht2)
    · exact Or.inr ⟨Eq.trans heq1 heq2, Nat.lt_trans hr1 hr2⟩

theorem lexCausalOrder_irrefl {V : Type} (pos : V → Coord4D) (rank : V → Nat) (u : V) :
    ¬ LexCausalOrder pos rank u u := by
  intro h
  rcases h with ht | ⟨_, hr⟩
  · exact Nat.lt_irrefl _ ht
  · exact Nat.lt_irrefl _ hr

theorem hybrid_causal_acyclic {V : Type} {R : V → V → Prop}
    (pos : V → Coord4D) (rank : V → Nat)
    (hLex : ∀ u v, R u v → LexCausalOrder pos rank u v) :
    ∀ u, ¬ ReachPlus R u u := by
  have hmono : ∀ {a b : V}, ReachPlus R a b → LexCausalOrder pos rank a b := by
    intro a b hp
    induction hp with
    | single hab => exact hLex _ _ hab
    | step hab _ ih => exact lexCausalOrder_trans pos rank (hLex _ _ hab) ih
  intro u hcyc
  exact lexCausalOrder_irrefl pos rank u (hmono hcyc)

theorem hybrid_causal_t_monotone {V : Type} {R : V → V → Prop}
    (pos : V → Coord4D) (rank : V → Nat)
    (hLex : ∀ u v, R u v → LexCausalOrder pos rank u v)
    {u v : V} (hp : ReachPlus R u v) :
    (pos u).t ≤ (pos v).t := by
  induction hp with
  | single huv =>
    rcases hLex _ _ huv with ht | ⟨heq, _⟩
    · exact Nat.le_of_lt ht
    · exact Nat.le_of_eq heq
  | step huv _ ih =>
    rcases hLex _ _ huv with ht | ⟨heq, _⟩
    · exact Nat.le_trans (Nat.le_of_lt ht) ih
    · exact Nat.le_trans (Nat.le_of_eq heq) ih

/-- Well-foundedness of backward causal lookup under strict temporal ordering:
    stepping backward along `u -> v` from any node `v` is guaranteed to terminate. -/
theorem backward_causal_wf {V : Type} {R : V → V → Prop} (t : V → Nat)
    (hT : ∀ u v, R u v → t u < t v) :
    WellFounded R :=
  Subrelation.wf (fun {a b} hab => hT a b hab) (InvImage.wf t Nat.lt_wfRel.wf)

/-- Lexicographic order on `Nat × Nat` is well-founded (core Lean proof, no Mathlib). -/
def NatLex (p q : Nat × Nat) : Prop :=
  p.1 < q.1 ∨ (p.1 = q.1 ∧ p.2 < q.2)

theorem natLex_wf : WellFounded NatLex := by
  refine ⟨fun ⟨a, b⟩ => ?_⟩
  induction a using Nat.strongRecOn generalizing b with
  | ind a ihA =>
    induction b using Nat.strongRecOn with
    | ind b ihB =>
      refine Acc.intro (a, b) ?_
      intro ⟨a', b'⟩ hlt
      rcases hlt with ha | ⟨heq, hb⟩
      · exact ihA a' ha b'
      · cases heq
        exact ihB b' hb

/-- Well-foundedness of backward causal lookup across the full hybrid OM4D01 causal DAG
    (including same-epoch `proves` and `interferes-with` edges). -/
theorem hybrid_backward_causal_wf {V : Type} {R : V → V → Prop}
    (pos : V → Coord4D) (rank : V → Nat)
    (hLex : ∀ u v, R u v → LexCausalOrder pos rank u v) :
    WellFounded R :=
  Subrelation.wf
    (fun {a b} hab => hLex a b hab)
    (InvImage.wf (fun v => ((pos v).t, rank v)) natLex_wf)

/-- Forward causal impact closure is reflexive, transitive, and monotone under edge appends. -/
theorem forwardCone_refl {V : Type} (R : V → V → Prop) (u : V) :
    ForwardCone R u u :=
  ReachStar.refl u

theorem forwardCone_trans {V : Type} {R : V → V → Prop} {u v w : V}
    (h1 : ForwardCone R u v) (h2 : ForwardCone R v w) :
    ForwardCone R u w :=
  reachStar_trans h1 h2

theorem forwardCone_edge_impact {V : Type} {R : V → V → Prop} {u v : V}
    (huv : R u v) : ∀ w, ForwardCone R v w → ForwardCone R u w :=
  fun _ hvw => ReachStar.step huv hvw

theorem forwardCone_monotone_append {V : Type} {R₁ R₂ : V → V → Prop}
    (hSub : ∀ x y, R₁ x y → R₂ x y) {u w : V}
    (hCone : ForwardCone R₁ u w) :
    ForwardCone R₂ u w := by
  induction hCone with
  | refl _ => exact ReachStar.refl _
  | step hxy _ ih => exact ReachStar.step (hSub _ _ hxy) ih

-- ============================================================
-- 3. Supersede Monotonicity, Append-Only History & Unique Tip
-- ============================================================

/-- Append-only record list never mutates any previously written record index. -/
theorem append_preserves_prefix {α : Type} (xs ys : List α) (i : Nat) (hi : i < xs.length) :
    (xs ++ ys)[i]? = xs[i]? := by
  rw [List.getElem?_append_left hi]

theorem append_preserves_mem {α : Type} (xs ys : List α) (x : α) (hx : x ∈ xs) :
    x ∈ xs ++ ys :=
  List.mem_append_left ys hx

/-- A node is a terminal active tip when it has zero outgoing `supersedes` edges. -/
def IsTerminalTip {V : Type} (Sup : V → V → Prop) (tip : V) : Prop :=
  ∀ w, ¬ Sup tip w

/-- `tip` is the active terminal tip of `u` when reachable via `supersedes*` and terminal. -/
def ActiveTipOf {V : Type} (Sup : V → V → Prop) (u tip : V) : Prop :=
  ReachStar Sup u tip ∧ IsTerminalTip Sup tip

theorem terminal_reachStar_eq {V : Type} {Sup : V → V → Prop} {tip w : V}
    (hTerm : IsTerminalTip Sup tip) (hReach : ReachStar Sup tip w) :
    tip = w := by
  cases hReach with
  | refl _ => rfl
  | step hstep _ => exact False.elim (hTerm _ hstep)

/-- Functional outdegree (`outdeg_supersedes <= 1`) linearizes every forward supersede chain. -/
theorem supersedes_reach_linear {V : Type} {Sup : V → V → Prop}
    (hFunc : ∀ u v₁ v₂, Sup u v₁ → Sup u v₂ → v₁ = v₂)
    {u a b : V} (ha : ReachStar Sup u a) (hb : ReachStar Sup u b) :
    ReachStar Sup a b ∨ ReachStar Sup b a := by
  induction ha generalizing b with
  | refl _ => exact Or.inl hb
  | step huv _ ih =>
    cases hb with
    | refl _ => exact Or.inr (ReachStar.step huv ‹_›)
    | step huv' hvb' =>
      have heq := hFunc _ _ _ huv huv'
      subst heq
      exact ih hvb'

/-- Unique Active Terminal Tip Theorem: under `outdeg_supersedes <= 1`, any two terminal
    tips reachable from `u` must be identical. -/
theorem supersedes_unique_active_tip {V : Type} {Sup : V → V → Prop}
    (hFunc : ∀ u v₁ v₂, Sup u v₁ → Sup u v₂ → v₁ = v₂)
    {u tip₁ tip₂ : V}
    (h1 : ActiveTipOf Sup u tip₁) (h2 : ActiveTipOf Sup u tip₂) :
    tip₁ = tip₂ := by
  rcases supersedes_reach_linear hFunc h1.1 h2.1 with h12 | h21
  · exact terminal_reachStar_eq h1.2 h12
  · exact (terminal_reachStar_eq h2.2 h21).symm

/-- Executable fuel-bounded supersede tip follower on any finite OM4D01 slab. -/
def followTip {V : Type} (nextSup : V → Option V) : Nat → V → V
  | 0, u => u
  | fuel + 1, u =>
    match nextSup u with
    | none => u
    | some v => followTip nextSup fuel v

theorem followTip_reaches {V : Type} (nextSup : V → Option V) (fuel : Nat) (u : V) :
    ReachStar (fun a b => nextSup a = some b) u (followTip nextSup fuel u) := by
  induction fuel generalizing u with
  | zero => exact ReachStar.refl u
  | succ k ih =>
    simp only [followTip]
    cases h : nextSup u with
    | none => exact ReachStar.refl u
    | some v => exact ReachStar.step h (ih v)

theorem followTip_t_monotone {V : Type} (t : V → Nat) (nextSup : V → Option V)
    (hStrictT : ∀ u v, nextSup u = some v → t u < t v)
    (fuel : Nat) (u : V) :
    t u ≤ t (followTip nextSup fuel u) := by
  induction fuel generalizing u with
  | zero => exact Nat.le_refl (t u)
  | succ k ih =>
    simp only [followTip]
    cases h : nextSup u with
    | none => exact Nat.le_refl (t u)
    | some v =>
      exact Nat.le_trans (Nat.le_of_lt (hStrictT u v h)) (ih v)

/-- Finite Convergence Theorem: on any slab with maximum causal epoch `tMax`,
    `followTip` converges to a terminal active tip (`nextSup tip = none`) in at most
    `tMax - t u` steps. -/
theorem followTip_converges_to_tip {V : Type} (t : V → Nat) (tMax : Nat)
    (nextSup : V → Option V)
    (hStrictT : ∀ u v, nextSup u = some v → t u < t v)
    (hBound : ∀ v, t v ≤ tMax)
    (fuel : Nat) (u : V) (hFuel : tMax - t u ≤ fuel) :
    nextSup (followTip nextSup fuel u) = none := by
  induction fuel generalizing u with
  | zero =>
    simp only [followTip]
    cases h : nextSup u with
    | none => rfl
    | some v =>
      have hlt := hStrictT u v h
      have hbv := hBound v
      omega
  | succ k ih =>
    simp only [followTip]
    cases h : nextSup u with
    | none => exact h
    | some v =>
      have hlt := hStrictT u v h
      have hbv := hBound v
      exact ih v (by omega)

/-- Append-only supersede extension: linking the old terminal tip `tip` to a fresh terminal
    node `newTip` strictly advances the active tip's causal epoch while keeping prior history. -/
theorem supersedes_append_tip_advances {V : Type} (t : V → Nat) (Sup : V → V → Prop)
    (hStrictT : ∀ a b, Sup a b → t a < t b)
    (u tip newTip : V)
    (hOldTip : ActiveTipOf Sup u tip)
    (hNewStep : t tip < t newTip)
    (hFresh : ∀ w, ¬ Sup newTip w)
    (hNeq : newTip ≠ tip) :
    let Sup' := fun a b => Sup a b ∨ (a = tip ∧ b = newTip)
    ActiveTipOf Sup' u newTip ∧ t u ≤ t tip ∧ t tip < t newTip := by
  intro Sup'
  have hReachOld : ReachStar Sup' u tip :=
    forwardCone_monotone_append (fun _ _ h => Or.inl h) hOldTip.1
  have hReachNew : ReachStar Sup' u newTip :=
    reachStar_trans hReachOld (ReachStar.step (Or.inr ⟨rfl, rfl⟩) (ReachStar.refl newTip))
  have hTermNew : IsTerminalTip Sup' newTip := by
    intro w hw
    rcases hw with h1 | ⟨heq, _⟩
    · exact hFresh w h1
    · exact hNeq heq
  have hTmono : ∀ {a b : V}, ReachStar Sup a b → t a ≤ t b := by
    intro a b hr
    induction hr with
    | refl _ => exact Nat.le_refl _
    | step hab _ ih => exact Nat.le_trans (Nat.le_of_lt (hStrictT _ _ hab)) ih
  exact ⟨⟨hReachNew, hTermNew⟩, hTmono hOldTip.1, hNewStep⟩

-- ============================================================
-- 4. Discrete Z_4 Gauge Holonomy & Topological Obstruction Law
-- ============================================================

theorem z4_add_comm (a b : Z4) : a + b = b + a := by revert a b; decide
theorem z4_add_assoc (a b c : Z4) : (a + b) + c = a + (b + c) := by revert a b c; decide
theorem z4_add_zero (a : Z4) : a + 0 = a := by revert a; decide
theorem z4_zero_add (a : Z4) : 0 + a = a := by revert a; decide
theorem z4_add_neg_self (a : Z4) : a + (-a) = 0 := by revert a; decide
theorem z4_sub_self (a : Z4) : a - a = 0 := by revert a; decide
theorem z4_sub_add_cancel (a b : Z4) : (a - b) + b = a := by revert a b; decide
theorem z4_sub_eq_add_neg (a b : Z4) : a - b = a + (-b) := by revert a b; decide
theorem z4_neg_sub (a b : Z4) : -(a - b) = b - a := by revert a b; decide
theorem z4_neg_add (a b : Z4) : -(a + b) = (-a) + (-b) := by revert a b; decide

/-- Exact match with `spec/OM4D01.md` §2.3 integer arithmetic `(4 - g) % 4` and `(a + b) % 4`. -/
theorem z4_neg_val (g : Z4) : (-g).val = (4 - g.val) % 4 := by revert g; decide
theorem z4_add_val (a b : Z4) : (a + b).val = (a.val + b.val) % 4 := by revert a b; decide

private theorem z4_telescope_step (g x y z : Z4) :
    (g + y - x) + (z - y) = g + (z - x) := by
  revert g x y z; decide

private theorem z4_bwd_transform (g x y : Z4) :
    -(g + y - x) = (-g) + x - y := by
  revert g x y; decide

private theorem z4_coboundary_add (a b c : Z4) :
    (b - a) + (c - b) = c - a := by
  revert a b c; decide

private theorem z4_flat_iff_coboundary (g u v : Z4) :
    v - u + g = 0 ↔ g = (-v) - (-u) := by
  revert g u v; decide

structure GaugeEdge (V : Type) where
  src   : V
  dst   : V
  rel   : RelType
  gauge : Z4
  deriving DecidableEq

inductive Dir where
  | fwd
  | bwd
  deriving DecidableEq

structure Step (V : Type) where
  edge : GaugeEdge V
  dir  : Dir
  deriving DecidableEq

def Step.start {V : Type} (s : Step V) : V :=
  match s.dir with
  | .fwd => s.edge.src
  | .bwd => s.edge.dst

def Step.finish {V : Type} (s : Step V) : V :=
  match s.dir with
  | .fwd => s.edge.dst
  | .bwd => s.edge.src

def Step.transport {V : Type} (s : Step V) : Z4 :=
  match s.dir with
  | .fwd => s.edge.gauge
  | .bwd => -s.edge.gauge

/-- Walk connectivity predicate: `w` is an oriented path from `u` to `v`.
    A closed `k`-cycle at `v₀` is `IsWalk v₀ v₀ w`. -/
def IsWalk {V : Type} : V → V → List (Step V) → Prop
  | u, v, [] => u = v
  | u, v, s :: rest => s.start = u ∧ IsWalk s.finish v rest

/-- Accumulated discrete `Z_4` holonomy along an oriented walk or closed cycle. -/
def walkHolonomy {V : Type} : List (Step V) → Z4
  | [] => 0
  | s :: rest => s.transport + walkHolonomy rest

/-- Vertex gauge transformation (perspective re-grading `φ : V → Z_4`):
    `g'(u -> v) = (g(u -> v) + φ(v) - φ(u)) mod 4`. -/
def gaugeTransformEdge {V : Type} (φ : V → Z4) (e : GaugeEdge V) : GaugeEdge V :=
  { e with gauge := e.gauge + φ e.dst - φ e.src }

def gaugeTransformStep {V : Type} (φ : V → Z4) (s : Step V) : Step V :=
  { s with edge := gaugeTransformEdge φ s.edge }

def gaugeTransformWalk {V : Type} (φ : V → Z4) (w : List (Step V)) : List (Step V) :=
  w.map (gaugeTransformStep φ)

theorem step_transport_transform {V : Type} (φ : V → Z4) (s : Step V) :
    (gaugeTransformStep φ s).transport = s.transport + φ s.finish - φ s.start := by
  cases s with
  | mk e d =>
    cases d with
    | fwd => rfl
    | bwd =>
      simp only [gaugeTransformStep, gaugeTransformEdge, Step.transport, Step.finish, Step.start]
      exact z4_bwd_transform e.gauge (φ e.src) (φ e.dst)

theorem isWalk_gaugeTransform {V : Type} (φ : V → Z4) {u v : V} (w : List (Step V))
    (hw : IsWalk u v w) :
    IsWalk u v (gaugeTransformWalk φ w) := by
  induction w generalizing u with
  | nil => exact hw
  | cons s rest ih =>
    rcases hw with ⟨hs, hrest⟩
    refine ⟨?_, ?_⟩
    · cases s with | mk e d => cases d <;> exact hs
    · have hfin : (gaugeTransformStep φ s).finish = s.finish := by
        cases s with | mk e d => cases d <;> rfl
      rw [hfin]
      exact ih hrest

/-- General Walk Telescope Law under arbitrary vertex gauge transformation `φ : V → Z_4`. -/
theorem walkHolonomy_gaugeTransform {V : Type} (φ : V → Z4) {u v : V} (w : List (Step V))
    (hw : IsWalk u v w) :
    walkHolonomy (gaugeTransformWalk φ w) = walkHolonomy w + φ v - φ u := by
  induction w generalizing u with
  | nil =>
    simp only [IsWalk] at hw
    subst hw
    simp only [gaugeTransformWalk, List.map_nil, walkHolonomy, z4_zero_add, z4_sub_self]
  | cons s rest ih =>
    rcases hw with ⟨hs, hrest⟩
    subst hs
    simp only [gaugeTransformWalk, List.map_cons, walkHolonomy]
    rw [step_transport_transform]
    change s.transport + φ s.finish - φ s.start + walkHolonomy (gaugeTransformWalk φ rest) = _
    rw [ih hrest]
    have hcalc : ∀ a b c d e : Z4,
        (a + c - b) + (d + e - c) = (a + d) + e - b := by
      intro a b c d e; revert a b c d e; decide
    exact hcalc s.transport (φ s.start) (φ s.finish) (walkHolonomy rest) (φ v)

/-- Gauge-Transform Invariance of Cycle Holonomy:
    re-grading vertex perspectives `φ : V → Z_4` preserves holonomy of EVERY closed `k`-cycle. -/
theorem cycle_holonomy_gauge_invariant {V : Type} (φ : V → Z4) {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) :
    walkHolonomy (gaugeTransformWalk φ w) = walkHolonomy w := by
  rw [walkHolonomy_gaugeTransform φ w hcyc]
  have hzero : ∀ a b : Z4, a + b - b = a := by intro a b; revert a b; decide
  exact hzero (walkHolonomy w) (φ v₀)

/-- Explicit triangle (3-cycle) and quad (4-cycle) gauge invariance specializations. -/
theorem triangle_holonomy_gauge_invariant {V : Type} (φ : V → Z4) {v₀ : V}
    (s₁ s₂ s₃ : Step V) (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃]) :
    walkHolonomy (gaugeTransformWalk φ [s₁, s₂, s₃]) = walkHolonomy [s₁, s₂, s₃] :=
  cycle_holonomy_gauge_invariant φ [s₁, s₂, s₃] hcyc

theorem quad_holonomy_gauge_invariant {V : Type} (φ : V → Z4) {v₀ : V}
    (s₁ s₂ s₃ s₄ : Step V) (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃, s₄]) :
    walkHolonomy (gaugeTransformWalk φ [s₁, s₂, s₃, s₄]) = walkHolonomy [s₁, s₂, s₃, s₄] :=
  cycle_holonomy_gauge_invariant φ [s₁, s₂, s₃, s₄] hcyc

/-- Exact coboundary consistency (`g(u -> v) = φ(v) - φ(u)` in `Z_4`). -/
def IsCoboundary {V : Type} (φ : V → Z4) (e : GaugeEdge V) : Prop :=
  e.gauge = φ e.dst - φ e.src

/-- Equivalent residual form (`g_dst - g_src + rel = 0` in `Z_4`). -/
def IsFlatResidual {V : Type} (g : V → Z4) (e : GaugeEdge V) : Prop :=
  g e.dst - g e.src + e.gauge = 0

theorem isFlatResidual_iff_coboundary {V : Type} (g : V → Z4) (e : GaugeEdge V) :
    IsFlatResidual g e ↔ IsCoboundary (fun v => -g v) e :=
  z4_flat_iff_coboundary e.gauge (g e.src) (g e.dst)

theorem step_transport_coboundary {V : Type} (φ : V → Z4) (s : Step V)
    (hc : IsCoboundary φ s.edge) :
    s.transport = φ s.finish - φ s.start := by
  cases s with
  | mk e d =>
    cases d with
    | fwd => exact hc
    | bwd =>
      simp only [Step.transport, Step.finish, Step.start]
      rw [hc]
      exact z4_neg_sub (φ e.dst) (φ e.src)

theorem coboundary_walk_holonomy {V : Type} (φ : V → Z4) {u v : V} (w : List (Step V))
    (hw : IsWalk u v w) (hCob : ∀ s ∈ w, IsCoboundary φ s.edge) :
    walkHolonomy w = φ v - φ u := by
  induction w generalizing u with
  | nil =>
    simp only [IsWalk] at hw
    subst hw
    simp only [walkHolonomy, z4_sub_self]
  | cons s rest ih =>
    rcases hw with ⟨hs, hrest⟩
    subst hs
    simp only [walkHolonomy]
    have hsCob : IsCoboundary φ s.edge := hCob s (List.Mem.head rest)
    have hrestCob : ∀ s' ∈ rest, IsCoboundary φ s'.edge :=
      fun s' hm => hCob s' (List.Mem.tail s hm)
    rw [step_transport_coboundary φ s hsCob, ih hrest hrestCob]
    exact z4_coboundary_add (φ s.start) (φ s.finish) (φ v)

/-- Coboundary Implies Trivial Holonomy on ALL Closed `k`-Cycles (`H = 0`). -/
theorem coboundary_cycle_holonomy_zero {V : Type} (φ : V → Z4) {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) (hCob : ∀ s ∈ w, IsCoboundary φ s.edge) :
    walkHolonomy w = 0 := by
  rw [coboundary_walk_holonomy φ w hcyc hCob, z4_sub_self]

/-- Flat-Residual (`g_dst - g_src + rel = 0`) Implies Trivial Holonomy on ALL Closed Cycles. -/
theorem flat_residual_cycle_holonomy_zero {V : Type} (g : V → Z4) {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) (hFlat : ∀ s ∈ w, IsFlatResidual g s.edge) :
    walkHolonomy w = 0 :=
  coboundary_cycle_holonomy_zero (fun v => -g v) w hcyc
    (fun s hm => (isFlatResidual_iff_coboundary g s.edge).mp (hFlat s hm))

/-- Explicit Triangle (`H_3 = 0`) and 4-Cycle (`H_4 = 0`) Coboundary & Flat-Residual Laws. -/
theorem coboundary_triangle_zero {V : Type} (φ : V → Z4) {v₀ : V} (s₁ s₂ s₃ : Step V)
    (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃])
    (hCob : ∀ s ∈ [s₁, s₂, s₃], IsCoboundary φ s.edge) :
    walkHolonomy [s₁, s₂, s₃] = 0 :=
  coboundary_cycle_holonomy_zero φ [s₁, s₂, s₃] hcyc hCob

theorem coboundary_4cycle_zero {V : Type} (φ : V → Z4) {v₀ : V} (s₁ s₂ s₃ s₄ : Step V)
    (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃, s₄])
    (hCob : ∀ s ∈ [s₁, s₂, s₃, s₄], IsCoboundary φ s.edge) :
    walkHolonomy [s₁, s₂, s₃, s₄] = 0 :=
  coboundary_cycle_holonomy_zero φ [s₁, s₂, s₃, s₄] hcyc hCob

theorem flat_residual_triangle_zero {V : Type} (g : V → Z4) {v₀ : V} (s₁ s₂ s₃ : Step V)
    (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃])
    (hFlat : ∀ s ∈ [s₁, s₂, s₃], IsFlatResidual g s.edge) :
    walkHolonomy [s₁, s₂, s₃] = 0 :=
  flat_residual_cycle_holonomy_zero g [s₁, s₂, s₃] hcyc hFlat

theorem flat_residual_4cycle_zero {V : Type} (g : V → Z4) {v₀ : V} (s₁ s₂ s₃ s₄ : Step V)
    (hcyc : IsWalk v₀ v₀ [s₁, s₂, s₃, s₄])
    (hFlat : ∀ s ∈ [s₁, s₂, s₃, s₄], IsFlatResidual g s.edge) :
    walkHolonomy [s₁, s₂, s₃, s₄] = 0 :=
  flat_residual_cycle_holonomy_zero g [s₁, s₂, s₃, s₄] hcyc hFlat

/-- Topological Obstruction Theorem:
    nonzero holonomy around any closed cycle proves NO globally consistent labeling exists. -/
theorem nonzero_holonomy_no_global_coboundary {V : Type} {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) (hNonzero : walkHolonomy w ≠ 0) :
    ¬ ∃ φ : V → Z4, ∀ s ∈ w, IsCoboundary φ s.edge := by
  intro ⟨φ, hCob⟩
  exact hNonzero (coboundary_cycle_holonomy_zero φ w hcyc hCob)

theorem nonzero_holonomy_no_flat_residual {V : Type} {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) (hNonzero : walkHolonomy w ≠ 0) :
    ¬ ∃ g : V → Z4, ∀ s ∈ w, IsFlatResidual g s.edge := by
  intro ⟨g, hFlat⟩
  exact hNonzero (flat_residual_cycle_holonomy_zero g w hcyc hFlat)

/-- Constructive Edge-Break Witness (zero `Classical.choice`):
    for EVERY candidate vertex assignment `φ : V → Z_4`, a nonzero-holonomy cycle
    MUST contain at least one concrete edge where `IsCoboundary φ` fails. -/
private theorem exists_broken_step_aux {V : Type} (φ : V → Z4) :
    ∀ (w : List (Step V)), (¬ ∀ s ∈ w, IsCoboundary φ s.edge) →
      ∃ s ∈ w, ¬ IsCoboundary φ s.edge
  | [], h => False.elim (h (fun _ hm => by cases hm))
  | s :: rest, h =>
    if hcs : s.edge.gauge = φ s.edge.dst - φ s.edge.src then
      have hrest : ¬ ∀ s' ∈ rest, IsCoboundary φ s'.edge := by
        intro hall
        apply h
        intro s' hm
        cases hm with
        | head _ => exact hcs
        | tail _ hm' => exact hall s' hm'
      let ⟨s', hm', hnb⟩ := exists_broken_step_aux φ rest hrest
      ⟨s', List.Mem.tail s hm', hnb⟩
    else
      ⟨s, List.Mem.head rest, hcs⟩

theorem nonzero_holonomy_forces_broken_edge {V : Type} {v₀ : V} (w : List (Step V))
    (hcyc : IsWalk v₀ v₀ w) (hNonzero : walkHolonomy w ≠ 0) :
    ∀ φ : V → Z4, ∃ s ∈ w, ¬ IsCoboundary φ s.edge := by
  intro φ
  apply exists_broken_step_aux φ w
  intro hall
  exact hNonzero (coboundary_cycle_holonomy_zero φ w hcyc hall)

/-- OM4D01 default-gauge tension corollaries:
    2-cycle (`supports` + `contradicts`), 3-cycle contradiction triangle,
    and 4-cycle `interferes-with` loop all produce nonzero holonomy. -/
theorem supports_contradicts_2cycle_nonzero {V : Type} (u v : V) :
    let e1 : GaugeEdge V := ⟨u, v, .supports, RelType.defaultGauge .supports⟩
    let e2 : GaugeEdge V := ⟨u, v, .contradicts, RelType.defaultGauge .contradicts⟩
    let loop : List (Step V) := [⟨e1, .fwd⟩, ⟨e2, .bwd⟩]
    IsWalk u u loop ∧ walkHolonomy loop = 2 ∧ walkHolonomy loop ≠ 0 := by
  refine ⟨⟨rfl, rfl, rfl⟩, ?_, ?_⟩
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide

theorem contradiction_triangle_nonzero {V : Type} (a b c : V) :
    let e1 : GaugeEdge V := ⟨a, b, .supports, RelType.defaultGauge .supports⟩
    let e2 : GaugeEdge V := ⟨b, c, .supports, RelType.defaultGauge .supports⟩
    let e3 : GaugeEdge V := ⟨c, a, .contradicts, RelType.defaultGauge .contradicts⟩
    let tri : List (Step V) := [⟨e1, .fwd⟩, ⟨e2, .fwd⟩, ⟨e3, .fwd⟩]
    IsWalk a a tri ∧ walkHolonomy tri = 2 ∧ walkHolonomy tri ≠ 0 := by
  refine ⟨⟨rfl, rfl, rfl, rfl⟩, ?_, ?_⟩
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide

theorem interference_4cycle_nonzero {V : Type} (a b c d : V) :
    let e1 : GaugeEdge V := ⟨a, b, .dependsOn, RelType.defaultGauge .dependsOn⟩
    let e2 : GaugeEdge V := ⟨b, c, .proves, RelType.defaultGauge .proves⟩
    let e3 : GaugeEdge V := ⟨c, d, .supports, RelType.defaultGauge .supports⟩
    let e4 : GaugeEdge V := ⟨d, a, .interferesWith, RelType.defaultGauge .interferesWith⟩
    let quad : List (Step V) := [⟨e1, .fwd⟩, ⟨e2, .fwd⟩, ⟨e3, .fwd⟩, ⟨e4, .fwd⟩]
    IsWalk a a quad ∧ walkHolonomy quad = 1 ∧ walkHolonomy quad ≠ 0 := by
  refine ⟨⟨rfl, rfl, rfl, rfl, rfl⟩, ?_, ?_⟩
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide
  · simp only [walkHolonomy, Step.transport, RelType.defaultGauge]; decide

-- ============================================================
-- 5. Castagnoli CRC-32C Tamper Detection & OM4D01 Slab Framing
-- ============================================================

def crc32cPoly : BitVec 32 := 0x82F63B78#32

def crcBitStep (c : BitVec 32) : BitVec 32 :=
  if c.getLsbD 0 then (c >>> 1) ^^^ crc32cPoly else c >>> 1

def crcByteStep (c : BitVec 32) (b : BitVec 8) : BitVec 32 :=
  let c0 := c ^^^ (BitVec.zeroExtend 32 b)
  let c1 := crcBitStep c0
  let c2 := crcBitStep c1
  let c3 := crcBitStep c2
  let c4 := crcBitStep c3
  let c5 := crcBitStep c4
  let c6 := crcBitStep c5
  let c7 := crcBitStep c6
  crcBitStep c7

def crcFeed (c : BitVec 32) : List (BitVec 8) → BitVec 32
  | [] => c
  | b :: bs => crcFeed (crcByteStep c b) bs

def crc32c (bs : List (BitVec 8)) : BitVec 32 :=
  (crcFeed 0xFFFFFFFF#32 bs) ^^^ 0xFFFFFFFF#32

/-- Exact Castagnoli standard check value: `crc32c("123456789") = 0xE3069283`. -/
theorem crc32c_check_123456789 :
    crc32c [49#8, 50#8, 51#8, 52#8, 53#8, 54#8, 55#8, 56#8, 57#8] = 0xE3069283#32 := by
  decide +kernel

theorem crcBitStep_injective (a b : BitVec 32) (h : crcBitStep a = crcBitStep b) : a = b := by
  have hbit31 : (crcBitStep a).getLsbD 31 = (crcBitStep b).getLsbD 31 :=
    congrArg (·.getLsbD 31) h
  unfold crcBitStep at h hbit31
  have h0 : a.getLsbD 0 = b.getLsbD 0 := by
    cases ha : a.getLsbD 0 <;> cases hb : b.getLsbD 0
    · rfl
    · rw [ha, hb] at hbit31
      simp [crc32cPoly] at hbit31
    · rw [ha, hb] at hbit31
      simp [crc32cPoly] at hbit31
    · rfl
  have hshift : a >>> 1 = b >>> 1 := by
    cases hb : b.getLsbD 0
    · rw [hb] at h0
      simp only [h0, hb, Bool.false_eq_true, ↓reduceIte] at h
      exact h
    · rw [hb] at h0
      simp only [h0, hb, ↓reduceIte] at h
      have hx := congrArg (· ^^^ crc32cPoly) h
      simpa [BitVec.xor_assoc, BitVec.xor_self, BitVec.xor_zero] using hx
  apply BitVec.eq_of_getLsbD_eq
  intro i _
  cases i with
  | zero => exact h0
  | succ k =>
    have hsi := congrArg (fun x : BitVec 32 => x.getLsbD k) hshift
    simp only [BitVec.getLsbD_ushiftRight] at hsi
    have hcomm : 1 + k = k + 1 := Nat.add_comm 1 k
    rw [hcomm] at hsi
    exact hsi

theorem crcByteStep_injective_state (s₁ s₂ : BitVec 32) (b : BitVec 8)
    (h : crcByteStep s₁ b = crcByteStep s₂ b) : s₁ = s₂ := by
  unfold crcByteStep at h
  have h0 := crcBitStep_injective _ _ (crcBitStep_injective _ _ (crcBitStep_injective _ _
    (crcBitStep_injective _ _ (crcBitStep_injective _ _ (crcBitStep_injective _ _
    (crcBitStep_injective _ _ (crcBitStep_injective _ _ h)))))))
  have hx := congrArg (· ^^^ BitVec.zeroExtend 32 b) h0
  simpa [BitVec.xor_assoc, BitVec.xor_self, BitVec.xor_zero] using hx

theorem crcByteStep_injective_byte (s : BitVec 32) (b₁ b₂ : BitVec 8)
    (h : crcByteStep s b₁ = crcByteStep s b₂) : b₁ = b₂ := by
  unfold crcByteStep at h
  have h0 := crcBitStep_injective _ _ (crcBitStep_injective _ _ (crcBitStep_injective _ _
    (crcBitStep_injective _ _ (crcBitStep_injective _ _ (crcBitStep_injective _ _
    (crcBitStep_injective _ _ (crcBitStep_injective _ _ h)))))))
  have hx := congrArg (s ^^^ ·) h0
  have hz : BitVec.zeroExtend 32 b₁ = BitVec.zeroExtend 32 b₂ := by
    simpa [BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor] using hx
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  have hi' := congrArg (fun x : BitVec 32 => x.getLsbD i) hz
  have hi32 : i < 32 := by omega
  simpa [hi32] using hi'

theorem crcFeed_injective_state (s₁ s₂ : BitVec 32) (bs : List (BitVec 8))
    (h : crcFeed s₁ bs = crcFeed s₂ bs) : s₁ = s₂ := by
  induction bs generalizing s₁ s₂ with
  | nil => exact h
  | cons b rest ih => exact crcByteStep_injective_state s₁ s₂ b (ih _ _ h)

theorem crcFeed_append (s : BitVec 32) (xs ys : List (BitVec 8)) :
    crcFeed s (xs ++ ys) = crcFeed (crcFeed s xs) ys := by
  induction xs generalizing s with
  | nil => rfl
  | cons x rest ih => exact ih (crcByteStep s x)

/-- Universal Single-Byte Tamper Detection across arbitrary-length OM4D01 byte streams:
    mutating any single byte at any offset strictly changes the Castagnoli CRC-32C digest. -/
theorem crc32c_single_byte_tamper_detected (pref suff : List (BitVec 8)) (b₁ b₂ : BitVec 8)
    (hne : b₁ ≠ b₂) :
    crc32c (pref ++ b₁ :: suff) ≠ crc32c (pref ++ b₂ :: suff) := by
  intro heq
  unfold crc32c at heq
  have hx := congrArg (· ^^^ 0xFFFFFFFF#32) heq
  have hfeed : crcFeed 0xFFFFFFFF#32 (pref ++ b₁ :: suff) =
      crcFeed 0xFFFFFFFF#32 (pref ++ b₂ :: suff) := by
    simpa [BitVec.xor_assoc, BitVec.xor_self, BitVec.xor_zero] using hx
  rw [crcFeed_append, crcFeed_append] at hfeed
  simp only [crcFeed] at hfeed
  have hstep := crcFeed_injective_state _ _ suff hfeed
  exact hne (crcByteStep_injective_byte _ b₁ b₂ hstep)

/-- Universal Single-Bit Flip Detection: XORing any single bit mask `1 <<< k` (`k < 8`)
    into any byte of any slab strictly changes its CRC-32C digest. -/
theorem crc32c_single_bit_flip_detected (pref suff : List (BitVec 8)) (b : BitVec 8)
    (k : Nat) (hk : k < 8) :
    crc32c (pref ++ (b ^^^ (1#8 <<< k)) :: suff) ≠ crc32c (pref ++ b :: suff) := by
  apply crc32c_single_byte_tamper_detected
  intro heq
  have hbit := congrArg (fun x : BitVec 8 => x.getLsbD k) heq
  have hmask : (1#8 <<< k).getLsbD k = true := by
    have : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
    rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide
  simp only [BitVec.getLsbD_xor, hmask] at hbit
  cases hb : b.getLsbD k <;> simp [hb] at hbit

/-- OM4D01 binary slab section offsets (`spec/OM4D01.md` §3):
    Header `[0, 64)`, Nodes `[64, 64+64*N)`, Edges `[64+64*N, 64+64*N+48*E)`, Strings `[..., +S)`. -/
def headerBytes : Nat := 64
def nodeRecBytes : Nat := 64
def edgeRecBytes : Nat := 48

def edgesOff (N : Nat) : Nat := headerBytes + nodeRecBytes * N
def strOff (N E : Nat) : Nat := edgesOff N + edgeRecBytes * E
def totalSlabSize (N E S : Nat) : Nat := strOff N E + S

theorem slab_layout_ordered (N E S : Nat) :
    headerBytes ≤ edgesOff N ∧ edgesOff N ≤ strOff N E ∧ strOff N E ≤ totalSlabSize N E S := by
  simp only [headerBytes, nodeRecBytes, edgeRecBytes, edgesOff, strOff, totalSlabSize]
  omega

theorem node_records_disjoint (N i j : Nat) (hi : i < N) (hj : j < N) (hne : i ≠ j) :
    headerBytes + nodeRecBytes * (i + 1) ≤ edgesOff N ∧
    headerBytes + nodeRecBytes * (j + 1) ≤ edgesOff N ∧
    (headerBytes + nodeRecBytes * (i + 1) ≤ headerBytes + nodeRecBytes * j ∨
     headerBytes + nodeRecBytes * (j + 1) ≤ headerBytes + nodeRecBytes * i) := by
  simp only [headerBytes, nodeRecBytes, edgesOff]
  omega

theorem edge_records_disjoint (N E i j : Nat) (hi : i < E) (hj : j < E) (hne : i ≠ j) :
    edgesOff N + edgeRecBytes * (i + 1) ≤ strOff N E ∧
    edgesOff N + edgeRecBytes * (j + 1) ≤ strOff N E ∧
    (edgesOff N + edgeRecBytes * (i + 1) ≤ edgesOff N + edgeRecBytes * j ∨
     edgesOff N + edgeRecBytes * (j + 1) ≤ edgesOff N + edgeRecBytes * i) := by
  simp only [headerBytes, nodeRecBytes, edgeRecBytes, edgesOff, strOff]
  omega

-- ============================================================
-- 6. Broken-Model Negative Controls (7 explicit `neg_ctrl_*`)
-- ============================================================

/-- Negative Control 1: Dropping strict `t_src < t_dst` admits a backward causal 2-cycle. -/
theorem neg_ctrl_dropped_lightcone_allows_cycle :
    let pos : Fin 2 → Coord4D
      | 0 => ⟨0, 0, 0, 1⟩
      | 1 => ⟨0, 0, 0, 2⟩
    let brokenR : Fin 2 → Fin 2 → Prop := fun u v =>
      (u = 0 ∧ v = 1) ∨ (u = 1 ∧ v = 0)
    (pos 1).t > (pos 0).t ∧ ReachPlus brokenR 0 0 := by
  refine ⟨by decide, ReachPlus.step (Or.inl ⟨rfl, rfl⟩) (ReachPlus.single (Or.inr ⟨rfl, rfl⟩))⟩

/-- Negative Control 2: Enforcing `t_src <= t_dst` WITHOUT same-epoch DAG acyclicity
    admits a directed 2-cycle at equal epoch `t = 5` (validating OM4D01's DAG gate on `proves`). -/
theorem neg_ctrl_same_epoch_cycle_without_dag :
    let pos : Fin 2 → Coord4D
      | 0 => ⟨0, 0, 0, 5⟩
      | 1 => ⟨10, 0, 0, 5⟩
    let brokenSameEpochR : Fin 2 → Fin 2 → Prop := fun u v =>
      (u = 0 ∧ v = 1) ∨ (u = 1 ∧ v = 0)
    (∀ u v, brokenSameEpochR u v → CausalLightcone C_CONE (pos u) (pos v)) ∧
    ReachPlus brokenSameEpochR 0 0 := by
  refine ⟨?_, ReachPlus.step (Or.inl ⟨rfl, rfl⟩) (ReachPlus.single (Or.inr ⟨rfl, rfl⟩))⟩
  intro u v huv
  rcases huv with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · exact ⟨Nat.le_refl 5, fun hlt => False.elim (Nat.lt_irrefl 5 hlt)⟩
  · exact ⟨Nat.le_refl 5, fun hlt => False.elim (Nat.lt_irrefl 5 hlt)⟩

/-- Negative Control 3: A forward-in-time edge (`dt = 1`) with spatial jump `d3 = 8193`
    satisfies `t_src < t_dst` yet violates `StrictLightcone C_CONE` (`C_CONE = 8192`). -/
theorem neg_ctrl_superluminal_cone_violation :
    let u : Coord4D := ⟨0, 0, 0, 1⟩
    let v : Coord4D := ⟨8193, 0, 0, 2⟩
    u.t < v.t ∧ ¬ StrictLightcone C_CONE u v := by
  refine ⟨by decide, ?_⟩
  intro ⟨_, hd⟩
  have hval : d3 ⟨0, 0, 0, 1⟩ ⟨8193, 0, 0, 2⟩ = 8193 := by decide
  rw [hval] at hd
  simp [C_CONE] at hd

/-- Negative Control 4: Dropping `outdeg_supersedes <= 1` breaks unique active terminal tip
    (forked supersede chain yields two distinct active terminal tips `1 ≠ 2`). -/
theorem neg_ctrl_forked_supersedes_breaks_unique_tip :
    let brokenSup : Fin 3 → Fin 3 → Prop := fun u v =>
      (u = 0 ∧ v = 1) ∨ (u = 0 ∧ v = 2)
    ActiveTipOf brokenSup 0 1 ∧ ActiveTipOf brokenSup 0 2 ∧ ((1 : Fin 3) ≠ 2) := by
  refine ⟨⟨ReachStar.step (Or.inl ⟨rfl, rfl⟩) (ReachStar.refl 1), ?_⟩,
          ⟨ReachStar.step (Or.inr ⟨rfl, rfl⟩) (ReachStar.refl 2), ?_⟩,
          by decide⟩
  · intro w hw
    rcases hw with ⟨h, _⟩ | ⟨h, _⟩ <;> cases h
  · intro w hw
    rcases hw with ⟨h, _⟩ | ⟨h, _⟩ <;> cases h

/-- Negative Control 5: Nonzero holonomy (`H_3 = 2`) on a concrete 3-node contradiction triangle
    refutes global consistency (`¬ ∃ φ : Fin 3 → Z_4, ∀ s ∈ tri, IsCoboundary φ s.edge`). -/
theorem neg_ctrl_nonzero_holonomy_refutes_global_labeling :
    let e01 : GaugeEdge (Fin 3) := ⟨0, 1, .supports, 0⟩
    let e12 : GaugeEdge (Fin 3) := ⟨1, 2, .supports, 0⟩
    let e20 : GaugeEdge (Fin 3) := ⟨2, 0, .contradicts, 2⟩
    let tri : List (Step (Fin 3)) := [⟨e01, .fwd⟩, ⟨e12, .fwd⟩, ⟨e20, .fwd⟩]
    walkHolonomy tri = 2 ∧
    ¬ ∃ φ : Fin 3 → Z4, ∀ s ∈ tri, IsCoboundary φ s.edge := by
  refine ⟨by decide, ?_⟩
  exact nonzero_holonomy_no_global_coboundary _ ⟨rfl, rfl, rfl, rfl⟩ (by decide)

/-- Negative Control 6: Nonzero holonomy (`H_4 = 1`) on a 4-cycle containing an
    `interferes-with` edge refutes any flat residual assignment `g_dst - g_src + rel = 0`. -/
theorem neg_ctrl_nonzero_4cycle_interference_refutes_labeling :
    let e01 : GaugeEdge (Fin 4) := ⟨0, 1, .dependsOn, 0⟩
    let e12 : GaugeEdge (Fin 4) := ⟨1, 2, .proves, 0⟩
    let e23 : GaugeEdge (Fin 4) := ⟨2, 3, .supports, 0⟩
    let e30 : GaugeEdge (Fin 4) := ⟨3, 0, .interferesWith, 1⟩
    let quad : List (Step (Fin 4)) := [⟨e01, .fwd⟩, ⟨e12, .fwd⟩, ⟨e23, .fwd⟩, ⟨e30, .fwd⟩]
    walkHolonomy quad = 1 ∧
    ¬ ∃ g : Fin 4 → Z4, ∀ s ∈ quad, IsFlatResidual g s.edge := by
  refine ⟨by decide, ?_⟩
  exact nonzero_holonomy_no_flat_residual _ ⟨rfl, rfl, rfl, rfl, rfl⟩ (by decide)

/-- Negative Control 7: Flipping 1 bit in the OM4D01 magic header (`"OM4D01\0\0"`,
    byte 0 `'O' (0x4F) -> 'N' (0x4E)`) strictly changes its Castagnoli CRC-32C digest. -/
theorem neg_ctrl_crc32c_single_bit_flip_detected :
    let cleanMagic   : List (BitVec 8) := [0x4F#8, 0x4D#8, 0x34#8, 0x44#8, 0x30#8, 0x31#8, 0x00#8, 0x00#8]
    let flippedMagic : List (BitVec 8) := [0x4E#8, 0x4D#8, 0x34#8, 0x44#8, 0x30#8, 0x31#8, 0x00#8, 0x00#8]
    crc32c flippedMagic ≠ crc32c cleanMagic := by
  have h := crc32c_single_bit_flip_detected [] [0x4D#8, 0x34#8, 0x44#8, 0x30#8, 0x31#8, 0x00#8, 0x00#8] 0x4F#8 0 (by omega)
  exact h

-- ============================================================
-- 7. OM4D02 Epistemic Non-Promotion, Hyperedge & Holonomy Separation Laws
-- ============================================================

inductive EpistemicState where
  | formallyProved
  | measured
  | inferred
  | hypothesized
  | contradicted
  | untested
  deriving DecidableEq

def EpistemicState.toCode : EpistemicState → Nat
  | .formallyProved => 1
  | .measured       => 2
  | .inferred       => 3
  | .hypothesized   => 4
  | .contradicted   => 5
  | .untested       => 6

theorem epistemicState_toCode_injective (a b : EpistemicState) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [EpistemicState.toCode] at h ⊢

inductive Disposition where
  | active
  | conditional
  | investigationCandidate
  | quarantined
  | superseded
  | rejectedArchive
  | supported
  | contradicted
  | inconclusive
  | unresolved
  deriving DecidableEq

def Disposition.toCode : Disposition → Nat
  | .active                 => 1
  | .conditional            => 2
  | .investigationCandidate => 3
  | .quarantined            => 4
  | .superseded             => 5
  | .rejectedArchive        => 6
  | .supported              => 7
  | .contradicted           => 8
  | .inconclusive           => 9
  | .unresolved             => 10

theorem disposition_toCode_injective (a b : Disposition) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [Disposition.toCode] at h ⊢

inductive ClaimDisposition where
  | unspecified
  | supported
  | contradicted
  | inconclusive
  | unresolved
  deriving DecidableEq

def ClaimDisposition.toCode : ClaimDisposition → Nat
  | .unspecified  => 0
  | .supported    => 1
  | .contradicted => 2
  | .inconclusive => 3
  | .unresolved   => 4

theorem claimDisposition_toCode_injective (a b : ClaimDisposition) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [ClaimDisposition.toCode] at h ⊢

inductive CompClass where
  | unknown
  | essential
  | redundant
  | identity
  | dormant
  | conditional
  | cooperative
  | interfering
  | reconstructible
  deriving DecidableEq

def CompClass.toCode : CompClass → Nat
  | .unknown         => 0
  | .essential       => 1
  | .redundant       => 2
  | .identity        => 3
  | .dormant         => 4
  | .conditional     => 5
  | .cooperative     => 6
  | .interfering     => 7
  | .reconstructible => 8

theorem compClass_toCode_injective (a b : CompClass) (h : a.toCode = b.toCode) : a = b := by
  cases a <;> cases b <;> simp [CompClass.toCode] at h ⊢

/-- Exact formalization of the OM4D02 fail-closed epistemic non-promotion contract (`spec/OM4D02.md` §3.2). -/
def ValidEpistemic (ep : EpistemicState) (disp : Disposition) (cdisp : ClaimDisposition) (z : Int) : Prop :=
  match ep with
  | .formallyProved => z = 3 ∧ disp ≠ .rejectedArchive ∧ disp ≠ .contradicted ∧ cdisp ≠ .contradicted
  | .measured       => 1 ≤ z ∧ z ≤ 2
  | .inferred       => 1 ≤ z ∧ z ≤ 2
  | .hypothesized   => z = 0 ∧ disp ≠ .supported ∧ cdisp ≠ .supported
  | .contradicted   => 2 ≤ z ∧ z ≤ 3
  | .untested       => z = 0 ∧ disp ≠ .supported ∧ cdisp ≠ .supported

/-- Orthogonality: a `MEASURED` claim (`z = 2`) independently admits all 4 claim dispositions. -/
theorem epistemic_orthogonal_to_claim_disposition (cd : ClaimDisposition) :
    ValidEpistemic .measured .active cd 2 := by
  simp [ValidEpistemic]

/-- Non-Promotion Law 1: `z = 2` (measured) can NEVER promote to `FORMALLY_PROVED`. -/
theorem measured_cannot_promote_to_proved (disp : Disposition) (cd : ClaimDisposition) :
    ¬ ValidEpistemic .formallyProved disp cd 2 := by
  intro ⟨hz, _⟩
  omega

/-- Non-Promotion Law 2: `UNTESTED` can NEVER carry `SUPPORTED` disposition. -/
theorem untested_cannot_be_supported (z : Int) (cd : ClaimDisposition) :
    ¬ ValidEpistemic .untested .supported cd z := by
  intro ⟨_, hns, _⟩
  exact hns rfl

/-- Non-Promotion Law 3: `HYPOTHESIZED` can NEVER carry `SUPPORTED` claim disposition. -/
theorem hypothesized_cannot_be_supported (disp : Disposition) (z : Int) :
    ¬ ValidEpistemic .hypothesized disp .supported z := by
  intro ⟨_, _, hns⟩
  exact hns rfl

/-- Valid `OM4D02` hyperedge (`|S| >= 3`, `<= 64`, pairwise distinct members). -/
def ValidHyperedge {V : Type} (members : List V) : Prop :=
  3 ≤ members.length ∧ members.length ≤ 64 ∧ members.Nodup

theorem hyperedge_arity_ge_three {V : Type} (members : List V) (h : ValidHyperedge members) :
    3 ≤ members.length :=
  h.1

/-- Higher-Order Mobius Non-Collapsibility Theorem:
    the 3-way AND interaction `f(a,b,c) = 1 iff a ∧ b ∧ c` has identically ZERO
    1-way and pairwise Mobius interactions (`I_0 = I_1 = I_2 = I_01 = I_02 = I_12 = 0`),
    yet nonzero 3-way Mobius interaction `I_012 = 1 ≠ 0`, proving higher-order
    `|S| >= 3` hyperedges cannot be faithfully collapsed into pairwise edges. -/
def tripleAnd (a b c : Bool) : Int :=
  if a && b && c then 1 else 0

def mobiusPair01 (f : Bool → Bool → Bool → Int) : Int :=
  f true true false - f true false false - f false true false + f false false false

def mobiusPair02 (f : Bool → Bool → Bool → Int) : Int :=
  f true false true - f true false false - f false false true + f false false false

def mobiusPair12 (f : Bool → Bool → Bool → Int) : Int :=
  f false true true - f false true false - f false false true + f false false false

def mobiusTriple012 (f : Bool → Bool → Bool → Int) : Int :=
  f true true true
  - f true true false - f true false true - f false true true
  + f true false false + f false true false + f false false true
  - f false false false

theorem mobius_triple_non_collapsible :
    mobiusPair01 tripleAnd = 0 ∧
    mobiusPair02 tripleAnd = 0 ∧
    mobiusPair12 tripleAnd = 0 ∧
    mobiusTriple012 tripleAnd = 1 ∧
    mobiusTriple012 tripleAnd ≠ 0 := by
  decide

/-- Holonomy classification separates `Z_4` loop holonomy from explicit claim-level contradictions. -/
inductive HolonomyTag where
  | flatZero
  | investigationCandidate
  deriving DecidableEq

def classifyCycleHolonomy {V : Type} (w : List (Step V)) : HolonomyTag :=
  if walkHolonomy w = 0 then .flatZero else .investigationCandidate

theorem nonzero_holonomy_tagged_investigation_candidate {V : Type} (w : List (Step V))
    (hne : walkHolonomy w ≠ 0) :
    classifyCycleHolonomy w = .investigationCandidate := by
  simp [classifyCycleHolonomy, hne]

/-- OM4D02 binary slab section offsets (`spec/OM4D02.md` §4):
    Header `[0, 96)`, Nodes `[96, +80*N)`, Edges `[..., +64*E)`,
    Hyperedges `[..., +64*H)`, HeMembers `[..., +4*M)`, Strings `[..., +S)`. -/
def header2Bytes : Nat := 96
def node2RecBytes : Nat := 80
def edge2RecBytes : Nat := 64
def heRecBytes : Nat := 64

def edges2Off (N : Nat) : Nat := header2Bytes + node2RecBytes * N
def hyperedgesOff (N E : Nat) : Nat := edges2Off N + edge2RecBytes * E
def heMembersOff (N E H : Nat) : Nat := hyperedgesOff N E + heRecBytes * H
def str2Off (N E H M : Nat) : Nat := heMembersOff N E H + 4 * M
def totalSlab2Size (N E H M S : Nat) : Nat := str2Off N E H M + S

theorem slab2_layout_ordered (N E H M S : Nat) :
    header2Bytes ≤ edges2Off N ∧
    edges2Off N ≤ hyperedgesOff N E ∧
    hyperedgesOff N E ≤ heMembersOff N E H ∧
    heMembersOff N E H ≤ str2Off N E H M ∧
    str2Off N E H M ≤ totalSlab2Size N E H M S := by
  simp only [header2Bytes, node2RecBytes, edge2RecBytes, heRecBytes,
             edges2Off, hyperedgesOff, heMembersOff, str2Off, totalSlab2Size]
  omega

theorem he_records_disjoint (N E H i j : Nat) (hi : i < H) (hj : j < H) (hne : i ≠ j) :
    hyperedgesOff N E + heRecBytes * (i + 1) ≤ heMembersOff N E H ∧
    hyperedgesOff N E + heRecBytes * (j + 1) ≤ heMembersOff N E H ∧
    (hyperedgesOff N E + heRecBytes * (i + 1) ≤ hyperedgesOff N E + heRecBytes * j ∨
     hyperedgesOff N E + heRecBytes * (j + 1) ≤ hyperedgesOff N E + heRecBytes * i) := by
  simp only [header2Bytes, node2RecBytes, edge2RecBytes, heRecBytes,
             edges2Off, hyperedgesOff, heMembersOff]
  omega

/-- Negative Control 8 (OM4D02): Attempting to promote `z=2` (`MEASURED`) to `FORMALLY_PROVED`
    or `UNTESTED` to `SUPPORTED` is refused fail-closed. -/
theorem neg_ctrl_om4d02_epistemic_promotion_refused :
    ¬ ValidEpistemic .formallyProved .active .unspecified 2 ∧
    ¬ ValidEpistemic .untested .supported .supported 0 :=
  ⟨measured_cannot_promote_to_proved .active .unspecified,
   untested_cannot_be_supported 0 .supported⟩

/-- Negative Control 9 (OM4D02): Collapsing a hyperedge down to a pairwise 2-element list
    violates `ValidHyperedge` (`|S| >= 3`). -/
theorem neg_ctrl_om4d02_pairwise_hyperedge_refused :
    ¬ ValidHyperedge ([0, 1] : List (Fin 3)) := by
  intro ⟨hlen, _⟩
  simp at hlen

/-- Negative Control 10 (OM4D02): A closed 3-cycle with `supersedes` (`gauge=1`) and two
    `supports` (`gauge=0`) has nonzero holonomy `H = 1 ≠ 0` yet contains ZERO `contradicts`
    edges, refuting automatic promotion of nonzero holonomy to validated contradiction. -/
theorem neg_ctrl_om4d02_holonomy_not_auto_contradiction :
    let e01 : GaugeEdge (Fin 3) := ⟨0, 1, .supersedes, 1⟩
    let e12 : GaugeEdge (Fin 3) := ⟨1, 2, .supports, 0⟩
    let e20 : GaugeEdge (Fin 3) := ⟨2, 0, .supports, 0⟩
    let tri : List (Step (Fin 3)) := [⟨e01, .fwd⟩, ⟨e12, .fwd⟩, ⟨e20, .fwd⟩]
    IsWalk (0 : Fin 3) 0 tri ∧
    walkHolonomy tri = 1 ∧
    classifyCycleHolonomy tri = .investigationCandidate ∧
    (∀ s ∈ tri, s.edge.rel ≠ .contradicts) := by
  refine ⟨⟨rfl, rfl, rfl, rfl⟩, by decide, by decide, ?_⟩
  intro s hs
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hs
  rcases hs with rfl | rfl | rfl <;> decide

/-- Negative Control 11 (OM4D02): Flipping 1 bit in the OM4D02 magic header (`"OM4D02\0\0"`,
    byte 5 `'2' (0x32) -> '3' (0x33)`) strictly changes its Castagnoli CRC-32C digest. -/
theorem neg_ctrl_om4d02_magic_bit_flip :
    let cleanMagic   : List (BitVec 8) := [0x4F#8, 0x4D#8, 0x34#8, 0x44#8, 0x30#8, 0x32#8, 0x00#8, 0x00#8]
    let flippedMagic : List (BitVec 8) := [0x4F#8, 0x4D#8, 0x34#8, 0x44#8, 0x30#8, 0x33#8, 0x00#8, 0x00#8]
    crc32c flippedMagic ≠ crc32c cleanMagic := by
  have h := crc32c_single_bit_flip_detected
    [0x4F#8, 0x4D#8, 0x34#8, 0x44#8, 0x30#8] [0x00#8, 0x00#8] 0x32#8 0 (by omega)
  exact h

-- ============================================================
-- 8. Axiom Audit Gate (Standard Core Axioms Only)
-- ============================================================

#print axioms nodeKind_toCode_injective
#print axioms relType_toCode_injective
#print axioms d3_self
#print axioms d3_symm
#print axioms d3_triangle
#print axioms strictLightcone_irrefl
#print axioms strictLightcone_trans
#print axioms strictLightcone_asym
#print axioms strict_lightcone_acyclic
#print axioms strict_t_acyclic
#print axioms hybrid_causal_acyclic
#print axioms hybrid_causal_t_monotone
#print axioms backward_causal_wf
#print axioms hybrid_backward_causal_wf
#print axioms forwardCone_trans
#print axioms forwardCone_monotone_append
#print axioms append_preserves_prefix
#print axioms supersedes_unique_active_tip
#print axioms followTip_reaches
#print axioms followTip_t_monotone
#print axioms followTip_converges_to_tip
#print axioms supersedes_append_tip_advances
#print axioms z4_neg_val
#print axioms z4_add_val
#print axioms walkHolonomy_gaugeTransform
#print axioms cycle_holonomy_gauge_invariant
#print axioms triangle_holonomy_gauge_invariant
#print axioms quad_holonomy_gauge_invariant
#print axioms coboundary_cycle_holonomy_zero
#print axioms flat_residual_cycle_holonomy_zero
#print axioms coboundary_triangle_zero
#print axioms coboundary_4cycle_zero
#print axioms nonzero_holonomy_no_global_coboundary
#print axioms nonzero_holonomy_no_flat_residual
#print axioms nonzero_holonomy_forces_broken_edge
#print axioms supports_contradicts_2cycle_nonzero
#print axioms contradiction_triangle_nonzero
#print axioms interference_4cycle_nonzero
#print axioms crc32c_check_123456789
#print axioms crc32c_single_byte_tamper_detected
#print axioms crc32c_single_bit_flip_detected
#print axioms slab_layout_ordered
#print axioms node_records_disjoint
#print axioms edge_records_disjoint
#print axioms neg_ctrl_dropped_lightcone_allows_cycle
#print axioms neg_ctrl_same_epoch_cycle_without_dag
#print axioms neg_ctrl_superluminal_cone_violation
#print axioms neg_ctrl_forked_supersedes_breaks_unique_tip
#print axioms neg_ctrl_nonzero_holonomy_refutes_global_labeling
#print axioms neg_ctrl_nonzero_4cycle_interference_refutes_labeling
#print axioms neg_ctrl_crc32c_single_bit_flip_detected
#print axioms epistemicState_toCode_injective
#print axioms disposition_toCode_injective
#print axioms claimDisposition_toCode_injective
#print axioms compClass_toCode_injective
#print axioms epistemic_orthogonal_to_claim_disposition
#print axioms measured_cannot_promote_to_proved
#print axioms untested_cannot_be_supported
#print axioms hypothesized_cannot_be_supported
#print axioms hyperedge_arity_ge_three
#print axioms mobius_triple_non_collapsible
#print axioms nonzero_holonomy_tagged_investigation_candidate
#print axioms slab2_layout_ordered
#print axioms he_records_disjoint
#print axioms neg_ctrl_om4d02_epistemic_promotion_refused
#print axioms neg_ctrl_om4d02_pairwise_hyperedge_refused
#print axioms neg_ctrl_om4d02_holonomy_not_auto_contradiction
#print axioms neg_ctrl_om4d02_magic_bit_flip

end Mind4DLaw
