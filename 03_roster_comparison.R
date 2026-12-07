library(readr)
library(dplyr)

records <- read_csv("data/derived/rollcalls_clean.csv",
                    col_types = cols(.default = col_character(),
                                     year = col_integer(),
                                     vote_date = col_date()))
selected <- read_csv("data/derived/selected_rollcalls.csv",
                     col_types = cols(.default = col_character(),
                                      year = col_integer(),
                                      vote_date = col_date()))

# Build rosters from the first and last observed roll-calls
rollcall_key <- c("chamber", "year", "vote_date", "rollcall_id")
member_key <- c("chamber", "year", "member_id")

first_roster <- records %>%
  semi_join(filter(selected, position == "First"), by = rollcall_key)

last_roster <- records %>%
  semi_join(filter(selected, position == "Last"), by = rollcall_key)

# Compare observed participation, not official membership
first_only <- first_roster %>%
  anti_join(last_roster, by = member_key) %>%
  mutate(position = "Observed only at first roll-call")

last_only <- last_roster %>%
  anti_join(first_roster, by = member_key) %>%
  mutate(position = "Observed only at last roll-call")

comparison <- bind_rows(first_only, last_only) %>%
  select(chamber, year, member_id, member_name, party_standard,
         vote_date, rollcall_id, position) %>%
  arrange(chamber, year, position, member_id)

print(comparison)
write_csv(comparison, "data/derived/observed_roster_comparison.csv")
