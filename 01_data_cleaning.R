library(readr)
library(dplyr)
library(stringr)

# Read the roll-call records and party-label crosswalk
records <- read_csv("data/raw/rollcalls.csv",
                    col_types = cols(.default = col_character(),
                                     year = col_integer(),
                                     vote_date = col_date()))
crosswalk <- read_csv("data/raw/party_crosswalk.csv", col_types = cols(.default = col_character()))

key <- c("member_id", "chamber", "year", "vote_date", "rollcall_id")
stopifnot(all(c(key, "member_name", "party_label") %in% names(records)),
          all(c("raw_label", "standard_label") %in% names(crosswalk)))

records <- records %>% select(all_of(c(key, "member_name", "party_label")))
crosswalk <- crosswalk %>% select(raw_label, standard_label)

# Standardize text and missing values
clean_text <- function(x) {
  x <- str_squish(x)
  na_if(na_if(x, ""), "NA")
}

records <- records %>%
  mutate(across(c(member_id, member_name, chamber, rollcall_id, party_label), clean_text))
crosswalk <- crosswalk %>%
  mutate(across(c(raw_label, standard_label), clean_text))

stopifnot(!anyNA(records[key]), !anyDuplicated(records[key]),
          !anyNA(crosswalk$raw_label), !anyNA(crosswalk$standard_label),
          !anyDuplicated(crosswalk$raw_label))

# Fill missing names when a member has only one observed name
name_lookup <- records %>%
  filter(!is.na(member_name)) %>%
  group_by(member_id) %>%
  filter(n_distinct(member_name) == 1) %>%
  summarise(known_name = first(member_name), .groups = "drop")

records <- records %>%
  left_join(name_lookup, by = "member_id") %>%
  mutate(member_name = coalesce(member_name, known_name)) %>%
  select(-known_name)

# Match party names while retaining the original label
records <- records %>%
  left_join(crosswalk, by = c("party_label" = "raw_label"), na_matches = "never") %>%
  rename(party_standard = standard_label)

# Apply locally verified corrections for individual vote records, if available
if (file.exists("data/raw/party_corrections.csv")) {
  corrections <- read_csv("data/raw/party_corrections.csv",
                          col_types = cols(.default = col_character(),
                                           year = col_integer(),
                                           vote_date = col_date()))
  stopifnot(all(c(key, "corrected_party") %in% names(corrections)))
  corrections <- corrections %>%
    mutate(across(c(member_id, chamber, rollcall_id, corrected_party), clean_text)) %>%
    select(all_of(key), corrected_party)
  stopifnot(!anyNA(corrections), !anyDuplicated(corrections[key]),
            nrow(anti_join(corrections, records, by = key)) == 0)

  records <- records %>%
    left_join(corrections, by = key) %>%
    mutate(party_standard = coalesce(corrected_party, party_standard)) %>%
    select(-corrected_party)
}

# Save normalized records and labels that still require review
dir.create("data/derived", recursive = TRUE, showWarnings = FALSE)
write_csv(records, "data/derived/rollcalls_clean.csv")

unmatched <- records %>%
  filter(is.na(party_standard)) %>%
  select(all_of(key), party_label)
write_csv(unmatched, "data/derived/unmatched_party_labels.csv")
