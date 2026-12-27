# Creates a SIMULATED student survey (not real data).
set.seed(42)
n <- 600

sleep_hours  <- round(pmin(pmax(rnorm(n, 6.5, 1.2), 3), 10), 1)
study_hours  <- round(pmin(pmax(rnorm(n, 5, 2), 0), 12), 1)
screen_time  <- round(pmin(pmax(rnorm(n, 4, 1.5), 0), 10), 1)
exercise_days <- sample(0:7, n, replace = TRUE)
caffeine_cups <- rpois(n, 1.5)

stress_score <- 5 - 0.9 * (sleep_hours - 6.5) + 0.3 * (study_hours - 5) +
  0.25 * (screen_time - 4) - 0.2 * (exercise_days - 3.5) +
  0.2 * (caffeine_cups - 1.5) + rnorm(n, 0, 1)
stress_score <- round(pmin(pmax(stress_score, 0), 10), 1)

students <- data.frame(sleep_hours, study_hours, screen_time,
                       exercise_days, caffeine_cups, stress_score)
dir.create("data", showWarnings = FALSE)
write.csv(students, "data/students.csv", row.names = FALSE)
cat("Saved", nrow(students), "rows to data/students.csv\n")
