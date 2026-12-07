library(readr)
library(dplyr)

records <- read_csv("data/derived/rollcalls_clean.csv",
                    col_types = cols(.default = col_character(),
                                     year = col_integer(),
                                     vote_date = col_date()))

# Identify the first and last observed roll-call for each chamber and year
rollcall_key <- c("chamber", "year", "vote_date", "rollcall_id")

rollcalls <- records %>%
  distinct(chamber, year, vote_date, rollcall_id) %>%
  arrange(chamber, year, vote_date, rollcall_id) %>%
  group_by(chamber, year)

first_rollcalls <- rollcalls %>% slice_head(n = 1) %>% ungroup()
last_rollcalls <- rollcalls %>% slice_tail(n = 1) %>% ungroup()

# Count members by party in the selected roll-calls
first_records <- records %>%
  semi_join(first_rollcalls, by = rollcall_key) %>%
  mutate(position = "First")

last_records <- records %>%
  semi_join(last_rollcalls, by = rollcall_key) %>%
  mutate(position = "Last")

audit <- bind_rows(first_records, last_records) %>%
  count(chamber, year, position, vote_date, rollcall_id,
        party_standard, name = "observed_members")

print(audit)

# Save the selected roll-calls and audit table
selected_rollcalls <- bind_rows(
  mutate(first_rollcalls, position = "First"),
  mutate(last_rollcalls, position = "Last")
)

write_csv(selected_rollcalls, "data/derived/selected_rollcalls.csv")
write_csv(audit, "data/derived/rollcall_party_audit.csv")
