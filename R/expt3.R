# Experiment 3: inlying anomalies in bimodal data

# Mixture used to generate the "normal" observations
expt3_mu <- c(-4, 4)
expt3_sd <- 1

expt3_dist_true <- function() {
  distributional::dist_mixture(
    distributional::dist_normal(expt3_mu[1], expt3_sd),
    distributional::dist_normal(expt3_mu[2], expt3_sd),
    weights = c(0.5, 0.5)
  )
}

# Two-component Gaussian mixture fitted by EM (mclust)
expt3_dist_fitted <- function(y) {
  fit <- mclust::Mclust(y, G = 2, verbose = FALSE)
  sd <- sqrt(fit$parameters$variance$sigmasq)
  if (length(sd) == 1L) {
    sd <- rep(sd, 2)
  }
  distributional::dist_mixture(
    distributional::dist_normal(fit$parameters$mean[1], sd[1]),
    distributional::dist_normal(fit$parameters$mean[2], sd[2]),
    weights = fit$parameters$pro
  )
}

# Local outlier factor, with the k nearest neighbours set to 5% of n.
# LOF gives a score rather than a probability, so we convert it to the
# proportion of observations with a score at least as large.
lof_prob <- function(y) {
  score <- dbscan::lof(matrix(y), minPts = ceiling(0.05 * length(y)))
  rank(-score, ties.method = "min") / length(y)
}

# Hampel identifier: robust distance |y - median| / MAD, calibrated to a
# Normal distribution as in equation (3). R's mad() already includes the
# factor 1/qnorm(0.75), so this is the Normal tail probability of the distance.
hampel_prob <- function(y) {
  2 * (1 - pnorm(abs(y - median(y)) / mad(y)))
}

expt3_data <- function(n = 1000, n_anom = 10) {
  k <- sample(1:2, n - n_anom, replace = TRUE)
  tibble(
    y = c(rnorm(n - n_anom, expt3_mu[k], expt3_sd), rnorm(n_anom, 0, 0.5)),
    anomaly = rep(c(FALSE, TRUE), c(n - n_anom, n_anom))
  )
}

expt3_probs <- function(y) {
  d_true <- expt3_dist_true()
  d_fit <- expt3_dist_fitted(y)
  tibble(
    y = y,
    `Empirical (true mixture)` = weird::surprisals_prob(
      y,
      distribution = d_true,
      approximation = "empirical"
    ),
    `GPD (true mixture)` = weird::surprisals_prob(
      y,
      distribution = d_true,
      approximation = "gpd"
    ),
    `Empirical (fitted mixture)` = weird::surprisals_prob(
      y,
      distribution = d_fit,
      approximation = "empirical"
    ),
    `GPD (fitted mixture)` = weird::surprisals_prob(
      y,
      distribution = d_fit,
      approximation = "gpd"
    ),
    `LOF` = lof_prob(y),
    `Hampel identifier` = hampel_prob(y)
  )
}

# One illustrative data set
get_expt3_example <- function(n = 1000, n_anom = 10) {
  dat <- expt3_data(n, n_anom)
  bind_cols(dat["anomaly"], expt3_probs(dat$y))
}

# Repeated simulations: detection rate for injected inliers and
# false anomaly rate for the remaining observations
get_expt3_sim <- function(n = 1000, n_anom = 10, nrep = 500, alpha = 0.01) {
  purrr::map_dfr(seq(nrep), function(rep) {
    get_expt3_example(n, n_anom) |>
      tidyr::pivot_longer(-c(y, anomaly), names_to = "Method", values_to = "p") |>
      group_by(Method) |>
      summarise(
        `Detection rate` = mean(p[anomaly] <= alpha),
        `False anomaly rate` = mean(p[!anomaly] <= alpha),
        .groups = "drop"
      ) |>
      mutate(rep = rep)
  })
}

create_fig_expt3 <- function(example, alpha = 0.01) {
  example |>
    tidyr::pivot_longer(
      -c(y, anomaly),
      names_to = "Method",
      values_to = "p"
    ) |>
    mutate(
      Method = factor(Method, levels = unique(Method)),
      Status = case_when(
        p <= alpha & anomaly ~ "Flagged: inlying anomaly",
        p <= alpha ~ "Flagged: other",
        anomaly ~ "Missed anomaly",
        TRUE ~ "Not flagged"
      )
    ) |>
    ggplot(aes(x = y, y = 0, col = Status, shape = Status)) +
    geom_jitter(height = 0.4, width = 0, alpha = 0.7) +
    facet_wrap(~Method, ncol = 1) +
    scale_colour_manual(
      values = c(
        "Flagged: inlying anomaly" = "#D55E00",
        "Flagged: other" = "#CC79A7",
        "Missed anomaly" = "#0072B2",
        "Not flagged" = "grey70"
      )
    ) +
    labs(x = "y", y = NULL) +
    theme(
      legend.position = "bottom",
      axis.text.y = element_blank(),
      axis.ticks.y = element_blank()
    )
}

create_tab_expt3 <- function(sim) {
  sim |>
    group_by(Method) |>
    summarise(
      `Detection rate` = mean(`Detection rate`),
      `False anomaly rate` = mean(`False anomaly rate`),
      .groups = "drop"
    ) |>
    mutate(Method = factor(Method, levels = unique(sim$Method))) |>
    arrange(Method) |>
    # LaTeX tabular so Quarto places it in a float, not a page-breaking longtable
    knitr::kable(format = "latex", digits = 3, booktabs = TRUE, linesep = "")
}
