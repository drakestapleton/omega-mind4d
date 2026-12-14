-- DOI here is the positive record suffix of a fixed Zenodo version DOI.
-- The input is a decoded record list. This model starts after parsing.
namespace PublicationJoin

structure Row where
  doi : Nat
  printed : Nat
  capsule : Nat

def find (key : Nat) (rs : List Row) := rs.find? (fun r => r.doi == key)
def attached (nodes : Nat → Bool) (r : Row) := nodes r.doi
def linked (nodes edges : Nat → Bool) (r : Row) := nodes r.doi && edges r.doi

theorem hit (key : Nat) (r : Row) (rs : List Row) (h : r.doi = key) :
    find key (r :: rs) = some r := by simp [find, h]

theorem skip (key : Nat) (r : Row) (rs : List Row) (h : r.doi ≠ key) :
    find key (r :: rs) = find key rs := by simp [find, h]

theorem result_doi (key : Nat) (r : Row) (rs : List Row)
    (h : find key rs = some r) : r.doi = key := by
  induction rs with
  | nil => simp [find] at h
  | cons a rs ih =>
    by_cases e : a.doi = key
    · rw [hit key a rs e] at h
      cases h
      exact e
    · rw [skip key a rs e] at h
      exact ih h

theorem same_number_different_records (a b : Row) (h : a.doi ≠ b.doi)
    (_number : a.printed = b.printed) (_capsule : a.capsule = b.capsule) :
    find b.doi [a,b] = some b := by
  rw [skip _ _ _ h]
  exact hit _ _ _ rfl

theorem partition (p : Row → Bool) (rs : List Row) :
    (rs.filter p).length + (rs.filter (fun r => !(p r))).length = rs.length := by
  induction rs with
  | nil => rfl
  | cons a rs ih =>
    cases e : p a <;> simp [e] <;> omega

theorem linked_le_attached (nodes edges : Nat → Bool) (rs : List Row) :
    (rs.filter (linked nodes edges)).length ≤ (rs.filter (attached nodes)).length := by
  induction rs with
  | nil => exact Nat.le_refl _
  | cons a rs ih =>
    cases h : nodes a.doi <;> cases e : edges a.doi <;>
      simp [linked, attached, h, e] at * <;> omega

theorem duplicate_printed_is_not_a_key :
    find 2 [⟨1,7,8⟩,⟨2,7,8⟩] = some ⟨2,7,8⟩ := by rfl

theorem linked_does_not_cover_library :
    let rows : List Row := [⟨1,7,8⟩,⟨2,7,8⟩]
    let nodes := fun k => k == (1:Nat)
    let edges := fun _ : Nat => true
    (rows.filter (linked nodes edges)).length = (rows.filter (attached nodes)).length ∧
      (rows.filter (linked nodes edges)).length < rows.length := by decide

#print axioms hit
#print axioms skip
#print axioms result_doi
#print axioms same_number_different_records
#print axioms partition
#print axioms linked_le_attached
#print axioms duplicate_printed_is_not_a_key
#print axioms linked_does_not_cover_library
end PublicationJoin
