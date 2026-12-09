# ~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~
#
# Author: Jacques Quass de Vos
# Date: 9 December 2026
#
# ~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~^~

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
sf_use_s2(FALSE)

sliver       <- 0.01   # sliver polygon threshold
same         <- 0.99   # unchanged polygons
split        <- 0.95   # split up threshold

maps <- tribble(
  ~year,  ~file,                                        ~code,        ~name,
  "2009", "mdb-2009/MDBLocalMunicipalities2009.shp",    "CAT_B",      "MUNICNAME",
  "2011", "mdb-2011/MDBLocalMunicipalBoundary2011.shp", "LocalMunic", "LocalMun_1",
  "2016", "mdb-2016/MDBLocalMunicipalBoundary2016.shp", "LocalMunic", "LocalMun_1",
  "2021", "mdb-2021/LocalMunicipalities2018_Final.shp", "CAT_B",      "MUNICNAME",
  "2026", "mdb-2026/MDB_Local_Municipalities_2026.shp", "CAT_B",      "MUNICNAME")

# 1. Load MDB vintages
mdb <- lapply(seq_len(nrow(maps)), \(i)
  st_read(file.path("data", maps$file[i]), quiet = TRUE) %>%
    select(code = all_of(maps$code[i]), name = all_of(maps$name[i])) %>%
    st_transform("EPSG:9221") %>%  # equal-area
    st_make_valid() %>%            # repair after reprojecting
    mutate(year = maps$year[i], area = as.numeric(st_area(geometry))))

names(mdb) <- maps$year

# 2. Overlay vintages: share of area of a (old) in b (new)
overlay <- function(a, b) {
  st_intersection(rename(mdb[[a]],
                         from = code,
                         name_from = name,
                         area_from = area) %>%
                    st_set_agr("constant"),
                  rename(mdb[[b]],
                         to = code,
                         name_to = name,
                         area_to = area) %>%
                    st_set_agr("constant")) %>%
    mutate(overlap = as.numeric(st_area(geometry))) %>%
    st_drop_geometry() %>% as_tibble() %>%
  transmute(pair = paste(a, "to", b), from, name_from, to, name_to,
            share_from = overlap / area_from,     # old
            share_to   = overlap / area_to) %>%   # new
  filter(share_from > sliver | share_to > sliver) %>%  # drop slivers
  mutate(unchanged = from == to & share_from > same & share_to > same)
}

ov <- bind_rows(Map(overlay, head(maps$year, -1), maps$year[-1]))

# 3. Label each change
label <- function(o) {
  gone <- setdiff(o$from, o$to)
  new <- setdiff(o$to, o$from)
  moved <- unique(c(o$from[!o$unchanged], o$to[!o$unchanged])) # lost or gained
  before <- o %>% group_by(pair, code = from) %>%          # what happened to it
    summarise(status = case_when(
      !first(code) %in% moved              ~ "Unchanged",
      !first(code) %in% gone               ~ "Boundary redrawn",
      max(share_from) < split              ~ "Split up",
      to[which.max(share_from)] %in% new   ~ "Merged",
      TRUE                                 ~ "Absorbed"), .groups = "drop")
  after <- o %>% group_by(pair, code = to) %>%             # where it came from
    summarise(status = case_when(
      !first(code) %in% moved ~ "Unchanged",
      first(code) %in% new    ~ "Merged",
      any(from %in% gone)     ~ "Absorbed",
      TRUE                    ~ "Boundary redrawn"), .groups = "drop")
  bind_rows(Before = before, After = after, .id = "side")
}

names_all <- bind_rows(lapply(mdb, st_drop_geometry)) %>% 
  distinct(year, code, name)

labels <- ov %>% group_split(pair) %>% lapply(label) %>% bind_rows() %>%
  mutate(year = ifelse(side == "Before", substr(pair, 1, 4),
                                         substr(pair, 9, 12)),
         side = factor(side, c("Before", "After"))) %>%
  left_join(names_all, by = c("year", "code"))

# Manual: 2009-11 code changes
recoded <- c("EC125", "BUF", "FS172", "MAN", "EC151", "EC443",
             "EC152", "EC444", "FS171", "FS164", "FS173", "FS196")
labels <- labels %>%
  mutate(status = if_else(pair == "2009 to 2011" & code %in% recoded, "Recoded", status))


labels %>% count(pair, side, status) %>% print(n = Inf)

# 4. Export
write_csv(mutate(ov, across(starts_with("share"), ~ round(.x, 4))), "output/overlaps.csv")
write_csv(select(labels, pair, side, year, code, name, status), "output/changes.csv")

# 5. Maps
cols <- c("Unchanged"        = "grey88",
          "Boundary redrawn" = "#9ecae1",
          "Recoded"          = "#0086ce",
          "Absorbed"         = "#fd8d3c",
          "Merged"           = "#be1e2d",
          "Split up"         = "#6a51a3")

shapes <- do.call(rbind, lapply(mdb, select, year, code)) %>%
  st_simplify(dTolerance = 200) %>%
  inner_join(select(labels, -name), by = c("year", "code"))

map_pairs <- function(pairs) {
  ggplot(filter(shapes, pair %in% pairs)) +
    geom_sf(aes(fill = status), colour = "white", linewidth = 0.05) +
    facet_grid(pair ~ side, switch = "y") +
    scale_fill_manual(values = cols, name = NULL) +
    theme_void(base_size = 11) +
    theme(legend.position = "bottom", 
          strip.text.y.left = element_text(angle = 90))
}
p1 <- map_pairs(c("2009 to 2011", "2011 to 2016"))
p2 <- map_pairs(c("2016 to 2021", "2021 to 2026"))
p1
p2

focus <- c("EC101")   # draw border around target

p1_focus <- p1 + geom_sf(data = filter(shapes, code %in% focus, pair %in% c("2009 to 2011", "2011 to 2016")),
                         fill = NA, colour = "black", linewidth = 0.1)

ggsave("output/changes_2009-2016.png", p1, width = 6.3, height = 6, dpi = 300, bg = "white")
ggsave("output/changes_2016-2026.pdf", p2, width = 6.3, height = 6,  dpi = 300, bg = "white")
