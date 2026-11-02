# Notation clean-up in surprisals_R1.qmd

Scheme: true model ($F, f, S, s_i, G, p_i$); working model with tildes
($\widetilde F, \tilde f, \widetilde S, \tilde s_i, \widetilde G$); estimated
tail probabilities with hats ($\widehat{\mathbb P}_n$, GPD fit, $\hat p_i$).

- [x] Intro (lines 140-149): working model $\widetilde F$, $\tilde s_i$, $\hat p_i$; fix integral in line 144
- [x] Sec 3 + Lemma + appendix proof: $\widehat F, \widehat f, \widehat S \to \widetilde F, \tilde f, \widetilde S$
- [x] Sec 4 (line 184): tail proportion stays $\beta$; GPD location is the threshold $u$; GPD CDF $P \to H_\xi$; scale $\omega$ (also $\omega(u)$ in thm-gpd and appendix)
- [x] Sec 4 (lines 186-224): $p \to \tilde f$, theorem stated for $\widetilde S$, $G \to \widetilde G$ on line 224
- [x] Line 202/204: $t_p \to t_k$; Gaussian example uses $\tilde f$, $\widetilde S = c + Y^2/2$
- [x] Appendix: note that $S$ is generic there
- [x] Render and check the PDF

## Review
All edits made; `tar_make(paper)` renders surprisals_jcgs.pdf cleanly, no
unresolved refs, tildes/hats display correctly. GPD description now matches
weird:::surprisal_gpd_prob (location fixed at the sample quantile).
Left alone: Sec 5 (conditional) still uses $f$/$f_Z$ for the model;
regression coefficients $\beta_0,\beta_1$ (OK per Rob). "Fréchet" now accented throughout.

# Experiment 3: inlying anomalies in bimodal data

- [x] R/expt3.R, targets, section 5.3 in surprisals_R1.qmd
- [x] Render and check

## Review
Sim (500 reps, alpha=0.01): detection of inliers 0.88 (empirical), 0.96 (GPD), 0 (robust z); false anomaly rate <= 0.003. Paper renders, no unresolved refs.

# EVT diagnostics appendix (Reviewer comment 5)

Hand-coded ggplot2 diagnostics; GPD fits via evd::fpot with the same threshold
rule as weird:::surprisal_gpd_prob (type-8 quantile, location fixed at u).

- [x] Refactor R/fr_mortality.R: `hampel_surprisals()` returns s; `hampel_anomalies()` uses it
- [x] R/evt_diagnostics.R: GPD fit at given beta; threshold sweep (u, n_u, xi, modified scale, CIs); mean residual life; QQ plot
- [x] French mortality: random sample of series (MRL, stability, QQ) + summaries across all 184 series (xi distribution, stability band, pooled QQ of transformed exceedances)
- [x] Cricket and Old Faithful: MRL, stability, QQ
- [x] targets for the above; `surprisals_appendix.qmd` (jasa-pdf) rendered via tar_quarto
- [x] Render and check the PDF
- [x] Update "TBA" in responses.tex to point to the supplement (simulation-threshold justification left as TBA)

## Review
Supplement `surprisals_supplement.qmd` renders (9 pp) via `tar_make(supplement)`.
Fits reproduce weird's p_gpd exactly. Exact exceedances: 18 per mortality series
(172 series x 184 yrs), 321 cricket, 210 Old Faithful.
Findings: cricket xi stable (0.16-0.29); Old Faithful xi drifts down with beta,
so 0.1 is about the largest supported; mortality xi median 0.86, 79/172 > 1,
8 non-converged fits; pooled residuals below bootstrap band above ~94th pct
(fitted tails conservative). Mortality QQ panels switched to exponential scale.
responses.tex found empty (0 bytes, 2 Nov 12:16); recovered copy of 30 Oct 16:13
from Positron local history saved to scratchpad, not restored.

# French mortality: t(4) surprisals and pooled tail estimation

- [x] R/fr_mortality.R: robust z-scores, t(4) surprisals of standardised residuals (NA at window ends), pooled tail probabilities
- [x] _targets.R: fr_anomalies from pooled surprisals; replace per-series EVT targets with one pooled diagnostic figure
- [x] R/evt_diagnostics.R: drop per-series French functions
- [x] Paper Section 6.1: method, events list, empirical vs GPD paragraph
- [x] Supplement: French section for the pooled fit
- [x] Responses: sample-size and Section 6.1 replies
- [x] tar_make, check figures and PDFs

## Review
t(4) surprisals of the standardised residuals, pooled across all 172 series (n = 29,240,
2,924 exceedances at beta = 0.1). GPD and empirical approximations find the same 17
sex-year combinations; the same years for beta 0.03-0.1. Per-series shape median
fell from 0.97 to -0.05. Pooled GPD fit is poor (shape not stable, overstates the far
tail), reported in the supplement with a threshold-sensitivity table. Old per-series
targets pruned. tar_make builds paper, supplement and responses with no unresolved refs.

# Remaining AE comments and error fixes (2 Nov, while Rob is away)

One commit per change, no push.

- [x] Fix Hampel false anomaly rate formula (tau / Phi^{-1}(0.75) should be tau * Phi^{-1}(0.75))
- [x] Sec 3 intro: theory is about threshold excesses, not the maximum
- [x] Discussion: GPD approximation also needs tail ordering; remove "large n implies correct ordering"; F -> F-tilde
- [x] AE(5): threshold sensitivity for the simulations (supplement), Discussion guidance, response
- [x] AE(7): dependence (paper paragraph + response)
- [x] AE(8): robust estimation response
- [x] AE(9): which tail is targeted in Sec 4 + response
- [x] Closing AE comment: short response
- [x] tar_make: paper, supplement, responses build cleanly

## Review
10 commits (7aa37d7..5516569), not pushed. Full tar_make builds paper, supplement
and responses; no unresolved refs, no TBA left. Threshold study (500 reps):
alpha=0.01 rates 0.0098-0.0116 for beta 0.05-0.2; alpha=0.001 beta=0.2 with Normal
assumed density gives 0.00035 at n=5000. French surprisals: median lag-1 acf 0.21,
P(exceed next yr | exceed) = 0.25. Not done: an experiment where Assumption 2.1
clearly fails, and a robust-distance comparison (AE 8) -- left to Rob.
