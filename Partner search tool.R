# ================================================================
# Synaptic Partner Finder
# ================================================================
# Sheet 1   : name | body_id | hemisphere  (query neurons)
# Sheets 2+ : From | To | Neuropil | Synapses | NeuroTransmitter
#
# Output columns:
#   partner_role → "Upstream"   (partner sends TO query neuron)
#                  "Downstream" (query neuron sends TO partner)
#   direction    → "Query → Partner"  (query is presynaptic)
#                  "Partner → Query"  (partner is presynaptic)
#
# IMPORTANT — 18-digit FlyWire IDs:
# Excel corrupts large numbers (>15 digits) by rounding them.
# Store IDs as TEXT in Excel by prefixing with an apostrophe:
#   '720575940628360506   (apostrophe is invisible in Excel)
# ================================================================

options(scipen = 999)

# ── 1. Install and load packages ─────────────────────────────────
required_pkgs <- c("readxl", "dplyr", "writexl")
new_pkgs      <- required_pkgs[!required_pkgs %in% installed.packages()[, "Package"]]
if (length(new_pkgs) > 0) {
  message("Installing: ", paste(new_pkgs, collapse = ", "))
  install.packages(new_pkgs)
}

library(readxl)
library(dplyr)
library(writexl)

# ── 2. Select Excel file ─────────────────────────────────────────
message("\nSelect your Excel file...")
file_path <- file.choose()

if (length(file_path) == 0 || !nzchar(file_path)) {
  stop("No file selected.")
}
message("File: ", file_path)

# ── 3. Read sheet names ───────────────────────────────────────────
all_sheets <- excel_sheets(file_path)

if (length(all_sheets) < 2) {
  stop("Need at least 2 sheets: Sheet 1 (query neurons) + one or more partner sheets.")
}

message("\nSheets found (", length(all_sheets), "):")
message(paste0("  [", seq_along(all_sheets), "] ", all_sheets, collapse = "\n"))

# ── 4. Read Sheet 1 — Query neurons ──────────────────────────────
message("\nReading Sheet 1: '", all_sheets[1], "'")

query <- read_excel(
  path      = file_path,
  sheet     = all_sheets[1],
  col_types = rep("text", 3)
) %>%
  setNames(c("name", "body_id", "hemisphere")) %>%
  filter(!is.na(body_id))

message("Loaded ", nrow(query), " query neurons:")
print(query)

# ── 5. Loop through partner sheets ────────────────────────────────
message("\nSearching partner sheets...")

results_list <- lapply(all_sheets[-1], function(sname) {
  
  message("  → Sheet: '", sname, "'")
  
  df <- tryCatch(
    read_excel(
      path      = file_path,
      sheet     = sname,
      col_types = c("text", "text", "text", "numeric", "text")
    ) %>%
      setNames(c("From", "To", "Neuropil", "Synapses", "NeuroTransmitter")),
    error = function(e) {
      warning("Could not read sheet '", sname, "': ", e$message)
      return(NULL)
    }
  )
  
  if (is.null(df) || nrow(df) == 0) return(NULL)
  
  # ── Case A: query neuron is presynaptic (query → partner)
  # body_id in "From" → partner is DOWNSTREAM of query neuron
  case_A <- df %>%
    filter(From %in% query$body_id) %>%
    left_join(query, by = c("From" = "body_id")) %>%
    transmute(
      name,
      body_id      = From,
      hemisphere,
      source_sheet = sname,
      partner_id   = To,
      partner_role = "Downstream",
      direction    = "Query \u2192 Partner",
      Neuropil,
      Synapses,
      NeuroTransmitter
    )
  
  # ── Case B: query neuron is postsynaptic (partner → query)
  # body_id in "To" → partner is UPSTREAM of query neuron
  case_B <- df %>%
    filter(To %in% query$body_id) %>%
    left_join(query, by = c("To" = "body_id")) %>%
    transmute(
      name,
      body_id      = To,
      hemisphere,
      source_sheet = sname,
      partner_id   = From,
      partner_role = "Upstream",
      direction    = "Partner \u2192 Query",
      Neuropil,
      Synapses,
      NeuroTransmitter
    )
  
  combined <- bind_rows(case_A, case_B)
  
  message("     Downstream: ", nrow(case_A),
          "  |  Upstream: ", nrow(case_B))
  
  return(combined)
})

# ── 6. Combine ────────────────────────────────────────────────────
final <- bind_rows(results_list) %>%
  arrange(name, source_sheet, partner_role, desc(Synapses))

# ── 7. Summary ────────────────────────────────────────────────────
summary_tbl <- final %>%
  group_by(name, hemisphere, source_sheet, partner_role) %>%
  summarise(
    n_unique_partners = n_distinct(partner_id),
    total_synapses    = sum(Synapses, na.rm = TRUE),
    max_synapses      = max(Synapses, na.rm = TRUE),
    top_NT            = names(sort(table(NeuroTransmitter),
                                   decreasing = TRUE))[1],
    .groups           = "drop"
  ) %>%
  arrange(name, source_sheet, partner_role)

# ── 8. Print to console ───────────────────────────────────────────
message("\n════════════════════════════════")
message("RESULTS SUMMARY")
message("════════════════════════════════")
message("Total connection rows: ", nrow(final))
message("")
print(as.data.frame(summary_tbl))

# ── 9. Save or warn ───────────────────────────────────────────────
if (nrow(final) == 0) {
  
  warning(
    "\n\u26a0  No matches found.\n",
    "Most likely cause: 18-digit IDs lost precision in Excel.\n",
    "Fix: format ID cells as Text before pasting IDs, or prefix\n",
    "each ID with an apostrophe: '720575940628360506"
  )
  
} else {
  
  View(final)
  
  out_path <- file.path(dirname(file_path), "synaptic_partners_output.xlsx")
  
  write_xlsx(
    x    = list("All Partners" = final,
                "Summary"      = summary_tbl),
    path = out_path
  )
  
  message("\n\u2713 Saved: ", out_path)
  message("  'All Partners' \u2014 full connection table")
  message("  'Summary'      \u2014 counts per neuron per sheet per direction")
}