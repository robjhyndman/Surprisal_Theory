fit_notouts <- function(not_outs) {
  mgcv::gam(
    prop_no ~ s(RPI) + s(Start),
    data = not_outs,
    family = binomial(link = logit),
    weights = Innings
  )
}

augment_notouts <- function(fit, not_outs) {
  broom::augment(fit, data = not_outs, type.predict = "response") |>
    mutate(
      p = surprisals_prob(fit, approximation = "gpd"),
      p_emp = surprisals_prob(fit, approximation = "empirical")
    ) |>
    arrange(p)
}

create_notouts_plot <- function(not_outs) {
  not_outs |>
    arrange(Innings) |>
    ggplot(aes(x = RPI, y = prop_no, colour = Innings >= 20)) +
    geom_point() +
    scale_colour_manual(values = c("FALSE" = "grey70", "TRUE" = "#0072B2")) +
    labs(y = "Proportion of not outs", x = "Runs per innings") +
    guides(alpha = "none")
}

# Estimated smooth terms g_1(RPI) and g_2(Start) with 95% confidence intervals
create_notouts_gam_plot <- function(fit) {
  gratia::draw(fit)
}
