# Sensitivity of the GPD approximation to the threshold (beta) in the
# bivariate Gamma experiment (Section 5.2). Same data and assumed
# densities as get_expt2_prob_single().

expt2_surprisals <- function(n) {
  data <- matrix(rgamma(2 * n, 2, 2), n, 2)
  df <- 4
  list(
    Gamma22 = -dgamma(data[, 1], 2, 2, log = TRUE) -
      dgamma(data[, 2], 2, 2, log = TRUE),
    Normal = -dnorm(data[, 1], 1, 1 / sqrt(2), log = TRUE) -
      dnorm(data[, 2], 1, 1 / sqrt(2), log = TRUE),
    t = -dt(data[, 1], df = df, ncp = 1 - 3 / (4 * df - 1), log = TRUE) -
      dt(data[, 2], df = df, ncp = 1 - 3 / (4 * df - 1), log = TRUE),
    Gamma11 = -dgamma(data[, 1], 1, 1, log = TRUE) -
      dgamma(data[, 2], 1, 1, log = TRUE)
  )
}

get_expt2_threshold <- function(
  n = c(200, 1000, 5000),
  beta = c(0.05, 0.1, 0.2),
  alpha = c(0.01, 0.001),
  nrep = 500
) {
  purrr::pmap_dfr(
    tidyr::expand_grid(n = n, rep = seq(nrep)),
    function(n, rep) {
      s <- expt2_surprisals(n)
      tidyr::expand_grid(Density = names(s), beta = beta) |>
        mutate(
          p = purrr::map2(
            Density,
            beta,
            \(d, b) suppressWarnings(weird:::surprisal_gpd_prob(s[[d]], b))
          )
        ) |>
        tidyr::expand_grid(alpha = alpha) |>
        mutate(
          rate = purrr::map2_dbl(p, alpha, \(p, a) mean(p <= a)),
          n = n,
          rep = rep
        ) |>
        select(-p)
    }
  )
}

create_tab_expt2_threshold <- function(expt2_threshold) {
  expt2_threshold |>
    group_by(alpha, n, Density, beta) |>
    summarise(rate = mean(rate), .groups = "drop") |>
    mutate(
      Density = factor(
        Density,
        levels = c("Gamma22", "Normal", "t", "Gamma11"),
        labels = c("Gamma(2,2)", "Normal", "t(4)", "Exponential")
      ),
      beta = sprintf("$\\beta = %.2f$", beta)
    ) |>
    tidyr::pivot_wider(names_from = beta, values_from = rate) |>
    arrange(desc(alpha), n, Density)
}
