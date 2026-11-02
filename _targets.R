library(targets)
library(tarchetypes)

tar_option_set(
  packages = c("weird", "tsibble", "tibble", "feasts", "mclust", "dbscan")
)
tar_option_set(seed = 2025)
tar_source()

list(
  # Experiment 1
  tar_target(
    norm_data,
    rnorm(1000)
  ),
  tar_target(
    t4_data,
    rt(1000, df = 4)
  ),
  tar_target(
    t1_data,
    rt(1000, df = 1)
  ),
  tar_target(
    fig_expt1,
    create_fig_expt1(norm_data, t4_data, t1_data)
  ),
  # Experiment 2
  tar_target(
    expt2_prob,
    get_expt2_prob()
  ),
  tar_target(
    fig_expt2,
    create_fig_expt2(expt2_prob)
  ),
  tar_target(
    gpd_shape_estimates,
    get_gpd_shape()
  ),
  tar_target(
    fig_gpd_shape,
    create_gpd_shape_fig(gpd_shape_estimates)
  ),
  # Experiment 3
  tar_target(
    expt3_example,
    get_expt3_example()
  ),
  tar_target(
    fig_expt3,
    create_fig_expt3(expt3_example)
  ),
  tar_target(
    expt3_sim,
    get_expt3_sim()
  ),
  tar_target(
    tab_expt3,
    create_tab_expt3(expt3_sim)
  ),
  # French mortality
  tar_target(
    fr_mortality,
    weird::fr_mortality
  ),
  tar_target(
    fr_mortality_plot,
    create_fr_mortality_plot(fr_mortality)
  ),
  tar_target(
    fr_anomalies,
    find_fr_anomalies(fr_mortality)
  ),
  tar_target(
    fr_anomalies_emp,
    find_fr_anomalies(fr_mortality, approximation = "empirical")
  ),
  tar_target(
    fr_anomaly_plot,
    create_fr_anomaly_plot(fr_anomalies)
  ),
  # Cricket not-outs
  tar_target(
    cricket_batting,
    weird::cricket_batting
  ),
  tar_target(
    not_outs,
    cricket_batting |>
      filter(Innings > 0, Gender == "Men") |>
      mutate(prop_no = NotOuts / Innings, RPI = Runs / Innings)
  ),
  tar_target(
    fit_no,
    fit_notouts(not_outs)
  ),
  tar_target(
    notouts_aug,
    augment_notouts(fit_no, not_outs)
  ),
  tar_target(
    not_outs_plot,
    create_notouts_plot(not_outs)
  ),
  # Old Faithful
  tar_target(
    of_gmm,
    fit_of_gmm(weird::oldfaithful)
  ),
  tar_target(
    of_anomalies,
    find_of_anomalies(weird::oldfaithful, of_gmm)
  ),
  tar_target(
    fig_of,
    create_of_plot(of_anomalies, of_gmm)
  ),
  # EVT diagnostics (supplementary material)
  tar_target(
    fr_surprisal_values,
    fr_surprisals(fr_mortality)
  ),
  tar_target(
    fr_gpd,
    fr_gpd_summary(fr_surprisal_values)
  ),
  tar_target(
    fr_sample,
    fr_sample_series(fr_surprisal_values)
  ),
  tar_target(
    fig_fr_sample,
    fr_sample_figure(fr_surprisal_values, fr_sample)
  ),
  tar_target(
    fig_fr_shape,
    fr_shape_figure(fr_gpd)
  ),
  tar_target(
    fig_fr_stability,
    fr_stability_figure(fr_gpd)
  ),
  tar_target(
    fig_fr_pooled_qq,
    fr_pooled_qq_figure(fr_gpd)
  ),
  tar_target(
    cricket_surprisal_values,
    weird::surprisals(fit_no)
  ),
  tar_target(
    fig_cricket_evt,
    evt_diagnostic_figure(cricket_surprisal_values)
  ),
  tar_target(
    of_surprisal_values,
    of_surprisals(weird::oldfaithful, of_gmm)
  ),
  tar_target(
    fig_of_evt,
    evt_diagnostic_figure(of_surprisal_values)
  ),
  # Response to reviewers
  tar_target(
    responses_tex,
    "responses.tex",
    format = "file"
  ),
  tar_target(
    refs_bib,
    "refs.bib",
    format = "file"
  ),
  tar_target(
    responses,
    compile_responses(responses_tex, refs_bib),
    format = "file"
  ),
  # Supplementary material
  tar_quarto(
    supplement,
    "surprisals_supplement.qmd",
    extra_files = c("refs.bib", "preamble.tex"),
    quiet = FALSE,
    quarto_args = c("--to", "jasa-pdf")
  ),
  # Paper
  tar_quarto(
    paper,
    "surprisals_R1.qmd",
    extra_files = c("refs.bib", "preamble.tex"),
    quiet = FALSE,
    quarto_args = c("--to", "jasa-pdf")
  )
)
