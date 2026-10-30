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
