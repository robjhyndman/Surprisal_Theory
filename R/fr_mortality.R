library(weird)

# Robust z-scores (y - m_t) / a_t from a moving window of width 2h + 1,
# where m_t and a_t are the running median and MAD. The first and last h
# observations have incomplete windows and are set to NA.
hampel_z <- function(y, bandwidth) {
  if (abs(bandwidth - round(bandwidth)) > 1e-8) {
    stop("Bandwidth must be an integer")
  }
  h <- as.integer(round(bandwidth))
  n <- length(y)
  m <- stats::runmed(y, 2 * h + 1, endrule = "keep", na.action = "na.omit")
  a <- rep(NA_real_, n)
  for (i in (h + 1):(n - h)) {
    a[i] <- stats::median(abs(y[(i - h):(i + h)] - m[i]), na.rm = TRUE)
  }
  (y - m) / a
}

# Surprisals of the standardised residuals under a t(df) distribution,
# scaled so that its quartiles match the running median and MAD
hampel_surprisals <- function(y, bandwidth, df = 4) {
  z <- hampel_z(y, bandwidth) * stats::qt(0.75, df)
  -stats::dt(z, df = df, log = TRUE)
}

# Surprisals for every age-sex series, omitting the years with incomplete
# windows
fr_surprisals <- function(fr_mortality, bandwidth = 7, df = 4) {
  fr_mortality |>
    arrange(Sex, Age, Year) |>
    group_by(Sex, Age) |>
    mutate(s = hampel_surprisals(Mortality, bandwidth, df)) |>
    ungroup() |>
    filter(!is.na(s))
}

create_fr_mortality_plot <- function(fr_mortality) {
  fr_mortality |>
    ggplot(aes(x = Year, y = Mortality, color = Age, group = Age)) +
    geom_line() +
    facet_grid(. ~ Sex) +
    scale_y_log10(labels = scales::comma)
}

# Tail probabilities are estimated from the surprisals of all series pooled,
# as they have the same distribution in every series under the model.
# Anomalies are kept only when at least 3 age groups of the same sex are
# anomalous in the same year.
find_fr_anomalies <- function(
  fr_surprisals,
  approximation = c("gpd", "empirical"),
  alpha = 0.01,
  beta = 0.1
) {
  approximation <- match.arg(approximation)
  fr_anomalies <- fr_surprisals |>
    mutate(
      p = weird:::surprisal_prob_from_s(
        s,
        distribution = dist_student_t(4),
        approximation = approximation,
        threshold_probability = beta
      )
    ) |>
    filter(p <= alpha) |>
    arrange(Year, Age)
  yrs <- fr_anomalies |>
    dplyr::count(Year, Sex) |>
    filter(n >= 3) |>
    select(Year, Sex)
  fr_anomalies |> semi_join(yrs, by = c("Year", "Sex"))
}

create_fr_anomaly_plot <- function(fr_anomalies) {
  yrs <- fr_anomalies |>
    select(Year, Sex) |>
    distinct()

  fr_anomalies_plot_male2 <- fr_anomalies |>
    filter(Sex == "Male") |>
    ggplot(aes(x = Year, y = Age)) +
    facet_grid(. ~ Sex) +
    scale_x_continuous(
      breaks = seq(1820, 2000, by = 20),
      limits = range(yrs$Year)
    ) +
    geom_vline(
      xintercept = unique(yrs$Year[yrs$Sex == "Male"]),
      alpha = 0.5,
      color = "grey"
    ) +
    geom_point(col = "#478cb2") +
    ggrepel::geom_text_repel(
      data = yrs |>
        filter(Sex == "Male", !Year %in% 1915:1918),
      aes(y = 75, label = Year),
      col = "#478cb2",
      size = 3,
      seed = 1967
    ) +
    ylim(0, 86)
  fr_anomalies_plot_female2 <- fr_anomalies |>
    filter(Sex == "Female") |>
    ggplot(aes(x = Year, y = Age)) +
    facet_grid(. ~ Sex) +
    scale_x_continuous(
      breaks = seq(1820, 2000, by = 20),
      limits = range(yrs$Year)
    ) +
    geom_vline(
      xintercept = unique(yrs$Year[yrs$Sex == "Female"]),
      alpha = 0.5,
      color = "grey"
    ) +
    labs(title = "French mortality anomalies") +
    geom_point(col = "#c1653a") +
    ggrepel::geom_text_repel(
      data = yrs[yrs$Sex == "Female", ],
      aes(y = 75, label = Year),
      col = "#c1653a",
      size = 3,
      seed = 1967
    ) +
    ylim(0, 86)
  patchwork::wrap_plots(
    fr_anomalies_plot_female2,
    fr_anomalies_plot_male2,
    nrow = 1
  )
}
