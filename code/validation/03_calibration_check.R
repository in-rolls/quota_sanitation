#!/usr/bin/env Rscript
# Tehsil-level calibration check across Census Muslim-share terciles.

source("code/validation/00_validation_utils.R")

main <- function() {
  cli_h1("03_calibration_check: tehsil calibration by Muslim-share tercile")
  tehsil <- build_tehsil_validation() |>
    filter(!is.na(.data$muslim_propcensus), !is.na(.data$tehsilmuslimprop_paper))

  qs <- quantile(tehsil$muslim_propcensus, probs = c(0, 1 / 3, 2 / 3, 1), na.rm = TRUE)
  tercile_labels <- c("Low (0-33%)", "Medium (33-67%)", "High (67-100%)")
  tehsil <- tehsil |>
    mutate(
      muslim_tercile = cut(
        .data$muslim_propcensus,
        breaks = unique(qs),
        labels = tercile_labels,
        include.lowest = TRUE
      ),
      signed_error = .data$tehsilmuslimprop_paper - .data$muslim_propcensus,
      abs_error = abs(.data$signed_error)
    )

  summarize_group <- function(d, label) {
    ct <- cor.test(d$muslim_propcensus, d$tehsilmuslimprop_paper)
    tibble(
      level = label,
      correlation = unname(ct$estimate),
      p_value = ct$p.value,
      n_tehsils = nrow(d),
      mean_census = mean(d$muslim_propcensus),
      mean_predicted = mean(d$tehsilmuslimprop_paper)
    )
  }

  cal_tbl <- bind_rows(
    summarize_group(tehsil, "Overall"),
    bind_rows(lapply(tercile_labels, function(lbl) {
      summarize_group(tehsil |> filter(.data$muslim_tercile == lbl), lbl)
    }))
  )

  err_tbl <- tehsil |>
    summarise(
      mean_abs_error = mean(.data$abs_error),
      mean_signed_error = mean(.data$signed_error),
      rmse = sqrt(mean(.data$signed_error^2)),
      .by = "muslim_tercile"
    )

  dir.create(validation_out, showWarnings = FALSE, recursive = TRUE)
  write.csv(cal_tbl, file.path(validation_out, "calibration_by_tercile.csv"), row.names = FALSE)
  write.csv(err_tbl, file.path(validation_out, "calibration_errors_by_tercile.csv"), row.names = FALSE)

  p_cal <- ggplot(tehsil, aes(x = .data$muslim_propcensus, y = .data$tehsilmuslimprop_paper)) +
    geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = "#B2182B") +
    geom_point(alpha = 0.6, colour = "#08519C") +
    geom_smooth(method = "lm", se = FALSE, colour = "grey20", linewidth = 0.7) +
    facet_wrap(~ muslim_tercile, scales = "free") +
    labs(
      title = "Tehsil-level calibration by Census Muslim-share tercile",
      x = "Census 2011 Muslim population share",
      y = "Adjusted predicted Muslim household share"
    ) +
    theme_paper()

  p_err <- ggplot(tehsil, aes(x = .data$muslim_tercile, y = .data$signed_error)) +
    geom_hline(yintercept = 0, linetype = "dashed", colour = "#B2182B") +
    geom_boxplot(fill = "#9ECAE1", colour = "#08519C", alpha = 0.8) +
    labs(
      title = "Signed prediction error by Census Muslim-share tercile",
      x = "Census Muslim-share tercile",
      y = "Predicted minus Census share"
    ) +
    theme_paper()

  save_validation_plot(p_cal, "calibration_by_level", width = 8.5, height = 3.8)
  save_validation_plot(p_err, "calibration_errors", width = 6.5, height = 4.0)
  cli_alert_success("Wrote calibration_by_tercile.csv, calibration_errors_by_tercile.csv, and figures")
}

if (sys.nframe() == 0L) main()
