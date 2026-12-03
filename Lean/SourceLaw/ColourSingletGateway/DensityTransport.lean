import Mathlib.LinearAlgebra.Matrix.PosDef
import Mathlib.LinearAlgebra.Matrix.NonsingularInverse
import Mathlib.LinearAlgebra.Matrix.Trace
import Mathlib.LinearAlgebra.Matrix.ToLin
import Mathlib.Tactic
/-!
# Supported finite complex density transport
Source injectivity and ambient PSD range support give unique PSD coordinates.
Normalization uses the Gram weight. No fixed source or physical premise is supplied.
-/
namespace SourceLaw.ColourSingletGateway.DensityTransport
open Matrix
open scoped ComplexOrder
noncomputable section
variable {m n : ℕ}
def gram (S : Matrix (Fin m) (Fin n) ℂ) : Matrix (Fin n) (Fin n) ℂ := Sᴴ * S
def leftInverse (S : Matrix (Fin m) (Fin n) ℂ) : Matrix (Fin n) (Fin m) ℂ :=
  (gram S)⁻¹ * Sᴴ
def sourceProjector (S : Matrix (Fin m) (Fin n) ℂ) : Matrix (Fin m) (Fin m) ℂ :=
  S * leftInverse S
def coordDensity (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) : Matrix (Fin n) (Fin n) ℂ :=
  leftInverse S * rho * (leftInverse S)ᴴ
def pullback (S : Matrix (Fin m) (Fin n) ℂ)
    (A : Matrix (Fin m) (Fin m) ℂ) : Matrix (Fin n) (Fin n) ℂ := Sᴴ * A * S
theorem leftInverse_mul (S : Matrix (Fin m) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) : leftInverse S * S = 1 := by
  have hPD : (gram S).PosDef := PosDef.conjTranspose_mul_self S hInj
  simpa only [leftInverse, Matrix.mul_assoc, gram] using
    nonsing_inv_mul (gram S) ((isUnit_iff_isUnit_det _).mp hPD.isUnit)
theorem sourceProjector_idempotent (S : Matrix (Fin m) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) :
    sourceProjector S * sourceProjector S = sourceProjector S := by
  simp only [sourceProjector, Matrix.mul_assoc, ← Matrix.mul_assoc (leftInverse S) S,
    leftInverse_mul S hInj, Matrix.one_mul]
theorem sourceProjector_hermitian (S : Matrix (Fin m) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) : (sourceProjector S).IsHermitian := by
  have hPD : (gram S).PosDef := PosDef.conjTranspose_mul_self S hInj
  simpa only [sourceProjector, leftInverse, ← Matrix.mul_assoc] using
    isHermitian_mul_mul_conjTranspose S hPD.inv.isHermitian
theorem range_iff_left_support (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec) :
    (LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) ↔
      sourceProjector S * rho = rho := by
  constructor
  · intro h
    apply Matrix.mulVec_injective
    funext v
    obtain ⟨w, hw⟩ := h (show rho.mulVecLin v ∈ LinearMap.range rho.mulVecLin from ⟨v, rfl⟩)
    change S *ᵥ w = rho *ᵥ v at hw
    rw [← mulVec_mulVec, ← hw]
    simp only [sourceProjector, mulVec_mulVec, Matrix.mul_assoc, leftInverse_mul S hInj, Matrix.mul_one]
  · intro h v hv
    obtain ⟨w, rfl⟩ := hv
    refine ⟨leftInverse S *ᵥ (rho *ᵥ w), ?_⟩
    change S *ᵥ (leftInverse S *ᵥ (rho *ᵥ w)) = rho *ᵥ w
    rw [mulVec_mulVec, mulVec_mulVec]
    exact congrArg (fun M => M *ᵥ w) h
theorem sourceProjector_range (S : Matrix (Fin m) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) :
    LinearMap.range (sourceProjector S).mulVecLin = LinearMap.range S.mulVecLin := by
  apply le_antisymm
  · rintro v ⟨w, rfl⟩
    exact ⟨leftInverse S *ᵥ w, by simp only [mulVecLin_apply, mulVec_mulVec, sourceProjector]⟩
  · rintro v ⟨w, rfl⟩
    refine ⟨S *ᵥ w, ?_⟩
    simp only [mulVecLin_apply, sourceProjector, mulVec_mulVec, Matrix.mul_assoc,
      leftInverse_mul S hInj, Matrix.mul_one]
theorem right_support_of_hermitian (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hHerm : rho.IsHermitian)
    (hLeft : sourceProjector S * rho = rho) : rho * (sourceProjector S)ᴴ = rho := by
  simpa only [conjTranspose_mul, hHerm.eq] using congrArg conjTranspose hLeft
theorem support_equations (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hHerm : rho.IsHermitian)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    sourceProjector S * rho = rho ∧ rho * sourceProjector S = rho := by
  have hL := (range_iff_left_support S rho hInj).mp hRange
  exact ⟨hL, by simpa only [(sourceProjector_hermitian S hInj).eq] using
    right_support_of_hermitian S rho hHerm hL⟩
theorem coordDensity_posSemidef (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hPSD : rho.PosSemidef) :
    (coordDensity S rho).PosSemidef := hPSD.mul_mul_conjTranspose_same _
theorem reconstruct (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    rho = S * coordDensity S rho * Sᴴ := by
  have hL := (range_iff_left_support S rho hInj).mp hRange
  have hR := right_support_of_hermitian S rho hPSD.isHermitian hL
  calc
    rho = sourceProjector S * rho * (sourceProjector S)ᴴ := by rw [hL, hR]
    _ = S * coordDensity S rho * Sᴴ := by
      simp only [sourceProjector, coordDensity, conjTranspose_mul, Matrix.mul_assoc]
theorem coordinate_unique (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (tau : Matrix (Fin n) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) (hRep : rho = S * tau * Sᴴ) :
    tau = coordDensity S rho := by
  have hAdj : Sᴴ * (leftInverse S)ᴴ = 1 := by
    simpa only [conjTranspose_mul, conjTranspose_one] using
      congrArg conjTranspose (leftInverse_mul S hInj)
  simp only [coordDensity, hRep, ← Matrix.mul_assoc, leftInverse_mul S hInj, Matrix.one_mul]
  rw [Matrix.mul_assoc, hAdj, Matrix.mul_one]
theorem supported_psd_iff (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec) :
    (rho.PosSemidef ∧ LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) ↔
      ∃! tau : Matrix (Fin n) (Fin n) ℂ, tau.PosSemidef ∧ rho = S * tau * Sᴴ := by
  constructor
  · rintro ⟨hp, hr⟩
    exact ⟨coordDensity S rho, ⟨coordDensity_posSemidef S rho hp,
      reconstruct S rho hInj hp hr⟩, fun tau ht => coordinate_unique S rho tau hInj ht.2⟩
  · rintro ⟨tau, ⟨hp, rfl⟩, _⟩
    refine ⟨hp.mul_mul_conjTranspose_same S, ?_⟩
    rintro v ⟨w, rfl⟩
    exact ⟨tau *ᵥ (Sᴴ *ᵥ w), by simp only [mulVecLin_apply, mulVec_mulVec, Matrix.mul_assoc]⟩
theorem weighted_trace (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    trace rho = trace (gram S * coordDensity S rho) := by
  calc
    trace rho = trace (S * coordDensity S rho * Sᴴ) :=
      congrArg trace (reconstruct S rho hInj hPSD hRange)
    _ = trace (gram S * coordDensity S rho) := trace_mul_cycle _ _ _
theorem observable_trace (S : Matrix (Fin m) (Fin n) ℂ)
    (rho A : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    trace (A * rho) = trace (pullback S A * coordDensity S rho) := by
  calc
    trace (A * rho) = trace (A * (S * coordDensity S rho * Sᴴ)) :=
      congrArg (fun r => trace (A * r)) (reconstruct S rho hInj hPSD hRange)
    _ = trace (pullback S A * coordDensity S rho) := by
      simpa only [pullback, Matrix.mul_assoc] using trace_mul_comm (A * S * coordDensity S rho) Sᴴ
theorem pullback_one (S : Matrix (Fin m) (Fin n) ℂ) : pullback S 1 = gram S := by
  simp [pullback, gram]
theorem weighted_trace_one_iff (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    (trace rho = 1 ↔ trace (gram S * coordDensity S rho) = 1) := by
  rw [weighted_trace S rho hInj hPSD hRange]
theorem weighted_normalization_iff (S : Matrix (Fin m) (Fin n) ℂ)
    (rho : Matrix (Fin m) (Fin m) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    ((trace rho).re = 1 ↔ (trace (gram S * coordDensity S rho)).re = 1) := by
  rw [weighted_trace S rho hInj hPSD hRange]
theorem transport240 (S : Matrix (Fin 240) (Fin 9) ℂ)
    (rho : Matrix (Fin 240) (Fin 240) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    (∃! tau : Matrix (Fin 9) (Fin 9) ℂ, tau.PosSemidef ∧ rho = S * tau * Sᴴ) ∧
      trace rho = trace (gram S * coordDensity S rho) :=
  ⟨(supported_psd_iff S rho hInj).mp ⟨hPSD, hRange⟩,
    weighted_trace S rho hInj hPSD hRange⟩
theorem observable240 (S : Matrix (Fin 240) (Fin 9) ℂ)
    (rho A : Matrix (Fin 240) (Fin 240) ℂ) (hInj : Function.Injective S.mulVec)
    (hPSD : rho.PosSemidef)
    (hRange : LinearMap.range rho.mulVecLin ≤ LinearMap.range S.mulVecLin) :
    trace (A * rho) = trace (pullback S A * coordDensity S rho) :=
  observable_trace S rho A hInj hPSD hRange
-- Exact kernel controls use finite matrices with rational complex entries.
private def scaled : Matrix (Fin 2) (Fin 1) ℂ := !![2; 0]
private def unitDensity : Matrix (Fin 2) (Fin 2) ℂ := !![1, 0; 0, 0]
private def quarter : Matrix (Fin 1) (Fin 1) ℂ := !![1 / 4]
private theorem scaled_injective : Function.Injective scaled.mulVec := by
  intro v w h
  have h0 := congrFun h 0
  simp [scaled, mulVec, dotProduct, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat] at h0
  funext i
  fin_cases i
  exact h0
private theorem unitDensity_psd : unitDensity.PosSemidef := by
  have h : unitDensity = (!![1; 0] : Matrix (Fin 2) (Fin 1) ℂ) *
      (!![1; 0] : Matrix (Fin 2) (Fin 1) ℂ)ᴴ := by
    ext i j; fin_cases i <;> fin_cases j <;> norm_num [unitDensity, mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
  rw [h]
  exact posSemidef_self_mul_conjTranspose _
private theorem scaled_rep : unitDensity = scaled * quarter * scaledᴴ := by
  ext i j; fin_cases i <;> fin_cases j <;>
    norm_num [unitDensity, scaled, quarter, mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
private theorem scaled_acceptance :
    coordDensity scaled unitDensity = quarter ∧
    trace (gram scaled * coordDensity scaled unitDensity) = 1 ∧
    trace (coordDensity scaled unitDensity) = 1 / 4 ∧
    unitDensity = scaled * coordDensity scaled unitDensity * scaledᴴ ∧
    (coordDensity scaled unitDensity).PosSemidef := by
  have hc := (coordinate_unique scaled unitDensity quarter scaled_injective scaled_rep).symm
  have hRange : LinearMap.range unitDensity.mulVecLin ≤ LinearMap.range scaled.mulVecLin := by
    rw [scaled_rep]
    rintro v ⟨w, rfl⟩
    exact ⟨quarter *ᵥ (scaledᴴ *ᵥ w), by
      simp only [mulVecLin_apply, mulVec_mulVec, Matrix.mul_assoc]⟩
  refine ⟨hc, ?_, ?_, reconstruct _ _ scaled_injective unitDensity_psd hRange,
    coordDensity_posSemidef _ _ unitDensity_psd⟩ <;> rw [hc] <;>
    norm_num [gram, scaled, quarter, trace, diag, mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
private theorem zero_acceptance (S : Matrix (Fin m) (Fin n) ℂ)
    (hInj : Function.Injective S.mulVec) :
    (coordDensity S 0).PosSemidef ∧ (0 : Matrix (Fin m) (Fin m) ℂ) =
      S * coordDensity S 0 * Sᴴ := by
  exact ⟨coordDensity_posSemidef S 0 PosSemidef.zero,
    reconstruct S 0 hInj PosSemidef.zero (by simp)⟩
private def coherentSource : Matrix (Fin 3) (Fin 2) ℂ := !![2, 0; 0, 3; 0, 0]
private def coherentVector : Matrix (Fin 3) (Fin 1) ℂ := !![3 / 5; 4 * Complex.I / 5; 0]
private def coherentCoord : Matrix (Fin 2) (Fin 1) ℂ := !![3 / 10; 4 * Complex.I / 15]
private theorem coherent_injective : Function.Injective coherentSource.mulVec := by
  intro v w h
  have h0 := congrFun h 0
  have h1 := congrFun h 1
  simp [coherentSource, mulVec, dotProduct, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat] at h0 h1
  funext i
  fin_cases i
  · exact h0
  · exact h1
private theorem singular_coherence_acceptance :
    let rho := coherentVector * coherentVectorᴴ
    let tau := coherentCoord * coherentCoordᴴ
    rho.PosSemidef ∧ coordDensity coherentSource rho = tau ∧
      rho.det = 0 ∧ rho 2 2 = 0 ∧ rho 0 1 = -(12 / 25) * Complex.I ∧ trace rho = 1 := by
  dsimp only
  have hr : coherentVector * coherentVectorᴴ = coherentSource *
      (coherentCoord * coherentCoordᴴ) * coherentSourceᴴ := by
    ext i j; fin_cases i <;> fin_cases j <;>
      norm_num [coherentSource, coherentVector, coherentCoord, mul_apply, Fin.sum_univ_succ,
        conjTranspose_apply, Complex.conj_ofReal, map_div, map_mul, Complex.conj_I, vecMul, dotProduct, map_ofNat, Fin.reduceFinMk, Complex.I_sq, Matrix.cons_val_two, Matrix.vecHead, Matrix.vecTail] <;> ring_nf <;> norm_num
  refine ⟨posSemidef_self_mul_conjTranspose _,
    (coordinate_unique _ _ _ coherent_injective hr).symm, ?_, ?_, ?_, ?_⟩ <;>
    norm_num [Matrix.det_fin_three, coherentVector, trace, diag, mul_apply, Fin.sum_univ_succ,
      conjTranspose_apply, map_div, map_mul, Complex.conj_I, vecMul, dotProduct, map_ofNat, Fin.reduceFinMk, Complex.I_sq, Matrix.cons_val_two, Matrix.vecHead, Matrix.vecTail] <;> ring_nf <;> norm_num
private theorem nonhermitian_control :
    let Q : Matrix (Fin 2) (Fin 2) ℂ := !![1, 0; 0, 0]
    let rho : Matrix (Fin 2) (Fin 2) ℂ := !![1, 1; 0, 0]
    Q * rho = rho ∧ rho * Qᴴ ≠ rho ∧ Q * rho * Qᴴ ≠ rho := by
  dsimp only
  refine ⟨?_, ?_, ?_⟩
  · ext i j; fin_cases i <;> fin_cases j <;> norm_num [mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
  all_goals
    intro h
    have he := congrArg (fun M => M 0 1) h
    norm_num [mul_apply, Fin.sum_univ_succ, conjTranspose_apply] at he
private theorem rank_deficient_nonuniqueness :
    let S : Matrix (Fin 2) (Fin 2) ℂ := !![1, 1; 0, 0]
    let a : Matrix (Fin 2) (Fin 2) ℂ := !![1, 0; 0, 0]
    let b : Matrix (Fin 2) (Fin 2) ℂ := !![0, 0; 0, 1]
    a.PosSemidef ∧ b.PosSemidef ∧ a ≠ b ∧ S * a * Sᴴ = S * b * Sᴴ := by
  dsimp only
  have hb : (!![0, 0; 0, 1] : Matrix (Fin 2) (Fin 2) ℂ) =
      (!![0; 1] : Matrix (Fin 2) (Fin 1) ℂ) * (!![0; 1] : Matrix (Fin 2) (Fin 1) ℂ)ᴴ := by
    ext i j; fin_cases i <;> fin_cases j <;> norm_num [mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
  refine ⟨unitDensity_psd, ?_, ?_, ?_⟩
  · rw [hb]; exact posSemidef_self_mul_conjTranspose _
  · intro h
    have he := congrArg (fun M => M 0 0) h
    norm_num at he
  · ext i j; fin_cases i <;> fin_cases j <;> norm_num [mul_apply, Fin.sum_univ_succ, conjTranspose_apply, vecMul, dotProduct, map_ofNat]
#print axioms leftInverse_mul
#print axioms sourceProjector_idempotent
#print axioms sourceProjector_hermitian
#print axioms range_iff_left_support
#print axioms sourceProjector_range
#print axioms right_support_of_hermitian
#print axioms support_equations
#print axioms coordDensity_posSemidef
#print axioms reconstruct
#print axioms coordinate_unique
#print axioms supported_psd_iff
#print axioms weighted_trace
#print axioms observable_trace
#print axioms pullback_one
#print axioms weighted_trace_one_iff
#print axioms weighted_normalization_iff
#print axioms transport240
#print axioms observable240
#print axioms scaled_injective
#print axioms unitDensity_psd
#print axioms scaled_rep
#print axioms scaled_acceptance
#print axioms zero_acceptance
#print axioms coherent_injective
#print axioms singular_coherence_acceptance
#print axioms nonhermitian_control
#print axioms rank_deficient_nonuniqueness
end
end SourceLaw.ColourSingletGateway.DensityTransport
