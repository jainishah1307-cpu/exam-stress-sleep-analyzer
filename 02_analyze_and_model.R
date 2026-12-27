# Explores the data, then predicts high exam stress with two models.
library(randomForest)
set.seed(42)

students <- na.omit(read.csv("data/students.csv"))
dir.create("output", showWarnings = FALSE)

# Target: "High" if stress score is 6 or more
students$high_stress <- factor(ifelse(students$stress_score >= 6, "High", "Low"),
                               levels = c("Low", "High"))

# --- Explore ---
print(summary(students))

png("output/sleep_vs_stress.png", width = 800, height = 600)
plot(students$sleep_hours, students$stress_score, pch = 19, col = "#3366AA80",
     xlab = "Sleep (hours)", ylab = "Stress score (0-10)",
     main = "Sleep vs exam stress")
abline(lm(stress_score ~ sleep_hours, data = students), col = "red", lwd = 2)
invisible(dev.off())

# --- Train/test split (80/20) ---
train_id <- sample(nrow(students), floor(0.8 * nrow(students)))
# Drop stress_score: the target is made from it
model_data <- subset(students, select = -stress_score)
train <- model_data[train_id, ]
test  <- model_data[-train_id, ]

evaluate <- function(name, pred) {
  cm <- table(Actual = test$high_stress,
              Predicted = factor(pred, levels = c("Low", "High")))
  cat("\n==", name, "==\n")
  print(cm)
  cat("Accuracy:", round(sum(diag(cm)) / sum(cm), 3), "\n")
  cat("High-stress students caught:", round(cm["High", "High"] / sum(cm["High", ]), 3), "\n")
}

# Baseline: always guess the most common class
common <- names(which.max(table(train$high_stress)))
evaluate("Baseline", rep(common, nrow(test)))

logit <- glm(high_stress ~ ., data = train, family = binomial)
evaluate("Logistic regression",
         ifelse(predict(logit, test, type = "response") >= 0.5, "High", "Low"))

forest <- randomForest(high_stress ~ ., data = train, ntree = 500)
evaluate("Random forest", predict(forest, test))

png("output/feature_importance.png", width = 800, height = 600)
varImpPlot(forest, main = "What matters most for stress")
invisible(dev.off())

# --- Export results for the website ---
library(jsonlite)
score <- function(pred) {
  actual <- test$high_stress
  list(accuracy = mean(pred == actual),
       caught = mean(pred[actual == "High"] == "High"))
}
group <- cut(students$sleep_hours, c(0, 5, 6, 7, 8, 24),
             labels = c("5 or less", "5-6", "6-7", "7-8", "over 8"))
imp <- importance(forest)

results <- list(
  coef = as.list(coef(logit)),
  models = list(
    c(name = "Baseline (always Low)", score(rep(common, nrow(test)))),
    c(name = "Logistic regression",
      score(ifelse(predict(logit, test, type = "response") >= 0.5, "High", "Low"))),
    c(name = "Random forest", score(as.character(predict(forest, test))))),
  sleep = data.frame(group = levels(group),
                     stress = as.numeric(tapply(students$stress_score, group, mean))),
  importance = data.frame(feature = rownames(imp), value = imp[, 1], row.names = NULL)
)
writeLines(paste0("const RESULTS = ", toJSON(results, auto_unbox = TRUE, digits = 8), ";"),
           "results.js")
cat("\nSaved results.js for the website\n")
