pacman::p_load(
  tidyverse,
  janitor,
  arrow
)



# 1. Read only required columns from OECD REGPAT (May 2025)
raw_dir <- here::here("../PATENTS_DATA/data/extracted/OECD_REGPAT_202505")

epo_inv_reg <- read_delim(
  file.path(raw_dir, "202505_EPO_Inv_reg.txt"),
  delim = "|",
  na = c("", "NA", ".."),
  col_select = matches("^(appln_id|reg_code|ctry_code)$", ignore.case = TRUE),
  col_types = cols(.default = col_character()),
  show_col_types = FALSE
) |>
  rename_with(tolower)

reg <- read_delim(
  file.path(raw_dir, "REGPAT_REGIONS.txt"),
  delim = "|",
  na = c("", "NA", ".."),
  col_select = matches("^(ctry_code|reg_code|up_reg_code)$", ignore.case = TRUE),
  col_types = cols(.default = col_character()),
  show_col_types = FALSE
) |>
  rename_with(tolower) |>
  distinct(reg_code, ctry_code, .keep_all = TRUE)

# quick check 

reg |> filter(ctry_code %in% eu_ctry, up_reg_code == "..") |> print(n = 30)

pats <- read_delim(
  file.path(raw_dir, "202505_EPO_IPC.txt"),
  delim = "|",
  na = c("", "NA", ".."),
  col_select = matches("^(appln_id|prio_year|ipc)$", ignore.case = TRUE),
  col_types = cols(.default = col_character()),
  show_col_types = FALSE
) |>
  rename_with(tolower)

# 2. Check European macro-region prefixes (NUTS 2024 / UK ITL 2025)
eu_ctry <- c(
  "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR",
  "HU", "IE", "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK",
  "SI", "ES", "SE", "GB", "CH", "NO", "IS", "LI"
)

prefix_check <- reg |>
  filter(ctry_code %in% eu_ctry) |>
  mutate(prefix = substr(up_reg_code, 1L, 2L)) |>
  distinct(ctry_code, prefix) |>
  arrange(ctry_code)

print(prefix_check, n = Inf)

# Flag any European micro-regions lacking a macro code
reg |>
  filter(ctry_code %in% eu_ctry, is.na(up_reg_code) | !nzchar(up_reg_code)) |>
  print(n = 20)

# 3. Map inventors to NUTS2/ITL2, preserve ZZ codes for Gate 1 D6 audit, deduplicate
pat_regions <- epo_inv_reg |>
  left_join(reg, by = c("reg_code", "ctry_code"), relationship = "many-to-one") |>
  mutate(
    region = if_else(
      (is.na(up_reg_code) | !nzchar(up_reg_code)) & grepl("ZZ$", reg_code),
      paste0(substr(reg_code, 1L, 2L), "ZZ"),
      up_reg_code
    )
  ) |>
  filter(!is.na(appln_id), !is.na(region), nzchar(region)) |>
  distinct(appln_id, region)

# 4. Truncate full IPC to 4-digit subclass, validate priority year, deduplicate
pat_techs <- pats |>
  mutate(
    ipc4 = substr(trimws(ipc), 1L, 4L),
    year = suppressWarnings(as.integer(prio_year))
  ) |>
  filter(
    !is.na(appln_id),
    grepl("^[A-H][0-9]{2}[A-Z]$", ipc4),
    !is.na(year), year >= 1977L, year <= 2025L
  ) |>
  distinct(appln_id, ipc4, year) |>
  mutate(year = min(year), .by = appln_id) |>
  distinct(appln_id, ipc4, year)

# 5. Inner join to form exact cross product per patent and match R/config.R schema
patents_out <- pat_regions |>
  inner_join(pat_techs, by = "appln_id", relationship = "many-to-many") |>
  transmute(
    patent = as.character(appln_id),
    region = as.character(region),
    tech   = as.character(ipc4),
    year   = as.integer(year)
  )

# 6. Verify contract and write Parquet
stopifnot(
  identical(names(patents_out), c("patent", "region", "tech", "year")),
  !anyNA(patents_out),
  nrow(patents_out) > 0L
)

out_path <- here::here("data", "raw", "patents.parquet")
dir.create(dirname(out_path), recursive = TRUE, showWarnings = FALSE)
write_parquet(patents_out, out_path)

# 7. Print summary and copy-pasteable keep_prefixes vector for R/config.R
cat(sprintf(
  "\nSaved %s rows (%s patents, %s regions, %s IPC4 classes, years %d-%d) to %s\n\n",
  format(nrow(patents_out), big.mark = ","),
  format(n_distinct(patents_out$patent), big.mark = ","),
  format(n_distinct(patents_out$region), big.mark = ","),
  format(n_distinct(patents_out$tech), big.mark = ","),
  min(patents_out$year),
  max(patents_out$year),
  out_path
))

keep_vec <- sort(unique(prefix_check$prefix[grepl("^[A-Z]{2}$", prefix_check$prefix)]))
cat("Paste into R/config.R:\nkeep_prefixes = ")
dput(keep_vec)
