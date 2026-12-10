# ~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~
#
# Author: Jacques Quass de Vos
# Date: 10 December 2026
#
# ~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~

library(dplyr); library(jsonlite); library(readr)

base <- "https://municipaldata.treasury.gov.za/api/cubes/demarcation_changes"

nt <- fromJSON(file.path(base, "facts"))
nt$total_fact_count

dem <- as_tibble(nt$data) %>%
  select(from      = `old_demarcation.code`,
         to        = `new_demarcation.code`,
         from_kind = `old_code_transition.code`,
         to_kind   = `new_code_transition.code`,
         date      = `date.date`)
dem

ov <- read_csv("output/overlaps.csv", show_col_types = FALSE) %>%
  filter(pair == "2011 to 2016")

mine <- ov %>%    # main successor by area
  group_by(from) %>%
  slice_max(share_from, n = 1) %>%
  ungroup() %>%
  select(from, to_mine = to, share_from, share_to)

nt_main <- dem %>% filter(from_kind == "disestablished")

full_join(nt_main, mine, by = "from") %>%
  filter(from %in% nt_main$from) %>%
  mutate(match = to == to_mine) %>%
  arrange(match, from) %>%
  print(n = Inf)