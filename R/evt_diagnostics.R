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

evt_diagnostic_figure <- function(
  s,
  beta = 0.1,
  betas = seq(0.05, 0.3, by = 0.01)
) {
  fit <- fit_surprisal_gpd(s, beta)
  patchwork::wrap_plots(
    plot_mrl(s, beta),
    plot_gpd_qq(fit),
    plot_stability(s, betas = betas, beta = beta),
    design = "AB\nCC"
  )
}
