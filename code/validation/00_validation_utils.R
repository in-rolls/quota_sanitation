# Shared loaders and calibration helpers for Muslim-share validation scripts.

suppressPackageStartupMessages({
  library(cli)
  library(dplyr)
  library(ggplot2)
  library(haven)
  library(stringr)
  library(tibble)
})

source("code/replication/00_utils.R")

validation_out <- "output/muslim_pred_validation"
sensitivity_val <- 0.9739
specificity_val <- 0.9691
hh_size_ratio <- 5.5 / 4.7

save_validation_plot <- function(plot, stem, width = 7.5, height = 4.5, dpi = 180) {
  dir.create(validation_out, showWarnings = FALSE, recursive = TRUE)
  ggsave(file.path(validation_out, paste0(stem, ".pdf")), plot, width = width, height = height)
  ggsave(file.path(validation_out, paste0(stem, ".png")), plot, width = width, height = height, dpi = dpi)
}

load_sbm_panel <- function() {
  read_dta("data/SBM_panel.dta", encoding = "latin1")
}

load_sbm_hh <- function(cols = NULL) {
  path <- "data/SBM beneficiaries with gp details compressed.dta"
  if (!file.exists(path)) {
    cli_abort("Missing external household archive: {.path {path}}")
  }
  if (is.null(cols)) {
    read_dta(path, encoding = "latin1")
  } else {
    read_dta(path, encoding = "latin1", col_select = all_of(cols))
  }
}

build_tehsil_validation <- function(df_hh = NULL) {
  if (is.null(df_hh)) {
    df_hh <- load_sbm_hh(c("districtname", "blockname", "muslim_pred"))
  }
  df_match <- read_dta("data/district tehsil block matching.dta", encoding = "latin1")
  df_census <- read_dta("data/census 2011 tehsil level religion.dta", encoding = "latin1")

  block_stats <- df_hh |>
    mutate(dist_block = paste0(toupper(.data$districtname), "_", toupper(.data$blockname))) |>
    summarise(
      blockmuslimhhcount = sum(.data$muslim_pred, na.rm = TRUE),
      hhcount = sum(!is.na(.data$muslim_pred)),
      .by = "dist_block"
    )

  dist_col <- if ("districtname_new" %in% names(df_match)) "districtname_new" else "districtname"
  df_match <- df_match |>
    mutate(
      dist_block = paste0(toupper(.data[[dist_col]]), "_", toupper(.data$blockname)),
      dist_block = if_else(.data$dist_block == "FAIZABAD_MAVAI", "FAIZABAD_MAWAI", .data$dist_block),
      districtname = toupper(.data$districtname),
      subdistrictname = toupper(.data$subdistrictname)
    )

  df_census <- df_census |>
    mutate(
      districtname = toupper(.data$districtname),
      subdistrictname = toupper(.data$subdistrictname)
    )

  merged <- df_match |>
    left_join(block_stats, by = "dist_block") |>
    left_join(df_census, by = c("districtname", "subdistrictname")) |>
    add_count(.data$blockcode, name = "weight_count") |>
    mutate(
      weight = 1 / .data$weight_count,
      weighted_hhcount = .data$hhcount * .data$weight,
      weighted_muslimhhcount = .data$blockmuslimhhcount * .data$weight
    )

  merged |>
    summarise(
      tehsilhhcount = sum(.data$weighted_hhcount, na.rm = TRUE),
      tehsilmuslimhhcount = sum(.data$weighted_muslimhhcount, na.rm = TRUE),
      censusmuslimpop = first(.data$censusmuslimpop),
      censustotalpop = first(.data$censustotalpop),
      .by = "subdistrictcode"
    ) |>
    mutate(
      tehsilmuslimprop_raw = .data$tehsilmuslimhhcount / .data$tehsilhhcount,
      tehsilmuslimprop_paper = pmax(
        0,
        (.data$tehsilmuslimprop_raw + sensitivity_val - 1) / (sensitivity_val + specificity_val - 1)
      ),
      tehsilmuslimprop_correct = pmax(
        0,
        (.data$tehsilmuslimprop_raw + specificity_val - 1) / (sensitivity_val + specificity_val - 1)
      ),
      muslim_propcensus = .data$censusmuslimpop / .data$censustotalpop,
      census_hh_adjusted = .data$muslim_propcensus /
        (.data$muslim_propcensus + hh_size_ratio * (1 - .data$muslim_propcensus))
    )
}
