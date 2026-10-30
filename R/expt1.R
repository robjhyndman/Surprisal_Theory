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

create_fig_expt1 <- function(norm, t4) {
  bind_rows(
    norm |> get_expt1_prob() |> mutate(Model = "Normal"),
    t4 |> get_expt1_prob() |> mutate(Model = "t(4)")
  ) |>
    filter(y > 2.5) |>
    tidyr::pivot_longer(
      p:pt_gpd,
      names_to = "Estimate",
      values_to = "Probability"
    ) |>
    mutate(
      Distribution = if_else(
        Estimate %in% c("p", "p_emp", "p_gdp"),
        "Normal",
        "t(4)"
      ),
      Estimate = factor(
        Estimate,
        levels = c("p", "pt", "p_emp", "pt_emp", "p_gpd", "pt_gpd"),
        labels = c(
          "Assumed distribution",
          "Assumed distribution",
          "Empirical distribution",
          "Empirical distribution",
          "GPD",
          "GPD"
        )
      )
    ) |>
    ggplot(aes(x = y, y = Probability, col = Estimate, lty = Distribution)) +
    geom_line() +
    facet_wrap(~Model, scales = "free_x") +
    guides(lty = guide_legend(order = 1), col = guide_legend(order = 2)) +
    theme(legend.position = "bottom")
}
