# EVT diagnostics for the GPD approximation (Reviewer comment 5)
# Fits use the same threshold rule as weird:::surprisal_gpd_prob:
# u is the type-8 sample quantile at 1 - beta, and the GPD location is fixed at u.

# Fit a GPD to excesses, as in weird:::surprisal_gpd_prob: the excesses are
# divided by their median so the optimiser converges when the scale is large,
# and the scale estimate (and its variance) are mapped back.
fit_gpd_excess <- function(excess, std.err = TRUE) {
  c <- stats::median(excess)
  # Convergence is recorded rather than warned about
  fit <- suppressWarnings(tryCatch(
    evd::fpot(excess / c, threshold = 0, std.err = std.err),
    error = function(e) evd::fpot(excess / c, threshold = 0, std.err = FALSE)
  ))
  fit$estimate["scale"] <- fit$estimate["scale"] * c
  if (!is.null(fit$var.cov)) {
    D <- diag(c(c, 1))
    fit$var.cov <- D %*% fit$var.cov %*% D
  }
  fit
}

# Fit a GPD to the surprisals above the 100(1-beta)% quantile
fit_surprisal_gpd <- function(s, beta = 0.1) {
  u <- unname(stats::quantile(s, prob = 1 - beta, type = 8, na.rm = TRUE))
  s <- s[is.finite(s)]
  excess <- s[s > u] - u
  fit <- fit_gpd_excess(excess)
  est <- fit$estimate
  V <- fit$var.cov
  if (is.null(V)) {
    V <- matrix(NA_real_, 2, 2)
  }
  # Modified scale omega - xi u does not depend on u if the GPD holds above u
  mod_scale <- est["scale"] - est["shape"] * u
  mod_scale_se <- sqrt(V[1, 1] - 2 * u * V[1, 2] + u^2 * V[2, 2])
  list(
    beta = beta,
    u = u,
    n_exceed = length(excess),
    excess = excess,
    scale = unname(est["scale"]),
    shape = unname(est["shape"]),
    shape_se = unname(sqrt(V[2, 2])),
    mod_scale = unname(mod_scale),
    mod_scale_se = unname(mod_scale_se),
    converged = fit$convergence == "successful"
  )
}

# Refit over a range of thresholds
gpd_threshold_sweep <- function(s, betas = seq(0.05, 0.3, by = 0.01)) {
  purrr::map(betas, \(b) fit_surprisal_gpd(s, b)) |>
    purrr::map(\(f) {
      tibble(
        beta = f$beta,
        u = f$u,
        n_exceed = f$n_exceed,
        shape = f$shape,
        shape_se = f$shape_se,
        mod_scale = f$mod_scale,
        mod_scale_se = f$mod_scale_se
      )
    }) |>
    purrr::list_rbind()
}

# Mean excess over a grid of thresholds
mean_residual_life <- function(s, probs = seq(0.5, 0.98, by = 0.005)) {
  s <- s[is.finite(s)]
  u <- unique(stats::quantile(s, prob = probs, type = 8, names = FALSE))
  purrr::map(u, \(ui) {
    e <- s[s > ui] - ui
    tibble(u = ui, mean_excess = mean(e), se = stats::sd(e) / sqrt(length(e)))
  }) |>
    purrr::list_rbind() |>
    filter(is.finite(se))
}

# Exceedances transformed to standard exponential under the fitted GPD
gpd_exponential_residuals <- function(fit) {
  -log(evd::pgpd(
    fit$excess,
    scale = fit$scale,
    shape = fit$shape,
    lower.tail = FALSE
  ))
}

# Plots -----------------------------------------------------------------

plot_mrl <- function(s, beta = 0.1, title = NULL) {
  u0 <- stats::quantile(s, prob = 1 - beta, type = 8, na.rm = TRUE)
  mean_residual_life(s) |>
    ggplot(aes(x = u, y = mean_excess)) +
    geom_ribbon(
      aes(ymin = mean_excess - 1.96 * se, ymax = mean_excess + 1.96 * se),
      fill = "grey85"
    ) +
    geom_line() +
    geom_vline(xintercept = u0, linetype = "dashed", colour = "#c1653a") +
    labs(x = "Threshold u", y = "Mean excess", title = title)
}

plot_stability <- function(s, betas = seq(0.05, 0.3, by = 0.01), beta = 0.1) {
  sweep <- gpd_threshold_sweep(s, betas)
  sweep |>
    tidyr::pivot_longer(
      c(shape, mod_scale),
      names_to = "parameter",
      values_to = "estimate"
    ) |>
    mutate(
      se = if_else(parameter == "shape", shape_se, mod_scale_se),
      parameter = factor(
        parameter,
        levels = c("shape", "mod_scale"),
        labels = c("Shape~xi", "Modified~scale~omega - xi*u")
      )
    ) |>
    ggplot(aes(x = beta, y = estimate)) +
    geom_ribbon(
      aes(ymin = estimate - 1.96 * se, ymax = estimate + 1.96 * se),
      fill = "grey85"
    ) +
    geom_line() +
    geom_point(size = 0.8) +
    geom_vline(xintercept = beta, linetype = "dashed", colour = "#c1653a") +
    facet_wrap(~parameter, scales = "free_y", labeller = label_parsed) +
    labs(x = expression(beta), y = "Estimate")
}

plot_gpd_qq <- function(fit, title = NULL) {
  n <- fit$n_exceed
  tibble(
    empirical = sort(fit$excess) + fit$u,
    theoretical = fit$u +
      evd::qgpd(ppoints(n), scale = fit$scale, shape = fit$shape)
  ) |>
    ggplot(aes(x = theoretical, y = empirical)) +
    geom_abline(colour = "grey50") +
    geom_point() +
    labs(x = "Fitted GPD quantile", y = "Observed surprisal", title = title)
}

# Exceedances on the standard exponential scale, so heavy tails do not
# swamp the plot
plot_exp_qq <- function(fit, title = NULL) {
  r <- sort(gpd_exponential_residuals(fit))
  tibble(empirical = r, theoretical = stats::qexp(ppoints(length(r)))) |>
    ggplot(aes(x = theoretical, y = empirical)) +
    geom_abline(colour = "grey50") +
    geom_point() +
    labs(
      x = "Standard exponential quantile",
      y = "Transformed exceedance",
      title = title
    )
}

# Cricket and Old Faithful ----------------------------------------------

of_surprisals <- function(oldfaithful, gmm) {
  oldfaithful |>
    select(duration, waiting) |>
    weird::surprisals(distribution = gmm)
}

evt_diagnostic_figure <- function(s, beta = 0.1) {
  fit <- fit_surprisal_gpd(s, beta)
  patchwork::wrap_plots(
    plot_mrl(s, beta),
    plot_gpd_qq(fit),
    plot_stability(s, beta = beta),
    design = "AB\nCC"
  )
}

# French mortality ------------------------------------------------------

fr_surprisals <- function(fr_mortality, bandwidth = 7) {
  fr_mortality |>
    arrange(Sex, Age, Year) |>
    group_by(Sex, Age) |>
    mutate(s = hampel_surprisals(Mortality, bandwidth)) |>
    ungroup()
}

# Fit at beta = 0.1 and the threshold sweep for every series
fr_gpd_summary <- function(fr_surprisals, betas = seq(0.05, 0.3, by = 0.01)) {
  fr_surprisals |>
    group_by(Sex, Age) |>
    summarise(
      fit = list(fit_surprisal_gpd(s, 0.1)),
      sweep = list(gpd_threshold_sweep(s, betas)),
      .groups = "drop"
    ) |>
    mutate(
      n_exceed = purrr::map_int(fit, "n_exceed"),
      converged = purrr::map_lgl(fit, "converged"),
      shape = purrr::map_dbl(fit, "shape"),
      scale = purrr::map_dbl(fit, "scale"),
      resid = purrr::map(fit, gpd_exponential_residuals),
      # Kolmogorov-Smirnov p-value of the exponential residuals
      ks_p = purrr::map_dbl(resid, \(r) stats::ks.test(r, "pexp")$p.value)
    )
}

# A random sample of series, each with MRL, QQ and stability plots
fr_sample_series <- function(fr_surprisals, k = 4, seed = 2026) {
  set.seed(seed)
  fr_surprisals |>
    distinct(Sex, Age) |>
    slice_sample(n = k) |>
    arrange(Sex, Age)
}

fr_sample_figure <- function(fr_surprisals, sample_series, beta = 0.1) {
  purrr::pmap(sample_series, \(Sex, Age) {
    s <- fr_surprisals$s[
      fr_surprisals$Sex == Sex & fr_surprisals$Age == Age
    ]
    fit <- fit_surprisal_gpd(s, beta)
    lab <- sprintf("%s, age %d", Sex, Age)
    sweep <- gpd_threshold_sweep(s)
    list(
      plot_mrl(s, beta, title = lab),
      plot_exp_qq(fit, title = lab),
      sweep |>
        ggplot(aes(x = beta, y = shape)) +
        geom_ribbon(
          aes(ymin = shape - 1.96 * shape_se, ymax = shape + 1.96 * shape_se),
          fill = "grey85"
        ) +
        geom_line() +
        geom_vline(
          xintercept = beta,
          linetype = "dashed",
          colour = "#c1653a"
        ) +
        labs(x = expression(beta), y = expression(xi), title = lab)
    )
  }) |>
    purrr::list_flatten() |>
    patchwork::wrap_plots(ncol = 3)
}

# Shape estimates at beta = 0.1 across all series, by age and sex
fr_shape_figure <- function(fr_gpd_summary) {
  fr_gpd_summary |>
    ggplot(aes(x = Age, y = shape, colour = Sex)) +
    geom_hline(yintercept = 0, colour = "grey50") +
    geom_point() +
    scale_colour_manual(values = c(Female = "#c1653a", Male = "#478cb2")) +
    labs(y = "Estimated shape")
}

# Distribution of shape estimates across series as the threshold varies
fr_stability_figure <- function(fr_gpd_summary, beta = 0.1) {
  fr_gpd_summary |>
    select(Sex, Age, sweep) |>
    tidyr::unnest(sweep, names_sep = "_") |>
    group_by(sweep_beta) |>
    summarise(
      q10 = stats::quantile(sweep_shape, 0.1, na.rm = TRUE),
      q25 = stats::quantile(sweep_shape, 0.25, na.rm = TRUE),
      q50 = stats::median(sweep_shape, na.rm = TRUE),
      q75 = stats::quantile(sweep_shape, 0.75, na.rm = TRUE),
      q90 = stats::quantile(sweep_shape, 0.9, na.rm = TRUE)
    ) |>
    ggplot(aes(x = sweep_beta)) +
    geom_ribbon(aes(ymin = q10, ymax = q90), fill = "grey85") +
    geom_ribbon(aes(ymin = q25, ymax = q75), fill = "grey65") +
    geom_line(aes(y = q50)) +
    geom_hline(yintercept = 0, colour = "grey50") +
    geom_vline(xintercept = beta, linetype = "dashed", colour = "#c1653a") +
    labs(x = expression(beta), y = "Estimated shape")
}

# Pooled QQ plot of exponential residuals from all series. Residuals from
# GPDs fitted to only a few exceedances have lighter upper tails than the
# exponential, so the reference band is a parametric bootstrap: each series
# is simulated from its fitted GPD, refitted, and the residuals pooled.
fr_pooled_qq_figure <- function(fr_gpd_summary, nboot = 50, seed = 2026) {
  pooled_quantiles <- function(resid) sort(unlist(resid))
  observed <- pooled_quantiles(fr_gpd_summary$resid)
  set.seed(seed)
  boot <- replicate(nboot, {
    purrr::map(fr_gpd_summary$fit, \(f) {
      x <- evd::rgpd(f$n_exceed, scale = f$scale, shape = f$shape)
      refit <- fit_gpd_excess(x, std.err = FALSE)$estimate
      -log(evd::pgpd(
        x,
        scale = refit["scale"],
        shape = refit["shape"],
        lower.tail = FALSE
      ))
    }) |>
      pooled_quantiles()
  })
  tibble(
    theoretical = stats::qexp(ppoints(length(observed))),
    empirical = observed,
    lo = apply(boot, 1, stats::quantile, 0.025),
    hi = apply(boot, 1, stats::quantile, 0.975)
  ) |>
    ggplot(aes(x = theoretical)) +
    geom_ribbon(aes(ymin = lo, ymax = hi), fill = "grey80") +
    geom_abline(colour = "grey50") +
    geom_point(aes(y = empirical), alpha = 0.3) +
    labs(x = "Standard exponential quantile", y = "Transformed exceedance")
}
