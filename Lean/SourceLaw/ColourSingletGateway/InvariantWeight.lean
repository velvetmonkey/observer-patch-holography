import SourceLaw.ColourSingletGateway.DensityCore
import Mathlib.LinearAlgebra.Matrix.Rank
import Mathlib.LinearAlgebra.Matrix.Permutation

/-!
Fixed unitary preservation of real weighted trace on ordinary pure densities.
All matrices have nine complex coordinates. These conditional matrix results
supply no source or physical premise.
-/

namespace SourceLaw.ColourSingletGateway.InvariantWeight

open Finset
open scoped ComplexOrder
noncomputable section

abbrev M := DensityCore.M
abbrev Vec := Fin 9 → ℂ

def probe (x : Vec) : M := Matrix.vecMulVec x (star x)
def ordinaryPure (tau : M) : Prop :=
  tau.PosSemidef ∧ Matrix.trace tau = 1 ∧ tau.rank = 1

def preserves (V W tau : M) : Prop :=
  (Matrix.trace (W * (V * tau * V.conjTranspose))).re =
    (Matrix.trace (W * tau)).re

def basisVec (i : Fin 9) : Vec := Pi.single i 1

def realVec (i j : Fin 9) : Vec :=
  (3 / 5 : ℂ) • basisVec i + (4 / 5 : ℂ) • basisVec j

def imagVec (i j : Fin 9) : Vec :=
  (3 / 5 : ℂ) • basisVec i + (4 * Complex.I / 5 : ℂ) • basisVec j

def finiteProbe (tau : M) : Prop :=
  (∃ i : Fin 9, i.val < 8 ∧ tau = probe (basisVec i)) ∨
  (∃ i j : Fin 9, i < j ∧
    (tau = probe (realVec i j) ∨ tau = probe (imagVec i j)))

theorem normalized_probe_facts (x : Vec)
    (hx : Matrix.trace (probe x) = 1) : ordinaryPure (probe x) := by
  have hn : x ≠ 0 := by
    intro h
    simp [h, probe] at hx
  have hdot : star x ⬝ᵥ x = 1 := by
    rw [probe, Matrix.trace_vecMulVec, dotProduct_comm] at hx
    exact hx
  have hm : (probe x).mulVec x = x := by
    simp [probe, Matrix.vecMulVec_mulVec, hdot]
  have hr : 0 < (probe x).rank := by
    apply Module.finrank_pos_iff_exists_ne_zero.mpr
    refine ⟨⟨x, ⟨x, hm⟩⟩, ?_⟩
    intro h
    exact hn (congrArg Subtype.val h)
  exact ⟨Matrix.posSemidef_vecMulVec_self_star x, hx,
    Nat.le_antisymm (Matrix.rank_vecMulVec_le x (star x)) hr⟩

theorem trace_probe (A : M) (x : Vec) :
    Matrix.trace (A * probe x) =
      ∑ i, star (x i) * (A.mulVec x) i := by
  rw [probe, Matrix.mul_vecMulVec, Matrix.trace_vecMulVec, dotProduct_comm]
  rfl

private theorem trace_basis (A : M) (i : Fin 9) :
    Matrix.trace (A * probe (basisVec i)) = A i i := by
  simp [trace_probe, basisVec, Matrix.mulVec, dotProduct, Pi.single_apply, apply_ite]

private theorem trace_pair (A : M) (i j : Fin 9) (a b : ℂ) :
    Matrix.trace (A * probe (a • basisVec i + b • basisVec j)) =
      star a * a * A i i + star a * b * A i j +
      star b * a * A j i + star b * b * A j j := by
  rw [trace_probe]
  change star (a • basisVec i + b • basisVec j) ⬝ᵥ
    (A.mulVec (a • basisVec i + b • basisVec j)) = _
  simp [star_add, star_smul, Matrix.mulVec_add, Matrix.mulVec_smul,
    add_dotProduct, dotProduct_add, smul_dotProduct, dotProduct_smul,
    basisVec, Matrix.mulVec_single, smul_eq_mul]
  ring

private theorem trace_pair_one (i j : Fin 9) (hij : i ≠ j) (a b : ℂ) :
    Matrix.trace (probe (a • basisVec i + b • basisVec j)) =
      star a * a + star b * b := by
  simpa [Matrix.one_apply, hij, Ne.symm hij] using trace_pair (1 : M) i j a b

theorem finiteProbe_pure (tau : M) (h : finiteProbe tau) : ordinaryPure tau := by
  rcases h with ⟨i, _, rfl⟩ | ⟨i, j, hij, h | h⟩
  · apply normalized_probe_facts
    simpa using trace_basis (1 : M) i
  · subst tau
    apply normalized_probe_facts
    rw [realVec, trace_pair_one i j (ne_of_lt hij)]
    norm_num [map_div₀, map_ofNat, Complex.ext_iff, Complex.conj_ofNat]
  · subst tau
    apply normalized_probe_facts
    rw [imagVec, trace_pair_one i j (ne_of_lt hij)]
    norm_num [map_div₀, map_ofNat, Complex.ext_iff, Complex.conj_ofNat]

theorem trace_conjugation (V W tau : M) :
    Matrix.trace (W * (V * tau * V.conjTranspose)) =
      Matrix.trace ((V.conjTranspose * W * V) * tau) := by
  rw [← Matrix.mul_assoc, ← Matrix.mul_assoc, Matrix.trace_mul_cycle]
  simp only [Matrix.mul_assoc]

theorem invariant_iff_commute (V W : M) (hV : V ∈ unitary M) :
    V.conjTranspose * W * V = W ↔ Commute V W := by
  have hl : V.conjTranspose * V = 1 := Unitary.star_mul_self_of_mem hV
  have hr : V * V.conjTranspose = 1 := Unitary.mul_star_self_of_mem hV
  constructor
  · intro h
    have hh := congrArg (fun A : M => V * A) h
    simpa only [← Matrix.mul_assoc, hr, Matrix.one_mul] using hh.symm
  · intro h
    calc
      V.conjTranspose * W * V = V.conjTranspose * (W * V) := Matrix.mul_assoc _ _ _
      _ = V.conjTranspose * (V * W) := by rw [h.eq]
      _ = W := by rw [← Matrix.mul_assoc, hl, Matrix.one_mul]

private theorem real_expectation (D : M) (hD : D.IsHermitian) (i j : Fin 9) :
    (Matrix.trace (D * probe (realVec i j))).re =
      9 / 25 * (D i i).re + 16 / 25 * (D j j).re + 24 / 25 * (D i j).re := by
  have h := congrArg Complex.re (hD.apply i j)
  simp only [Complex.star_def, Complex.conj_re] at h
  simp [realVec, trace_pair, Complex.mul_re, Complex.mul_im]
  linear_combination (12 / 25 : ℝ) * h

private theorem imag_expectation (D : M) (hD : D.IsHermitian) (i j : Fin 9) :
    (Matrix.trace (D * probe (imagVec i j))).re =
      9 / 25 * (D i i).re + 16 / 25 * (D j j).re - 24 / 25 * (D i j).im := by
  have h := congrArg Complex.im (hD.apply i j)
  simp only [Complex.star_def, Complex.conj_im] at h
  simp [imagVec, trace_pair, Complex.mul_re, Complex.mul_im]
  linear_combination -(12 / 25 : ℝ) * h

private theorem preserve_of_invariant (V W tau : M)
    (h : V.conjTranspose * W * V = W) : preserves V W tau := by
  unfold preserves
  rw [trace_conjugation, h]

theorem finite_preservation_iff (V W : M)
    (hV : V ∈ unitary M) (hW : W.IsHermitian) :
    (∀ tau : M, finiteProbe tau → preserves V W tau) ↔
      V.conjTranspose * W * V = W := by
  constructor
  · intro H
    let D : M := V.conjTranspose * W * V - W
    have hD : D.IsHermitian := (Matrix.isHermitian_conjTranspose_mul_mul V hW).sub hW
    have hr : V * V.conjTranspose = 1 := Unitary.mul_star_self_of_mem hV
    have ht : Matrix.trace D = 0 := by
      dsimp [D]
      rw [Matrix.trace_sub, Matrix.trace_mul_cycle, hr,
        Matrix.one_mul, sub_self]
    have he (x : Vec) (hp : finiteProbe (probe x)) :
        (Matrix.trace (D * probe x)).re = 0 := by
      have h := H (probe x) hp
      unfold preserves at h
      rw [trace_conjugation] at h
      dsimp [D]
      rw [Matrix.sub_mul, Matrix.trace_sub, Complex.sub_re]
      exact sub_eq_zero.mpr h
    have hd8 (i : Fin 9) (hi : i.val < 8) : D i i = 0 := by
      have hre := he (basisVec i) (Or.inl ⟨i, hi, rfl⟩)
      rw [trace_basis] at hre
      have him := congrArg Complex.im (hD.apply i i)
      simp only [Complex.star_def, Complex.conj_im] at him
      apply Complex.ext
      · exact hre
      · simp only [Complex.zero_im]; linarith
    have hd (i : Fin 9) : D i i = 0 := by
      by_cases hi : i.val < 8
      · exact hd8 i hi
      · have hi8 : i = 8 := by apply Fin.ext; simp; omega
        subst i
        have hsum : Matrix.trace D = D 8 8 := by
          apply Finset.sum_eq_single 8
          · intro b _ hb
            apply hd8 b
            have : b.val ≠ 8 := by intro h; apply hb; exact Fin.ext h
            omega
          · simp
        rw [hsum] at ht
        exact ht
    have hoff (i j : Fin 9) (hij : i < j) : D i j = 0 := by
      have hre := he (realVec i j) (Or.inr ⟨i, j, hij, Or.inl rfl⟩)
      have him := he (imagVec i j) (Or.inr ⟨i, j, hij, Or.inr rfl⟩)
      rw [real_expectation D hD, hd i, hd j] at hre
      rw [imag_expectation D hD, hd i, hd j] at him
      apply Complex.ext <;> simp only [Complex.zero_re, Complex.zero_im] at * <;> linarith
    have hz : D = 0 := by
      ext i j
      rcases lt_trichotomy i j with hij | hij | hij
      · exact hoff i j hij
      · subst j; exact hd i
      · have h := hD.apply i j
        rw [hoff j i hij, star_zero] at h
        exact h.symm
    exact sub_eq_zero.mp hz
  · intro h tau _
    exact preserve_of_invariant V W tau h

theorem pure_preservation_iff (V W : M)
    (hV : V ∈ unitary M) (hW : W.IsHermitian) :
    (∀ tau : M, ordinaryPure tau → preserves V W tau) ↔
      V.conjTranspose * W * V = W := by
  constructor
  · intro H
    apply (finite_preservation_iff V W hV hW).mp
    intro tau h
    exact H tau (finiteProbe_pure tau h)
  · intro h tau _
    exact preserve_of_invariant V W tau h

theorem pure_preservation_iff_commute (V W : M)
    (hV : V ∈ unitary M) (hW : W.IsHermitian) :
    (∀ tau : M, ordinaryPure tau → preserves V W tau) ↔ Commute V W :=
  (pure_preservation_iff V W hV hW).trans (invariant_iff_commute V W hV)

private def diagonalWeight : M := Matrix.diagonal (fun i => if i = 1 then 2 else 1)
private def blockWeight (c : ℂ) : M := fun i j =>
  if i = j then 1 else if i = 0 ∧ j = 1 then c else
    if i = 1 ∧ j = 0 then star c else 0
private def phase (a : ℂ) : M := Matrix.diagonal (fun i => if i = 0 then a else 1)
private def swap : M := (Equiv.swap (0 : Fin 9) 1).permMatrix ℂ
private def rotated (V W : M) : M := V.conjTranspose * W * V

private theorem rotated_eq (V W : M) : rotated V W = V.conjTranspose * W * V := rfl

private theorem block_hermitian (c : ℂ) : (blockWeight c).IsHermitian := by
  apply Matrix.IsHermitian.ext
  intro i j
  fin_cases i <;> fin_cases j <;> simp [blockWeight]

private theorem diagonal_hermitian : diagonalWeight.IsHermitian := by
  apply Matrix.isHermitian_diagonal_iff.mpr
  intro i
  by_cases h : i = 1 <;> simp [h, IsSelfAdjoint]

private theorem phase_unitary (a : ℂ) (ha : star a * a = 1) : phase a ∈ unitary M := by
  have ha' : a * star a = 1 := by rw [mul_comm]; exact ha
  change (phase a).conjTranspose * phase a = 1 ∧ phase a * (phase a).conjTranspose = 1
  simp only [Complex.star_def] at ha ha'
  constructor <;>
    simp only [phase, Matrix.diagonal_conjTranspose, Matrix.diagonal_mul_diagonal] <;>
    ext i j
  all_goals
    by_cases hij : i = j
    · subst j
      by_cases hi : i = 0 <;>
        simp [hi, ha, ha']
    · simp [hij]

private theorem phase_entry (a : ℂ) (W : M) (i j : Fin 9) :
    rotated (phase a) W i j =
      star (if i = 0 then a else 1) * W i j * (if j = 0 then a else 1) := by
  simp [rotated, phase, Matrix.diagonal_conjTranspose, Matrix.mul_diagonal,
    Matrix.diagonal_mul]

private theorem swap_unitary : swap ∈ unitary M := by
  change swap.conjTranspose * swap = 1 ∧ swap * swap.conjTranspose = 1
  constructor <;> simp [swap, ← Matrix.permMatrix_mul]

private theorem swap_entry (W : M) (i j : Fin 9) :
    rotated swap W i j = W (Equiv.swap 0 1 i) (Equiv.swap 0 1 j) := by
  simp [rotated, swap, Matrix.conjTranspose_permMatrix, Equiv.Perm.permMatrix,
    PEquiv.toMatrix_toPEquiv_mul, PEquiv.mul_toMatrix_toPEquiv, Matrix.submatrix]

private theorem probe_controls :
    ordinaryPure (probe (basisVec 0)) ∧ ordinaryPure (probe (basisVec 2)) ∧
    ordinaryPure (probe (realVec 0 1)) ∧ ordinaryPure (probe (imagVec 0 1)) := by
  refine ⟨finiteProbe_pure _ (Or.inl ⟨0, by decide, rfl⟩),
    finiteProbe_pure _ (Or.inl ⟨2, by decide, rfl⟩),
    finiteProbe_pure _ (Or.inr ⟨0, 1, by decide, Or.inl rfl⟩),
    finiteProbe_pure _ (Or.inr ⟨0, 1, by decide, Or.inr rfl⟩)⟩

private theorem identity_control :
    (1 : M) ∈ unitary M ∧ (blockWeight (1 / 2)).IsHermitian ∧
    rotated 1 (blockWeight (1 / 2)) = blockWeight (1 / 2) ∧
    (∀ tau : M, preserves 1 (blockWeight (1 / 2)) tau) ∧
    (Matrix.trace (blockWeight (1 / 2) * probe (realVec 0 1))).re = 37 / 25 ∧
    (Matrix.trace (blockWeight (1 / 2) * probe (imagVec 0 1))).re = 1 := by
  refine ⟨by simp, block_hermitian _, by simp [rotated], ?_, ?_, ?_⟩
  · intro tau; simp [preserves]
  all_goals norm_num [realVec, imagVec, trace_pair, blockWeight,
    Complex.mul_re, Complex.mul_im]

private theorem diagonal_phase_control :
    phase Complex.I ∈ unitary M ∧ diagonalWeight.IsHermitian ∧
    rotated (phase Complex.I) diagonalWeight = diagonalWeight ∧
    Commute (phase Complex.I) diagonalWeight ∧
    (∀ tau : M, preserves (phase Complex.I) diagonalWeight tau) := by
  have hu : phase Complex.I ∈ unitary M := phase_unitary _ (by norm_num)
  have hi : rotated (phase Complex.I) diagonalWeight = diagonalWeight := by
    ext i j
    rw [phase_entry]
    fin_cases i <;> fin_cases j <;> norm_num [diagonalWeight, Matrix.diagonal_apply]
  exact ⟨hu, diagonal_hermitian, hi, (invariant_iff_commute _ _ hu).mp hi,
    fun tau => preserve_of_invariant _ _ tau hi⟩

private theorem swap_control :
    swap ∈ unitary M ∧ diagonalWeight.IsHermitian ∧
    (Matrix.trace (diagonalWeight * probe (basisVec 0))).re = 1 ∧
    (Matrix.trace (rotated swap diagonalWeight * probe (basisVec 0))).re = 2 ∧
    preserves swap diagonalWeight (probe (basisVec 2)) ∧
    (rotated swap diagonalWeight - diagonalWeight) 0 0 = 1 ∧
    ¬ Commute swap diagonalWeight := by
  have hd : (rotated swap diagonalWeight - diagonalWeight) 0 0 = 1 := by
    norm_num [Matrix.sub_apply, swap_entry, diagonalWeight, Matrix.diagonal_apply]
  refine ⟨swap_unitary, diagonal_hermitian, ?_, ?_, ?_, hd, ?_⟩
  · norm_num [trace_basis, diagonalWeight, Matrix.diagonal_apply]
  · norm_num [trace_basis, swap_entry, diagonalWeight, Matrix.diagonal_apply, Equiv.swap_apply_def]
  · unfold preserves
    rw [trace_conjugation]
    change (Matrix.trace (rotated swap diagonalWeight * probe (basisVec 2))).re =
      (Matrix.trace (diagonalWeight * probe (basisVec 2))).re
    rw [trace_basis, trace_basis, swap_entry]
    have h2 : Equiv.swap (0 : Fin 9) 1 2 = 2 := by decide
    rw [h2]

  · intro h
    have hi := (invariant_iff_commute _ _ swap_unitary).mpr h
    have hz : (rotated swap diagonalWeight - diagonalWeight) 0 0 = 0 := by
      simp [rotated, hi]
    rw [hd] at hz
    exact one_ne_zero hz

private theorem swap_superposition_control :
    (Matrix.trace (diagonalWeight * probe (realVec 0 1))).re = 41 / 25 ∧
    (Matrix.trace (rotated swap diagonalWeight * probe (realVec 0 1))).re = 34 / 25 ∧
    (Matrix.trace (diagonalWeight * probe (imagVec 0 1))).re = 41 / 25 ∧
    (Matrix.trace (rotated swap diagonalWeight * probe (imagVec 0 1))).re = 34 / 25 := by
  norm_num [realVec, imagVec, trace_pair, swap_entry, diagonalWeight,
    Matrix.diagonal_apply, Complex.mul_re, Complex.mul_im]

private theorem sign_real_control :
    phase (-1) ∈ unitary M ∧ (blockWeight (1 / 2)).IsHermitian ∧
    (∀ i : Fin 9, preserves (phase (-1)) (blockWeight (1 / 2)) (probe (basisVec i))) ∧
    (rotated (phase (-1)) (blockWeight (1 / 2)) - blockWeight (1 / 2)) 0 1 = -1 ∧
    (Matrix.trace (blockWeight (1 / 2) * probe (realVec 0 1))).re = 37 / 25 ∧
    (Matrix.trace (rotated (phase (-1)) (blockWeight (1 / 2)) * probe (realVec 0 1))).re = 13 / 25 ∧
    preserves (phase (-1)) (blockWeight (1 / 2)) (probe (imagVec 0 1)) := by
  refine ⟨phase_unitary _ (by norm_num), block_hermitian _, ?_, ?_, ?_, ?_, ?_⟩
  · intro i
    unfold preserves
    rw [trace_conjugation]
    simp only [← rotated_eq, trace_basis, phase_entry]
    by_cases hi : i = 0 <;> simp [hi, blockWeight]
  all_goals
    norm_num [preserves, trace_conjugation, ← rotated_eq, realVec, imagVec, trace_pair, phase_entry, blockWeight,
      Complex.mul_re, Complex.mul_im]

private theorem sign_imag_control :
    (blockWeight (Complex.I / 2)).IsHermitian ∧
    (∀ i : Fin 9, preserves (phase (-1)) (blockWeight (Complex.I / 2)) (probe (basisVec i))) ∧
    (rotated (phase (-1)) (blockWeight (Complex.I / 2)) - blockWeight (Complex.I / 2)) 0 1 = -Complex.I ∧
    preserves (phase (-1)) (blockWeight (Complex.I / 2)) (probe (realVec 0 1)) ∧
    (Matrix.trace (blockWeight (Complex.I / 2) * probe (imagVec 0 1))).re = 13 / 25 ∧
    (Matrix.trace (rotated (phase (-1)) (blockWeight (Complex.I / 2)) * probe (imagVec 0 1))).re = 37 / 25 := by
  refine ⟨block_hermitian _, ?_, ?_, ?_, ?_, ?_⟩
  · intro i
    unfold preserves
    rw [trace_conjugation]
    simp only [← rotated_eq, trace_basis, phase_entry]
    by_cases hi : i = 0 <;> simp [hi, blockWeight]
  all_goals
    norm_num [preserves, trace_conjugation, ← rotated_eq, realVec, imagVec, trace_pair, phase_entry, blockWeight,
      Complex.ext_iff, Complex.mul_re, Complex.mul_im]

private theorem phase_offdiagonal_control :
    (rotated (phase Complex.I) (blockWeight (1 / 2)) - blockWeight (1 / 2)) 0 1 =
      (-1 - Complex.I) / 2 ∧
    (Matrix.trace (rotated (phase Complex.I) (blockWeight (1 / 2)) * probe (realVec 0 1))).re -
      (Matrix.trace (blockWeight (1 / 2) * probe (realVec 0 1))).re = -12 / 25 ∧
    (Matrix.trace (rotated (phase Complex.I) (blockWeight (1 / 2)) * probe (imagVec 0 1))).re -
      (Matrix.trace (blockWeight (1 / 2) * probe (imagVec 0 1))).re = 12 / 25 := by
  norm_num [realVec, imagVec, trace_pair, phase_entry, blockWeight,
    Complex.ext_iff, Complex.mul_re, Complex.mul_im]

private theorem defect_entry_noncommute (V W : M) (hV : V ∈ unitary M)
    (i j : Fin 9) (hd : (rotated V W - W) i j ≠ 0) : ¬ Commute V W := by
  intro h
  apply hd
  have hi := (invariant_iff_commute V W hV).mpr h
  simp [rotated, hi]

private theorem offdiagonal_noncommute_controls :
    ¬ Commute (phase (-1)) (blockWeight (1 / 2)) ∧
    ¬ Commute (phase (-1)) (blockWeight (Complex.I / 2)) ∧
    ¬ Commute (phase Complex.I) (blockWeight (1 / 2)) := by
  refine ⟨defect_entry_noncommute _ _ (phase_unitary _ (by norm_num)) 0 1 ?_,
    defect_entry_noncommute _ _ (phase_unitary _ (by norm_num)) 0 1 ?_,
    defect_entry_noncommute _ _ (phase_unitary _ (by norm_num)) 0 1 ?_⟩
  all_goals norm_num [Matrix.sub_apply, phase_entry, blockWeight, Complex.ext_iff]

#print axioms normalized_probe_facts
#print axioms trace_probe
#print axioms trace_basis
#print axioms trace_pair
#print axioms trace_pair_one
#print axioms finiteProbe_pure
#print axioms trace_conjugation
#print axioms invariant_iff_commute
#print axioms real_expectation
#print axioms imag_expectation
#print axioms preserve_of_invariant
#print axioms finite_preservation_iff
#print axioms pure_preservation_iff
#print axioms pure_preservation_iff_commute
#print axioms rotated_eq
#print axioms block_hermitian
#print axioms diagonal_hermitian
#print axioms phase_unitary
#print axioms phase_entry
#print axioms swap_unitary
#print axioms swap_entry
#print axioms probe_controls
#print axioms identity_control
#print axioms diagonal_phase_control
#print axioms swap_control
#print axioms swap_superposition_control
#print axioms sign_real_control
#print axioms sign_imag_control
#print axioms phase_offdiagonal_control

#print axioms defect_entry_noncommute
#print axioms offdiagonal_noncommute_controls

end
end SourceLaw.ColourSingletGateway.InvariantWeight
