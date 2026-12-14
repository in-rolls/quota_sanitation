#!/usr/bin/env Rscript
# Extended Figure C2: compares raw, paper-adjusted, Rogan-Gladen-corrected, and HH-size-adjusted shares.

source("code/validation/00_validation_utils.R")

calc_metrics <- function(pred, actual) {
  ok <- !is.na(pred) & !is.na(actual)
  if (sum(ok) < 3L) {
    return(tibble(N = sum(ok), Correlation = NA_real_, `Mean Error (pp)` = NA_real_, `RMSE (pp)` = NA_real_))
  }
  p <- pred[ok]
  a <- actual[ok]
  tibble(
    N = length(p),
    Correlation = cor(p, a),
    `Mean Error (pp)` = 100 * mean(p - a),
    `RMSE (pp)` = 100 * sqrt(mean((p - a)^2))
  )
}

main <- function() {
  cli_h1("04_figure_c2_extended: extended calibration comparison")
  df <- build_tehsil_validation() |>
    filter(!is.na(.data$muslim_propcensus), !is.na(.data$tehsilmuslimprop_paper))

  qs <- quantile(df$muslim_propcensus, probs = c(0, 1 / 3, 2 / 3, 1), na.rm = TRUE)
  t_labels <- c("T1 (Low)", "T2 (Med)", "T3 (High)")
  df <- df |>
    mutate(tercile = cut(.data$muslim_propcensus, breaks = unique(qs), labels = t_labels, include.lowest = TRUE))

  specs <- list(
    list(adj = "Raw", pred = "tehsilmuslimprop_raw", actual = "muslim_propcensus"),
    list(adj = "Paper", pred = "tehsilmuslimprop_paper", actual = "muslim_propcensus"),
    list(adj = "Correct", pred = "tehsilmuslimprop_correct", actual = "muslim_propcensus"),
    list(adj = "HH-Size Adj", pred = "tehsilmuslimprop_paper", actual = "census_hh_adjusted")
  )

  groups <- c(t_labels, "Overall")
  rows <- list()
  for (g in groups) {
    sub <- if (g == "Overall") df else df |> filter(.data$tercile == g)
    rng <- sprintf("%.1f-%.1f%%", 100 * min(sub$muslim_propcensus), 100 * max(sub$muslim_propcensus))
    for (sp in specs) {
      m <- calc_metrics(sub[[sp$pred]], sub[[sp$actual]])
      rows[[length(rows) + 1L]] <- tibble(Tercile = g, `Census Range` = rng, Adjustment = sp$adj) |>
        bind_cols(m)
    }
  }
  ext_tbl <- bind_rows(rows)
  dir.create(validation_out, showWarnings = FALSE, recursive = TRUE)
  write.csv(ext_tbl, file.path(validation_out, "calibration_extended.csv"), row.names = FALSE)

  plot_df <- bind_rows(
    tibble(
      panel = "Paper adjustment vs. Census pop",
      x = df$muslim_propcensus, y = df$tehsilmuslimprop_paper, tercile = df$tercile
    ),
    tibble(
      panel = "Rogan-Gladen vs. Census pop",
      x = df$muslim_propcensus, y = df$tehsilmuslimprop_correct, tercile = df$tercile
    ),
    tibble(
      panel = "Paper adjustment vs. HH-size-adjusted Census",
      x = df$census_hh_adjusted, y = df$tehsilmuslimprop_paper, tercile = df$tercile
    )
  )

  p <- ggplot(plot_df, aes(x = .data$x, y = .data$y, colour = .data$tercile)) +
    geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "grey40") +
    geom_point(alpha = 0.65, size = 1.6) +
    geom_smooth(method = "lm", se = FALSE, colour = "grey15", linewidth = 0.65) +
    facet_wrap(~ panel) +
    scale_colour_manual(values = c("#1B9E77", "#D95F02", "#7570B3")) +
    labs(
      title = "Extended Figure C2: tehsil-level calibration across adjustment formulas",
      x = "Census benchmark Muslim share",
      y = "Predicted Muslim household share",
      colour = "Census tercile"
    ) +
    theme_paper() +
    theme(legend.position = "bottom")

  save_validation_plot(p, "figure_c2_extended", width = 9.5, height = 4.2)
  cli_alert_success("Wrote calibration_extended.csv and figure_c2_extended.pdf/.png")
}

if (sys.nframe() == 0L) main()
