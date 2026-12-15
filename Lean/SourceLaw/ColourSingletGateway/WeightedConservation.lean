import SourceLaw.ColourSingletGateway.DensityCore
import SourceLaw.ColourSingletGateway.UnitaryEvolution

/-!
Fixed weighted trace conservation for a commuting Hermitian generator.
The controls concern finite matrices and supply no source or physical premise.
-/

namespace SourceLaw.ColourSingletGateway.WeightedConservation

open UnitaryEvolution
open scoped Matrix ComplexOrder Matrix.Norms.L2Operator

noncomputable section

abbrev M := DensityCore.M

/-- Generator commutation passes to exact evolution. -/
theorem commute_U (H W : M) (hHW : Commute H W) (t : ℝ) :
    Commute (U H t) W := by
  letI : NormedAlgebra ℚ M := .restrictScalars ℚ ℂ _
  exact (hHW.smul_left ((-Complex.I) * (t : ℂ))).exp_left

/-- A commuting unitary fixes the weight under adjoint conjugation. -/
theorem adjoint_weight_of_commute (V W : M)
    (hV : V ∈ unitary M) (hVW : Commute V W) :
    V.conjTranspose * W * V = W := by
  calc
    _ = V.conjTranspose * (W * V) := Matrix.mul_assoc _ _ _
    _ = V.conjTranspose * (V * W) := by rw [hVW.eq]
    _ = (V.conjTranspose * V) * W := (Matrix.mul_assoc _ _ _).symm
    _ = W := by
      have hi : V.conjTranspose * V = 1 := Unitary.star_mul_self_of_mem hV
      rw [hi, Matrix.one_mul]

/-- Exact evolution fixes a weight that commutes with its generator. -/
theorem adjoint_weight_U (H W : M) (hH : H.IsHermitian)
    (hHW : Commute H W) (t : ℝ) :
    (U H t).conjTranspose * W * U H t = W :=
  adjoint_weight_of_commute _ _ (unitary_exact H hH t) (commute_U H W hHW t)

/-- Complex weighted trace conservation requires no positivity premise. -/
theorem trace_weight_conjugation (V W tau : M)
    (hV : V ∈ unitary M) (hVW : Commute V W) :
    Matrix.trace (W * (V * tau * V.conjTranspose)) =
      Matrix.trace (W * tau) := by
  calc
    _ = Matrix.trace ((V.conjTranspose * W * V) * tau) := by
      rw [Matrix.trace_mul_cycle' W (V * tau) V.conjTranspose]
      simp only [Matrix.mul_assoc]
    _ = _ := by rw [adjoint_weight_of_commute V W hV hVW]

/-- Exact evolution conserves the complex weighted trace. -/
theorem trace_weight_U (H W tau : M) (hH : H.IsHermitian)
    (hHW : Commute H W) (t : ℝ) :
    Matrix.trace (W * (U H t * tau * (U H t).conjTranspose)) =
      Matrix.trace (W * tau) :=
  trace_weight_conjugation _ _ _ (unitary_exact H hH t) (commute_U H W hHW t)

/-- Exact evolution preserves PSD and a supplied real weighted normalization. -/
theorem normalized_density_U (H W tau : M) (hH : H.IsHermitian)
    (hHW : Commute H W) (hTau : tau.PosSemidef)
    (hNorm : (Matrix.trace (W * tau)).re = 1) (t : ℝ) :
    (U H t * tau * (U H t).conjTranspose).PosSemidef ∧
      (Matrix.trace (W * (U H t * tau * (U H t).conjTranspose))).re = 1 := by
  exact ⟨hTau.mul_mul_conjTranspose_same _, by rw [trace_weight_U H W tau hH hHW t, hNorm]⟩

private def weight : M := Matrix.diagonal (fun i => if i.val = 1 then 2 else 1)
private def generator : M := Matrix.diagonal
  (fun i => if i.val = 0 then 1 else if i.val = 1 then 3 else 0)
private def vector : Fin 9 → ℂ := fun i => if i.val = 0 then 1 / 3 else if i.val = 1 then 2 / 3 else 0
private def coherent : M := Matrix.vecMulVec vector (star vector)
private def basisDensity (k : Fin 9) : M := Matrix.diagonal (Pi.single k 1)
private def swapIndex : Equiv.Perm (Fin 9) := Equiv.swap 0 1
private def swapMatrix : M := fun i j => if swapIndex i = j then 1 else 0

private theorem weight_psd : weight.PosSemidef := by
  apply Matrix.posSemidef_diagonal_iff.mpr
  intro i
  dsimp [weight]
  split_ifs <;> norm_num

private theorem diagonal_control : weight.IsHermitian ∧ generator.IsHermitian ∧
    generator ≠ 0 ∧ weight ≠ 1 ∧ Commute generator weight := by
  refine ⟨weight_psd.isHermitian, ?_, ?_, ?_, ?_⟩
  · apply Matrix.isHermitian_diagonal_iff.mpr
    intro i
    dsimp [generator]
    split_ifs <;> simp [IsSelfAdjoint]
  · intro h
    have he := congrArg (fun A : M => A 0 0) h
    norm_num [generator] at he
  · intro h
    have he := congrArg (fun A : M => A 1 1) h
    norm_num [weight] at he
  · show generator * weight = weight * generator
    simp [generator, weight, Matrix.diagonal_mul_diagonal, mul_comm]

private theorem basis_psd (k : Fin 9) : (basisDensity k).PosSemidef := by
  apply Matrix.posSemidef_diagonal_iff.mpr
  intro i
  by_cases h : i = k <;> simp [Pi.single_apply, h]

private theorem basis_trace (k : Fin 9) : Matrix.trace (basisDensity k) = 1 := by
  simp [basisDensity, Matrix.trace, Matrix.diag]

private theorem coherent_control : coherent.PosSemidef ∧
    coherent 0 1 = 2 / 9 ∧ coherent 1 0 = 2 / 9 ∧
    Matrix.trace coherent = 5 / 9 ∧ (Matrix.trace (weight * coherent)).re = 1 ∧
    coherent.mulVec (Pi.single 2 1) = 0 ∧ (Pi.single 2 (1 : ℂ) : Fin 9 → ℂ) ≠ 0 := by
  refine ⟨Matrix.posSemidef_vecMulVec_self_star vector, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · norm_num [coherent, vector, Matrix.vecMulVec, map_ofNat, map_div₀, Complex.ext_iff]
  · norm_num [coherent, vector, Matrix.vecMulVec, map_ofNat, map_div₀, Complex.ext_iff]
  · norm_num [coherent, vector, Matrix.vecMulVec, Matrix.trace, Matrix.diag,
      Fin.sum_univ_succ, Fin.val_succ, map_ofNat, map_div₀, Complex.ext_iff]
  · norm_num [weight, coherent, vector, Matrix.vecMulVec, Matrix.trace, Matrix.diag,
      Matrix.diagonal_mul, Fin.sum_univ_succ, Fin.val_succ, map_ofNat, map_div₀, Complex.ext_iff]
  · ext i
    simp [coherent, vector, Matrix.mulVec, dotProduct, Matrix.vecMulVec, Pi.single_apply]
  · intro h
    have he := congrFun h 2
    norm_num at he

private theorem coherent_evolution (t : ℝ) :
    (U generator t * coherent * (U generator t).conjTranspose).PosSemidef ∧
    (Matrix.trace (weight * (U generator t * coherent * (U generator t).conjTranspose))).re = 1 :=
  normalized_density_U _ _ _ diagonal_control.2.1 diagonal_control.2.2.2.2
    coherent_control.1 coherent_control.2.2.2.2.1 t

private theorem identity_control (H : M) (hH : H.IsHermitian) (t : ℝ) :
    (U H t).conjTranspose * (1 : M) * U H t = 1 ∧
    (basisDensity 0).PosSemidef ∧ Matrix.trace (basisDensity 0) = 1 ∧
    (Matrix.trace ((1 : M) * basisDensity 0)).re = 1 ∧
    (Matrix.trace ((1 : M) * (U H t * basisDensity 0 * (U H t).conjTranspose))).re = 1 := by
  have hc : Commute H (1 : M) := Commute.one_right H
  refine ⟨adjoint_weight_U H 1 hH hc t, basis_psd 0, basis_trace 0, ?_, ?_⟩
  · simp [basis_trace]
  · rw [trace_weight_U H 1 _ hH hc t]
    simp [basis_trace]

private theorem zero_time_control (H W tau : M) :
    Matrix.trace (W * (U H 0 * tau * (U H 0).conjTranspose)) = Matrix.trace (W * tau) := by
  simp [U_time_zero]

private theorem zero_generator_control (W tau : M) (t : ℝ) :
    Matrix.trace (W * (U (0 : M) t * tau * (U (0 : M) t).conjTranspose)) =
      Matrix.trace (W * tau) := by
  simp [U_zero]

private theorem zero_density_control (H W : M) (t : ℝ) :
    (0 : M).PosSemidef ∧ (Matrix.trace (W * (0 : M))).re = 0 ∧
    (Matrix.trace (W * (0 : M))).re ≠ 1 ∧
    Matrix.trace (W * (U H t * (0 : M) * (U H t).conjTranspose)) = 0 := by
  refine ⟨?_, by simp, by simp, by simp⟩
  simpa using Matrix.posSemidef_self_mul_conjTranspose (0 : M)

private theorem swap_left : swapMatrix.conjTranspose * swapMatrix = 1 := by
  ext i j
  simp [swapMatrix, Matrix.mul_apply, Matrix.conjTranspose_apply, Matrix.one_apply,
    Equiv.apply_eq_iff_eq_symm_apply]
  split_ifs <;> simp_all

private theorem swap_right : swapMatrix * swapMatrix.conjTranspose = 1 := by
  ext i j
  simp [swapMatrix, Matrix.mul_apply, Matrix.conjTranspose_apply, Matrix.one_apply]

private theorem swap_unitary : swapMatrix ∈ unitary M := by
  exact ⟨swap_left, swap_right⟩

private theorem swap_density :
    swapMatrix * basisDensity 0 * swapMatrix.conjTranspose = basisDensity 1 := by
  have hz (i : Fin 9) : swapIndex i = 0 ↔ i = 1 := by
    change Equiv.swap (0 : Fin 9) 1 i = 0 ↔ i = 1
    rw [Equiv.swap_apply_eq_iff]
    simp
  ext i j
  simp [swapMatrix, basisDensity, Matrix.mul_apply, Matrix.conjTranspose_apply,
    Matrix.diagonal, Pi.single_apply, hz, eq_comm]
  split_ifs <;> simp_all

private theorem swap_control : weight.PosSemidef ∧ weight.IsHermitian ∧
    (basisDensity 0).PosSemidef ∧
    (basisDensity 0).mulVec (Pi.single 2 1) = 0 ∧
    (Pi.single 2 (1 : ℂ) : Fin 9 → ℂ) ≠ 0 ∧
    Matrix.trace (basisDensity 0) = 1 ∧
    Matrix.trace (swapMatrix * basisDensity 0 * swapMatrix.conjTranspose) = 1 ∧
    (Matrix.trace (weight * basisDensity 0)).re = 1 ∧
    (Matrix.trace (weight * (swapMatrix * basisDensity 0 * swapMatrix.conjTranspose))).re = 2 := by
  refine ⟨weight_psd, weight_psd.isHermitian, basis_psd 0, ?_, ?_, basis_trace 0, ?_, ?_, ?_⟩
  · ext i
    simp [basisDensity, Matrix.mulVec, dotProduct, Pi.single_apply, Matrix.diagonal_apply]
    intro h
    subst i
    decide
  · intro h
    have he := congrFun h 2
    norm_num at he
  · rw [swap_density, basis_trace]
  · norm_num [weight, basisDensity, Matrix.diagonal_mul_diagonal, Matrix.trace,
      Matrix.diag, Pi.single_apply, Fin.sum_univ_succ]
  · rw [swap_density]
    norm_num [weight, basisDensity, Matrix.diagonal_mul_diagonal, Matrix.trace,
      Matrix.diag, Pi.single_apply, Fin.sum_univ_succ]

private theorem swap_noncommutation : ¬ Commute swapMatrix weight := by
  intro h
  have he := congrArg (fun A : M => A 0 1) h.eq
  norm_num [swapMatrix, swapIndex, weight, Matrix.mul_diagonal, Matrix.diagonal_mul] at he

private theorem swap_weight_changes : swapMatrix.conjTranspose * weight * swapMatrix ≠ weight := by
  intro h
  have he := congrArg (fun A : M => A 0 0) h
  have hz (i : Fin 9) : swapIndex i = 0 ↔ i = 1 := by
    change Equiv.swap (0 : Fin 9) 1 i = 0 ↔ i = 1
    rw [Equiv.swap_apply_eq_iff]
    simp
  norm_num [swapMatrix, weight, Matrix.mul_apply, Matrix.conjTranspose_apply,
    Matrix.diagonal, hz] at he

private theorem swap_rejects_universal :
    ¬ (∀ V W tau : M, V ∈ unitary M →
      Matrix.trace (W * (V * tau * V.conjTranspose)) = Matrix.trace (W * tau)) := by
  intro h
  have he := congrArg Complex.re (h swapMatrix weight (basisDensity 0) swap_unitary)
  have hb := swap_control.2.2.2.2.2.2.2.1
  have ha := swap_control.2.2.2.2.2.2.2.2
  rw [ha, hb] at he
  norm_num at he

#print axioms commute_U
#print axioms adjoint_weight_of_commute
#print axioms adjoint_weight_U
#print axioms trace_weight_conjugation
#print axioms trace_weight_U
#print axioms normalized_density_U
#print axioms weight_psd
#print axioms diagonal_control
#print axioms basis_psd
#print axioms basis_trace
#print axioms coherent_control
#print axioms coherent_evolution
#print axioms identity_control
#print axioms zero_time_control
#print axioms zero_generator_control
#print axioms zero_density_control
#print axioms swap_left
#print axioms swap_right
#print axioms swap_unitary
#print axioms swap_density
#print axioms swap_control
#print axioms swap_noncommutation
#print axioms swap_weight_changes
#print axioms swap_rejects_universal

end
end SourceLaw.ColourSingletGateway.WeightedConservation
