#!/usr/bin/env Rscript
# Sensitivity of heterogeneity interaction to 3% household muslim_pred misclassification.

source("code/validation/00_validation_utils.R")

fit_heterogeneity_wls <- function(df, share_col = "muslim_share") {
  sub <- df |>
    filter(
      !is.na(.data$covered),
      !is.na(.data$femaleinstrument),
      !is.na(.data$runningvar2_norm_std),
      !is.na(.data[[share_col]]),
      !is.na(.data$weight_bw)
    )
  if (nrow(sub) < 100L) return(c(coef = NA_real_, se = NA_real_))

  sub$share <- sub[[share_col]]
  w <- pmax(sub$weight_bw, 0.001)
  fit <- lm(
    covered ~ femaleinstrument * runningvar2_norm_std * share,
    data = sub,
    weights = w
  )
  sm <- summary(fit)$coefficients
  c(coef = unname(sm["femaleinstrument:share", "Estimate"]),
    se = unname(sm["femaleinstrument:share", "Std. Error"]))
}

main <- function(n_sims = 100L, error_rate = 0.03, bandwidth = 0.1, seed = 42L) {
  cli_h1("02_sensitivity_analysis: 3% muslim_pred misclassification simulation")
  df_hh <- load_sbm_hh(c("eleid", "muslim_pred"))
  df_panel <- load_sbm_panel()

  df_reg <- df_panel |> filter(.data$post == 1)
  if ("covered201516" %in% names(df_reg)) {
    df_reg <- df_reg |> filter(.data$covered201516 == 0)
  }
  df_reg <- df_reg |>
    filter(abs(.data$runningvar2_norm_std) <= bandwidth) |>
    mutate(weight_bw = .data$invpop * (bandwidth - abs(.data$runningvar2_norm_std)) / bandwidth)

  orig <- fit_heterogeneity_wls(df_reg, "muslim_share")
  cli_alert_info("Original interaction: {round(orig['coef'], 4)} (SE = {round(orig['se'], 4)})")

  set.seed(seed)
  n_hh <- nrow(df_hh)
  n_flip <- as.integer(floor(n_hh * error_rate))
  gp_id <- df_hh$eleid
  base_pred <- as.numeric(df_hh$muslim_pred)

  sim_rows <- lapply(seq_len(n_sims), function(i) {
    sim_pred <- base_pred
    flip_idx <- sample.int(n_hh, size = n_flip, replace = FALSE)
    sim_pred[flip_idx] <- 1 - sim_pred[flip_idx]

    gp_sim <- tibble(eleid = gp_id, p = sim_pred) |>
      summarise(muslim_share_sim = mean(.data$p, na.rm = TRUE), .by = "eleid")

    d_sim <- df_reg |>
      left_join(gp_sim, by = "eleid") |>
      mutate(muslim_share_sim = coalesce(.data$muslim_share_sim, .data$muslim_share))

    est <- fit_heterogeneity_wls(d_sim, "muslim_share_sim")
    tibble(iteration = i - 1L, coefficient = est["coef"], se = est["se"])
  })
  results_df <- bind_rows(sim_rows)

  dir.create(validation_out, showWarnings = FALSE, recursive = TRUE)
  write.csv(results_df, file.path(validation_out, "sensitivity_coefficients.csv"), row.names = FALSE)

  valid <- results_df$coefficient[!is.na(results_df$coefficient)]
  same_sign <- if (orig["coef"] > 0) mean(valid > 0) * 100 else mean(valid < 0) * 100
  sig_pct <- if (orig["coef"] > 0) {
    mean(valid > 1.96 * orig["se"]) * 100
  } else {
    mean(valid < -1.96 * orig["se"]) * 100
  }

  stats_df <- tibble(
    Metric = c(
      "Original Coefficient", "Original SE", "Simulation Mean", "Simulation SD",
      "Simulation Median", "Simulation 5th Percentile", "Simulation 95th Percentile",
      "% Same Sign as Original", "% Would Reject Null (p<0.05)",
      "N Valid Simulations", "Error Rate Used", "N Simulations"
    ),
    Value = c(
      orig["coef"], orig["se"], mean(valid), sd(valid), median(valid),
      unname(quantile(valid, 0.05)), unname(quantile(valid, 0.95)),
      same_sign, sig_pct, length(valid), error_rate, n_sims
    )
  )
  write.csv(stats_df, file.path(validation_out, "sensitivity_stats.csv"), row.names = FALSE)

  p <- ggplot(results_df |> filter(!is.na(.data$coefficient)), aes(x = .data$coefficient)) +
    geom_histogram(bins = 25, fill = "#08519C", colour = "white", alpha = 0.85) +
    geom_vline(xintercept = orig["coef"], colour = "#B2182B", linewidth = 0.9) +
    geom_vline(xintercept = 0, linetype = "dashed", colour = "grey30") +
    labs(
      title = "Heterogeneity coefficient under 3% simulated misclassification",
      x = "Female reservation x Muslim share coefficient",
      y = "Simulations"
    ) +
    theme_paper()

  save_validation_plot(p, "sensitivity_summary", width = 7, height = 4.2)
  cli_alert_success("Wrote sensitivity_coefficients.csv, sensitivity_stats.csv, and sensitivity_summary.pdf/.png")
}

if (sys.nframe() == 0L) main()
