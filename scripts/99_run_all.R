#!/usr/bin/env Rscript
# Run the full quota_sanitation replication pipeline.

suppressPackageStartupMessages(library(cli))

stages <- c(
  "scripts/01_table2.R",
  "scripts/02_table3_robustness.R",
  "scripts/03_table3_dose_response.R",
  "scripts/04_power_sensitivity.R",
  "scripts/05_mnrega.R",
  "scripts/06_data_density.R"
)

for (s in stages) {
  cli_rule(s)
  status <- system2("Rscript", c("--vanilla", s))
  if (!identical(status, 0L)) stop("Stage failed: ", s, call. = FALSE)
}
cli_alert_success("All quota_sanitation stages completed.")
