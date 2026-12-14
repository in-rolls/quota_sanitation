#!/usr/bin/env Rscript
# Distribution of GPs and households by Muslim share and high-share tail density.

source("code/validation/00_validation_utils.R")

main <- function() {
  cli_h1("01_data_density: GP and household Muslim-share density")
  df_panel <- load_sbm_panel()

  df_post <- df_panel |> filter(.data$post == 1)
  if ("covered201516" %in% names(df_post)) {
    df_post <- df_post |> filter(.data$covered201516 == 0)
  }

  breaks <- c(0, 0.2, 0.4, 0.6, 0.8, 1.0)
  labels <- c("0-20%", "20-40%", "40-60%", "60-80%", "80-100%")

  gp_full <- df_post |>
    distinct(.data$eleid, .keep_all = TRUE) |>
    mutate(bin = cut(.data$muslim_share, breaks = breaks, labels = labels, include.lowest = TRUE))

  hh_full <- df_post |>
    mutate(bin = cut(.data$muslim_share, breaks = breaks, labels = labels, include.lowest = TRUE))

  gp_reg <- df_post |>
    filter(abs(.data$runningvar2_norm_std) <= 0.1) |>
    distinct(.data$eleid, .keep_all = TRUE) |>
    mutate(bin = cut(.data$muslim_share, breaks = breaks, labels = labels, include.lowest = TRUE))

  count_bin <- function(d) {
    v <- table(factor(d$bin, levels = labels))
    as.integer(v[labels])
  }

  summary_df <- tibble(
    `Muslim Share Bin` = labels,
    `N GPs (Full Sample)` = count_bin(gp_full),
    `N Households (Full Sample)` = count_bin(hh_full),
    `N GPs (Regression Sample)` = count_bin(gp_reg)
  ) |>
    mutate(
      `% of GPs` = round(100 * .data$`N GPs (Full Sample)` / sum(.data$`N GPs (Full Sample)`), 2),
      `% of Households` = round(
        100 * .data$`N Households (Full Sample)` / sum(.data$`N Households (Full Sample)`), 2
      ),
      `% of Reg Sample GPs` = round(
        100 * .data$`N GPs (Regression Sample)` / sum(.data$`N GPs (Regression Sample)`), 2
      )
    )

  dir.create(validation_out, showWarnings = FALSE, recursive = TRUE)
  write.csv(summary_df, file.path(validation_out, "tail_density_table.csv"), row.names = FALSE)

  p <- ggplot(gp_full |> filter(!is.na(.data$muslim_share)), aes(x = .data$muslim_share)) +
    geom_histogram(bins = 50, fill = "#08519C", colour = "white", alpha = 0.85) +
    geom_vline(xintercept = 0.5, linetype = "dashed", colour = "#B2182B") +
    geom_vline(xintercept = 0.6, linetype = "dotted", colour = "#D95F02") +
    labs(
      title = "Distribution of GP Muslim share (post-period sample)",
      x = "GP Muslim share",
      y = "Number of GPs"
    ) +
    theme_paper()

  save_validation_plot(p, "gp_muslim_share_distribution", width = 7, height = 4.2)
  cli_alert_success("Wrote tail_density_table.csv and gp_muslim_share_distribution.pdf/.png")
}

if (sys.nframe() == 0L) main()
