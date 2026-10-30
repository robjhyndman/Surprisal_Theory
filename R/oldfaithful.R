# Old Faithful eruptions: bivariate Gaussian mixture model

fit_of_gmm <- function(oldfaithful) {
  set.seed(2)
  oldfaithful |>
    select(duration, waiting) |>
    mclust::Mclust(verbose = FALSE) |>
    weird::dist_mclust()
}

find_of_anomalies <- function(oldfaithful, gmm, alpha = 0.01) {
  oldfaithful |>
    mutate(
      p_gpd = weird::surprisals_prob(
        pick(duration, waiting),
        distribution = gmm,
        approximation = "gpd"
      ),
      p_emp = weird::surprisals_prob(
        pick(duration, waiting),
        distribution = gmm,
        approximation = "empirical"
      ),
      Flagged = case_when(
        p_gpd <= alpha & p_emp <= alpha ~ "Both",
        p_gpd <= alpha ~ "GPD only",
        p_emp <= alpha ~ "Empirical only",
        TRUE ~ "Neither"
      ) |>
        factor(levels = c("Neither", "Empirical only", "GPD only", "Both"))
    )
}

create_of_plot <- function(of_anomalies, gmm) {
  # Evaluate the density on a grid wider than the data, so that the
  # contours are not cut off at the edge of the plot
  grid <- tidyr::expand_grid(
    x = seq(-50, 400, length.out = 201),
    y = seq(2000, 8000, length.out = 201)
  )
  grid$density <- density(gmm, at = as.matrix(grid))[[1]]
  of_anomalies |>
    arrange(Flagged) |>
    ggplot(aes(x = duration, y = waiting)) +
    geom_point(aes(colour = Flagged, shape = Flagged), alpha = 0.8) +
    geom_contour(
      data = grid,
      aes(x = x, y = y, z = density),
      breaks = sort(weird::hdr_table(gmm, prob = c(0.5, 0.9, 0.99))$density),
      colour = "grey40", linewidth = 0.3
    ) +
    scale_colour_manual(
      values = c(
        Neither = "grey70",
        `Empirical only` = "#0072B2",
        `GPD only` = "#009E73",
        Both = "#D55E00"
      )
    ) +
    coord_cartesian(
      xlim = range(of_anomalies$duration) + c(-10, 10),
      ylim = range(of_anomalies$waiting) + c(-200, 200)
    ) +
    labs(x = "Duration (seconds)", y = "Waiting time (seconds)") +
    theme(legend.position = "bottom")
}
