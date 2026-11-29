import Mathlib.LinearAlgebra.Matrix.Trace
import Mathlib.Analysis.Complex.Norm
import Mathlib.Analysis.Normed.Group.Basic
import Mathlib.Tactic

/-!
Finite weighted trace errors with supplied entry budgets.
The index type can be empty. The Fin 9 bound retains both the defect budget
and the density scale. Weighted normalization is a separate input.
These finite statements supply no source-specific or physical conclusion.
-/

open scoped BigOperators

noncomputable section

namespace SourceLaw.ColourSingletGateway.WeightDefect

variable {n : Type*} [Fintype n] [DecidableEq n]

def weightDefect (V W : Matrix n n ℂ) : Matrix n n ℂ :=
  V.conjTranspose * W * V - W

theorem trace_change (V W tau : Matrix n n ℂ) :
    Matrix.trace (W * (V * tau * V.conjTranspose)) -
      Matrix.trace (W * tau) =
    Matrix.trace (weightDefect V W * tau) := by
  rw [weightDefect, Matrix.sub_mul, Matrix.trace_sub]
  congr 1
  rw [← Matrix.mul_assoc, Matrix.trace_mul_cycle]
  simp only [Matrix.mul_assoc]

theorem trace_mul_entries (D tau : Matrix n n ℂ) :
    Matrix.trace (D * tau) = ∑ i, ∑ j, D i j * tau j i := by rfl

theorem norm_trace_mul_le_entries (D tau : Matrix n n ℂ) :
    ‖Matrix.trace (D * tau)‖ ≤ ∑ i, ∑ j, ‖D i j‖ * ‖tau j i‖ := by
  rw [trace_mul_entries]
  calc
    _ ≤ ∑ i, ‖∑ j, D i j * tau j i‖ := norm_sum_le _ _
    _ ≤ _ := Finset.sum_le_sum fun i _ => by
      simpa only [norm_mul] using norm_sum_le Finset.univ (fun j => D i j * tau j i)

theorem norm_trace_change_le_supplied (V W tau : Matrix n n ℂ)
    (a b : n → n → ℝ)
    (ha : ∀ i j, 0 ≤ a i j) (hb : ∀ i j, 0 ≤ b i j)
    (hD : ∀ i j, ‖weightDefect V W i j‖ ≤ a i j)
    (hTau : ∀ i j, ‖tau i j‖ ≤ b i j) :
    ‖Matrix.trace (W * (V * tau * V.conjTranspose)) -
      Matrix.trace (W * tau)‖ ≤ ∑ i, ∑ j, a i j * b j i := by
  rw [trace_change]
  exact (norm_trace_mul_le_entries _ _).trans (Finset.sum_le_sum fun i _ =>
    Finset.sum_le_sum fun j _ => mul_le_mul (hD i j) (hTau j i) (norm_nonneg _) (ha i j))

theorem abs_re_trace_change_le_fin9
    (V W tau : Matrix (Fin 9) (Fin 9) ℂ) (d r : ℝ)
    (hd : 0 ≤ d) (hr : 0 ≤ r)
    (hD : ∀ i j, ‖weightDefect V W i j‖ ≤ d)
    (hTau : ∀ i j, ‖tau i j‖ ≤ r) :
    |(Matrix.trace (W * (V * tau * V.conjTranspose))).re -
      (Matrix.trace (W * tau)).re| ≤ 81 * d * r := by
  have h := norm_trace_change_le_supplied V W tau (fun _ _ => d) (fun _ _ => r)
    (fun _ _ => hd) (fun _ _ => hr) hD hTau
  have hRe := Complex.abs_re_le_norm
    (Matrix.trace (W * (V * tau * V.conjTranspose)) - Matrix.trace (W * tau))
  simp only [Complex.sub_re] at hRe
  exact hRe.trans (by
    convert h using 1 <;> simp <;> ring)

theorem trace_change_zero_of_defect_zero (V W tau : Matrix n n ℂ)
    (hD : weightDefect V W = 0) :
    Matrix.trace (W * (V * tau * V.conjTranspose)) =
      Matrix.trace (W * tau) := by
  have h := trace_change V W tau
  rw [hD, Matrix.zero_mul, Matrix.trace_zero] at h
  exact sub_eq_zero.mp h

theorem abs_re_normalization_error_le_fin9
    (V W tau : Matrix (Fin 9) (Fin 9) ℂ) (d r : ℝ)
    (hd : 0 ≤ d) (hr : 0 ≤ r)
    (hD : ∀ i j, ‖weightDefect V W i j‖ ≤ d)
    (hTau : ∀ i j, ‖tau i j‖ ≤ r)
    (hNorm : (Matrix.trace (W * tau)).re = 1) :
    |(Matrix.trace (W * (V * tau * V.conjTranspose))).re - 1| ≤ 81 * d * r := by
  simpa only [hNorm] using abs_re_trace_change_le_fin9 V W tau d r hd hr hD hTau


set_option maxHeartbeats 4000000

/-! Private exact controls. PSD is stated by its Hermitian quadratic form. -/

private abbrev M := Matrix (Fin 9) (Fin 9) ℂ

private def quadratic (A : M) (x : Fin 9 → ℂ) : ℂ :=
  ∑ i, ∑ j, star (x i) * A i j * x j

private def psd (A : M) : Prop :=
  A.conjTranspose = A ∧ ∀ x, (quadratic A x).im = 0 ∧ 0 ≤ (quadratic A x).re

private def outer (u : Fin 9 → ℂ) : M := fun i j => u i * star (u j)

private theorem outer_psd (u : Fin 9 → ℂ) : psd (outer u) := by
  constructor
  · ext i j
    simp [outer, Matrix.conjTranspose_apply, mul_comm]
  · intro x
    have h : quadratic (outer u) x =
        star (∑ i, star (u i) * x i) * (∑ i, star (u i) * x i) := by
      simp only [quadratic, outer, star_sum, star_mul, star_star,
        Finset.sum_mul, Finset.mul_sum]
      conv_rhs => rw [Finset.sum_comm]
      apply Finset.sum_congr rfl
      intro i _
      apply Finset.sum_congr rfl
      intro j _
      ring
    rw [h]
    rw [show star (∑ i, star (u i) * x i) * (∑ i, star (u i) * x i) =
      (Complex.normSq (∑ i, star (u i) * x i) : ℂ) from Complex.normSq_eq_conj_mul_self.symm]
    exact ⟨rfl, Complex.normSq_nonneg _⟩

private theorem diagonal_psd (d : Fin 9 → ℝ) (hd : ∀ i, 0 ≤ d i) :
    psd (Matrix.diagonal fun i => (d i : ℂ)) := by
  constructor
  · ext i j
    by_cases h : i = j <;> simp [Matrix.conjTranspose_apply, Matrix.diagonal, h, Ne.symm]
  · intro x
    have h : quadratic (Matrix.diagonal fun i => (d i : ℂ)) x =
        ((∑ i, d i * Complex.normSq (x i) : ℝ) : ℂ) := by
      simp only [quadratic, Matrix.diagonal_apply]
      simp only [mul_ite, ite_mul, mul_zero, zero_mul, Finset.sum_ite_eq, Finset.mem_univ, if_true]
      push_cast
      apply Finset.sum_congr rfl
      intro i _
      rw [Complex.normSq_eq_conj_mul_self]
      simp only [starRingEnd_apply]
      ring
    rw [h]
    constructor
    · rfl
    · change 0 ≤ ∑ i, d i * Complex.normSq (x i)
      exact Finset.sum_nonneg fun i _ => mul_nonneg (hd i) (Complex.normSq_nonneg (x i))

private theorem add_psd (A B : M) (hA : psd A) (hB : psd B) : psd (A + B) := by
  constructor
  · simpa only [Matrix.conjTranspose_add, hA.1, hB.1]
  · intro x
    have h : quadratic (A + B) x = quadratic A x + quadratic B x := by
      simp [quadratic, mul_add, add_mul, Finset.sum_add_distrib]
    rw [h, Complex.add_im, Complex.add_re, (hA.2 x).1, (hB.2 x).1]
    exact ⟨by ring, add_nonneg (hA.2 x).2 (hB.2 x).2⟩

private def swap : M := fun i j =>
  if i = 0 then (if j = 1 then 1 else 0)
  else if i = 1 then (if j = 0 then 1 else 0)
  else if i = j then 1 else 0

private def weight : M := Matrix.diagonal fun i => if i = 1 then 2 else 1
private def density (c : ℂ) : M := Matrix.diagonal fun i => if i = 0 then c else 0
private def sign : M := Matrix.diagonal fun i => if i = 1 then -1 else 1
private def imagWeight : M := fun i j =>
  if i = j then 1 else if i = 0 ∧ j = 1 then -Complex.I / 2
  else if i = 1 ∧ j = 0 then Complex.I / 2 else 0
private def imagDensity : M := outer fun i => if i = 0 then 1 else if i = 1 then Complex.I else 0
private def imagDefect : M := fun i j =>
  if i = 0 ∧ j = 1 then Complex.I else if i = 1 ∧ j = 0 then -Complex.I else 0
private def swapDefect : M := Matrix.diagonal fun i => if i = 0 then 1 else if i = 1 then -1 else 0

private theorem weight_psd : psd weight := by
  simpa [weight, apply_ite] using diagonal_psd (fun i => if i = 1 then 2 else 1) (by
    intro i
    dsimp only
    split <;> norm_num)

private theorem density_psd (c : ℝ) (hc : 0 ≤ c) : psd (density (c : ℂ)) := by
  simpa [density, apply_ite] using diagonal_psd (fun i => if i = 0 then c else 0) (by
    intro i
    dsimp only
    split <;> positivity)

private theorem imagDensity_psd : psd imagDensity := outer_psd _

private theorem imagWeight_psd : psd imagWeight := by
  have h : imagWeight =
      outer (fun i => if i = 0 then 1 else if i = 1 then Complex.I / 2 else 0) +
      Matrix.diagonal (fun i => ((if i = 0 then 0 else if i = 1 then 3/4 else 1 : ℝ) : ℂ)) := by
    ext i j
    fin_cases i <;> fin_cases j <;>
      norm_num [imagWeight, outer, Matrix.diagonal, Matrix.add_apply, Complex.ext_iff]
  rw [h]
  apply add_psd _ _ (outer_psd _) (diagonal_psd _ _)
  intro i
  split <;> try norm_num
  split <;> norm_num

private theorem swap_defect : weightDefect swap weight = swapDefect := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    norm_num [weightDefect, swap, weight, swapDefect, Matrix.mul_apply,
      Matrix.conjTranspose_apply, Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]

private theorem imaginary_defect : weightDefect sign imagWeight = imagDefect := by
  ext i j
  fin_cases i <;> fin_cases j <;>
    norm_num [weightDefect, sign, imagWeight, imagDefect, Matrix.mul_apply,
      Matrix.conjTranspose_apply, Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Complex.ext_iff]

private theorem swap_unitary : swap.conjTranspose * swap = 1 ∧ swap * swap.conjTranspose = 1 := by
  constructor <;> ext i j <;> fin_cases i <;> fin_cases j <;>
    norm_num [swap, Matrix.mul_apply, Matrix.conjTranspose_apply, Matrix.one_apply, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]

private theorem sign_unitary : sign.conjTranspose * sign = 1 ∧ sign * sign.conjTranspose = 1 := by
  constructor <;> ext i j <;> fin_cases i <;> fin_cases j <;>
    norm_num [sign, Matrix.diagonal, Matrix.mul_apply, Matrix.conjTranspose_apply,
      Matrix.one_apply, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]


private theorem swap_values (c : ℂ) :
    Matrix.trace (weight * density c) = c ∧
    Matrix.trace (weight * (swap * density c * swap.conjTranspose)) = 2 * c := by
  have hOld : Matrix.trace (weight * density c) = c := by
    simp [weight, density, Matrix.trace, Matrix.diag, Matrix.mul_apply,
      Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]
  have hD : Matrix.trace (swapDefect * density c) = c := by
    simp [swapDefect, density, Matrix.trace, Matrix.diag, Matrix.mul_apply,
      Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]
  have h := trace_change swap weight (density c)
  rw [swap_defect, hOld, hD] at h
  exact ⟨hOld, by linear_combination h⟩

private theorem density_bound (c : ℂ) (i j : Fin 9) : ‖density c i j‖ ≤ ‖c‖ := by
  simp only [density, Matrix.diagonal_apply]
  split_ifs <;> simp [norm_nonneg]

private theorem defect_bound (i j : Fin 9) : ‖weightDefect swap weight i j‖ ≤ 1 := by
  rw [swap_defect]
  simp only [swapDefect, Matrix.diagonal_apply]
  split_ifs <;> norm_num

private theorem zero_defect_control : weightDefect (1 : M) weight = 0 ∧
    Matrix.trace (weight * ((1 : M) * density 1 * (1 : M).conjTranspose)) = 1 := by
  constructor
  · simp [weightDefect]
  · simpa using (swap_values 1).1

private theorem zero_density_control :
    Matrix.trace (weight * (swap * (0 : M) * swap.conjTranspose)) = 0 ∧
    ‖Matrix.trace (weightDefect swap weight * (0 : M))‖ = 0 := by simp

private theorem swap_control :
    Matrix.trace (weight * density 1) = 1 ∧
    Matrix.trace (weight * (swap * density 1 * swap.conjTranspose)) = 2 ∧
    (∑ i, ∑ j, ‖weightDefect swap weight i j‖ * ‖density 1 j i‖) = 1 := by
  refine ⟨(swap_values 1).1, by simpa using (swap_values 1).2, ?_⟩
  rw [swap_defect]
  norm_num [swapDefect, density, Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]

private theorem scaled_density_control :
    Matrix.trace (weight * density 100) = 100 ∧
    Matrix.trace (weight * (swap * density 100 * swap.conjTranspose)) = 200 ∧
    (∑ i, ∑ j, ‖weightDefect swap weight i j‖ * ‖density 100 j i‖) = 100 := by
  refine ⟨(swap_values 100).1, by convert (swap_values 100).2 using 1 <;> norm_num, ?_⟩
  rw [swap_defect]
  norm_num [swapDefect, density, Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]

private theorem scaled_density_acceptance :
    |(Matrix.trace (weight * (swap * density 100 * swap.conjTranspose))).re -
      (Matrix.trace (weight * density 100)).re| ≤ 81 * 1 * 100 := by
  rw [(scaled_density_control).1, (scaled_density_control).2.1]
  norm_num

private theorem supplied_uniform_control :
    |(Matrix.trace (weight * (swap * density 100 * swap.conjTranspose))).re - 1 * 100| ≤ 8100 := by
  have h := abs_re_trace_change_le_fin9 swap weight (density 100) 1 100
    (by norm_num) (by norm_num) defect_bound (by
      intro i j
      simpa using density_bound 100 i j)
  rw [scaled_density_control.1] at h
  norm_num at h ⊢
  exact h

private theorem imaginary_values :
    Matrix.trace (imagWeight * imagDensity) = 3 ∧
    Matrix.trace (imagWeight * (sign * imagDensity * sign.conjTranspose)) = 1 := by
  have hOld : Matrix.trace (imagWeight * imagDensity) = 3 := by
    norm_num [imagWeight, imagDensity, outer, Matrix.trace, Matrix.diag, Matrix.mul_apply,
      Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Complex.ext_iff]
  have hD : Matrix.trace (imagDefect * imagDensity) = -2 := by
    norm_num [imagDefect, imagDensity, outer, Matrix.trace, Matrix.diag, Matrix.mul_apply,
      Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Complex.ext_iff]
  have h := trace_change sign imagWeight imagDensity
  rw [imaginary_defect, hOld, hD] at h
  exact ⟨hOld, by linear_combination h⟩

private theorem imaginary_entry_control :
    (∑ i, ∑ j, imagDefect i j * imagDensity j i) = -2 ∧
    (∑ i, ∑ j, imagDefect i j * imagDensity i j) = 2 ∧
    (∑ i, ∑ j, ‖imagDefect i j‖ * ‖imagDensity j i‖) = 2 := by
  norm_num [imagDefect, imagDensity, outer, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Complex.ext_iff]

private theorem reversed_index_acceptance :
    Matrix.trace (imagDefect * imagDensity) = ∑ i, ∑ j, imagDefect i j * imagDensity j i := by
  norm_num [imagDefect, imagDensity, outer, Matrix.trace, Matrix.diag, Matrix.mul_apply,
    Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Complex.ext_iff]

private theorem positive_tolerance_values :
    Matrix.trace (((1/100 : ℂ) • weight) * density 1) = 1/100 ∧
    Matrix.trace (((1/100 : ℂ) • weight) * (swap * density 1 * swap.conjTranspose)) = 1/50 := by
  simp only [Matrix.smul_mul, Matrix.trace_smul, smul_eq_mul]
  rw [(swap_values 1).1, (swap_values 1).2]
  norm_num

private theorem positive_tolerance_acceptance :
    (Matrix.trace (((1/100 : ℂ) • weight) * (swap * density 1 * swap.conjTranspose))).re -
      (Matrix.trace (((1/100 : ℂ) • weight) * density 1)).re = 1/100 := by
  rw [positive_tolerance_values.1, positive_tolerance_values.2]
  norm_num

private theorem positive_tolerance_bound :
    |(Matrix.trace (((1/100 : ℂ) • weight) * (swap * density 1 * swap.conjTranspose))).re -
      (Matrix.trace (((1/100 : ℂ) • weight) * density 1)).re| ≤ 81/100 := by
  rw [positive_tolerance_acceptance]
  norm_num

private theorem scaled_weight_psd : psd ((1/100 : ℂ) • weight) := by
  have h : (1/100 : ℂ) • weight = Matrix.diagonal
      (fun i => (((1/100 : ℝ) * (if i = 1 then 2 else 1)) : ℂ)) := by
    ext i j
    by_cases hij : i = j <;> simp [weight, Matrix.diagonal, hij]
  rw [h]
  simpa [apply_ite] using diagonal_psd
    (fun i => (1/100 : ℝ) * (if i = 1 then 2 else 1)) (by
      intro i
      dsimp only
      split <;> norm_num)

private theorem nonunitary_control :
    weightDefect (2 : M) (1 : M) = 3 ∧
    Matrix.trace ((1 : M) * density 1) = 1 ∧
    Matrix.trace ((1 : M) * ((2 : M) * density 1 * (2 : M).conjTranspose)) = 4 ∧
    (2 : M).conjTranspose * 2 ≠ 1 := by
  have hD : weightDefect (2 : M) (1 : M) = 3 := by norm_num [weightDefect]
  refine ⟨hD, ?_, ?_, ?_⟩
  · norm_num [density, Matrix.trace, Matrix.diag, Matrix.diagonal, Fin.sum_univ_succ]
  · norm_num [density, Matrix.trace, Matrix.diag, Matrix.diagonal, Matrix.mul_apply,
      Matrix.conjTranspose_apply, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, Matrix.ofNat_apply, Matrix.one_apply]
  · intro h
    have h00 := congrArg (fun A : M => A 0 0) h
    norm_num [Matrix.mul_apply, Matrix.conjTranspose_apply, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff,
      Matrix.ofNat_apply, Matrix.one_apply] at h00

private theorem empty_control (V W tau : Matrix (Fin 0) (Fin 0) ℂ) :
    Matrix.trace (W * (V * tau * V.conjTranspose)) - Matrix.trace (W * tau) = 0 := by simp


private theorem imaginary_budgets :
    (∀ i j, ‖weightDefect sign imagWeight i j‖ ≤ 1) ∧
    (∀ i j, ‖imagDensity i j‖ ≤ 1) := by
  rw [imaginary_defect]
  constructor <;> intro i j <;> fin_cases i <;> fin_cases j <;>
    norm_num [imagDefect, imagDensity, outer, Fin.ext_iff, -Fin.val_eq_zero_iff]

private theorem imaginary_uniform_control :
    |(Matrix.trace (imagWeight * (sign * imagDensity * sign.conjTranspose))).re -
      (Matrix.trace (imagWeight * imagDensity)).re| ≤ 81 := by
  simpa using abs_re_trace_change_le_fin9 sign imagWeight imagDensity 1 1
    (by norm_num) (by norm_num) imaginary_budgets.1 imaginary_budgets.2

private theorem scaled_defect : weightDefect swap ((1/100 : ℂ) • weight) =
    (1/100 : ℂ) • swapDefect := by
  simp [weightDefect, Matrix.mul_smul, Matrix.smul_mul, smul_sub, ← swap_defect]

private theorem positive_tolerance_budgets :
    (∀ i j, ‖weightDefect swap ((1/100 : ℂ) • weight) i j‖ ≤ 1/100) ∧
    (∀ i j, ‖density 1 i j‖ ≤ 1) := by
  constructor
  · intro i j
    rw [scaled_defect]
    simp only [Matrix.smul_apply, smul_eq_mul, norm_mul, norm_div, norm_one]
    have h := defect_bound i j
    rw [swap_defect] at h
    norm_num at *
    nlinarith
  · intro i j
    simpa using density_bound 1 i j

private theorem positive_tolerance_supplied_control :
    |(Matrix.trace (((1/100 : ℂ) • weight) * (swap * density 1 * swap.conjTranspose))).re -
      (Matrix.trace (((1/100 : ℂ) • weight) * density 1)).re| ≤ 81/100 := by
  convert abs_re_trace_change_le_fin9 swap ((1/100 : ℂ) • weight) (density 1) (1/100) 1
    (by norm_num) (by norm_num) positive_tolerance_budgets.1 positive_tolerance_budgets.2 using 1 <;>
    norm_num

private theorem positive_tolerance_sparse_control :
    (∑ i, ∑ j, ‖weightDefect swap ((1/100 : ℂ) • weight) i j‖ * ‖density 1 j i‖) = 1/100 := by
  rw [scaled_defect]
  norm_num [swapDefect, density, Matrix.diagonal, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff, norm_div]

private theorem nonunitary_uniform_control :
    |(Matrix.trace ((1 : M) * ((2 : M) * density 1 * (2 : M).conjTranspose))).re -
      (Matrix.trace ((1 : M) * density 1)).re| ≤ 243 := by
  rw [nonunitary_control.2.1, nonunitary_control.2.2.1]
  norm_num

private theorem nonunitary_budgets :
    (∀ i j : Fin 9, ‖weightDefect (2 : M) (1 : M) i j‖ ≤ 3) ∧
    (∑ i, ∑ j, ‖weightDefect (2 : M) (1 : M) i j‖ * ‖density 1 j i‖) = 3 := by
  rw [nonunitary_control.1]
  constructor
  · intro i j
    simp only [Matrix.ofNat_apply]
    split_ifs <;> norm_num
  · norm_num [density, Matrix.diagonal, Matrix.ofNat_apply, Fin.sum_univ_succ, Fin.ext_iff, -Fin.val_eq_zero_iff]


#print axioms weightDefect
#print axioms trace_change
#print axioms trace_mul_entries
#print axioms norm_trace_mul_le_entries
#print axioms norm_trace_change_le_supplied
#print axioms abs_re_trace_change_le_fin9
#print axioms trace_change_zero_of_defect_zero
#print axioms abs_re_normalization_error_le_fin9
#print axioms M
#print axioms quadratic
#print axioms psd
#print axioms outer
#print axioms outer_psd
#print axioms diagonal_psd
#print axioms add_psd
#print axioms swap
#print axioms weight
#print axioms density
#print axioms sign
#print axioms imagWeight
#print axioms imagDensity
#print axioms imagDefect
#print axioms swapDefect
#print axioms weight_psd
#print axioms density_psd
#print axioms imagDensity_psd
#print axioms imagWeight_psd
#print axioms swap_defect
#print axioms imaginary_defect
#print axioms swap_unitary
#print axioms sign_unitary
#print axioms swap_values
#print axioms density_bound
#print axioms defect_bound
#print axioms zero_defect_control
#print axioms zero_density_control
#print axioms swap_control
#print axioms scaled_density_control
#print axioms scaled_density_acceptance
#print axioms supplied_uniform_control
#print axioms imaginary_values
#print axioms imaginary_entry_control
#print axioms reversed_index_acceptance
#print axioms positive_tolerance_values
#print axioms positive_tolerance_acceptance
#print axioms positive_tolerance_bound
#print axioms scaled_weight_psd
#print axioms nonunitary_control
#print axioms empty_control
#print axioms imaginary_budgets
#print axioms imaginary_uniform_control
#print axioms scaled_defect
#print axioms positive_tolerance_budgets
#print axioms positive_tolerance_supplied_control
#print axioms positive_tolerance_sparse_control
#print axioms nonunitary_uniform_control
#print axioms nonunitary_budgets

end SourceLaw.ColourSingletGateway.WeightDefect
