library(weird)

get_expt1_prob <- function(y) {
  tibble(
    y = y,
    p = surprisals_prob(y, distribution = dist_normal()),
    p_emp = surprisals_prob(
      y,
      distribution = dist_normal(),
      approximation = "empirical"
    ),
    p_gpd = surprisals_prob(
      y,
      distribution = dist_normal(),
      approximation = "gpd"
    ),
    pt = surprisals_prob(y, distribution = dist_student_t(4)),
    pt_emp = surprisals_prob(
      y,
      distribution = dist_student_t(4),
      approximation = "empirical"
    ),
    pt_gpd = surprisals_prob(
      y,
      distribution = dist_student_t(4),
      approximation = "gpd"
    )
  )
}

create_fig_expt1 <- function(norm, t4, t1) {
  data_levels <- c("Data: Normal", "Data: t(4)", "Data: t(1)")
  probs <- bind_rows(
    norm |>
      get_expt1_prob() |>
      mutate(Model = data_levels[1], true = 2 * pnorm(-abs(y))),
    t4 |>
      get_expt1_prob() |>
      mutate(Model = data_levels[2], true = 2 * pt(-abs(y), df = 4)),
    t1 |>
      get_expt1_prob() |>
      mutate(Model = data_levels[3], true = 2 * pt(-abs(y), df = 1))
  ) |>
    mutate(Model = factor(Model, levels = data_levels)) |>
    filter(y > 2.5)
  estimate_levels <- c("True", "Assumed distribution", "Empirical distribution", "GPD")
  estimate_colours <- c("black", scales::hue_pal()(3))
  names(estimate_colours) <- estimate_levels
  probs |>
    tidyr::pivot_longer(
      p:pt_gpd,
      names_to = "Estimate",
      values_to = "Probability"
    ) |>
    mutate(
      Distribution = if_else(
        Estimate %in% c("p", "p_emp", "p_gpd"),
        "Normal",
        "t(4)"
      ),
      Estimate = factor(
        Estimate,
        levels = c("p", "pt", "p_emp", "pt_emp", "p_gpd", "pt_gpd"),
        labels = estimate_levels[c(2, 2, 3, 3, 4, 4)]
      )
    ) |>
    ggplot(aes(x = y, y = Probability, col = Estimate, lty = Distribution)) +
    geom_line(
      data = probs,
      aes(x = y, y = true, col = "True"),
      inherit.aes = FALSE,
      linewidth = 1
    ) +
    geom_line() +
    facet_wrap(~Model, scales = "free_x") +
    coord_cartesian(ylim = c(0, 0.08)) +
    scale_colour_manual(values = estimate_colours, breaks = estimate_levels) +
    labs(
      y = "Probability",
      lty = latex2exp::TeX("Assumed distribution $\\widetilde{\\textit{f}}$"),
      col = latex2exp::TeX("Surprisal probability $\\hat{\\textit{p}}$")
    ) +
    guides(lty = guide_legend(order = 1), col = guide_legend(order = 2)) +
    theme(legend.position = "bottom", legend.box = "vertical")
}
