# More machine learning: cross-validation, 6 classifiers, regression, clustering.
# Run after 02_analyze_and_model.R (it adds to results.js).
library(randomForest)
library(rpart)     # decision tree
library(class)     # k-nearest neighbours
library(e1071)     # SVM and Naive Bayes
library(jsonlite)
set.seed(42)

students <- read.csv("data/students.csv")
features <- c("sleep_hours", "study_hours", "screen_time", "exercise_days", "caffeine_cups")
students$high <- factor(ifelse(students$stress_score >= 6, "High", "Low"), levels = c("Low", "High"))

# Every student is tested exactly once, by a model that never saw them
folds <- sample(rep(1:10, length.out = nrow(students)))

# --- 1. Classification: each function returns P(High stress) ---
f <- reformulate(features, "high")
classifiers <- list(
  "Logistic regression" = function(tr, te)
    predict(glm(f, tr, family = binomial), te, type = "response"),
  "Decision tree" = function(tr, te)
    predict(rpart(f, tr, method = "class"), te)[, "High"],
  "Random forest" = function(tr, te)
    predict(randomForest(f, tr), te, type = "prob")[, "High"],
  "K-nearest neighbours" = function(tr, te) {
    x <- scale(tr[features])
    y <- scale(te[features], attr(x, "scaled:center"), attr(x, "scaled:scale"))
    p <- knn(x, y, tr$high, k = 15, prob = TRUE, use.all = TRUE)
    ifelse(p == "High", attr(p, "prob"), 1 - attr(p, "prob"))
  },
  "Support vector machine" = function(tr, te) {
    m <- svm(f, tr, probability = TRUE)
    attr(predict(m, te, probability = TRUE), "probabilities")[, "High"]
  },
  "Naive Bayes" = function(tr, te)
    predict(naiveBayes(f, tr), te, type = "raw")[, "High"]
)

# AUC: chance a High student is ranked above a Low student (0.5 = guessing, 1 = perfect)
auc <- function(p, actual) {
  pos <- actual == "High"
  (sum(rank(p)[pos]) - sum(pos) * (sum(pos) + 1) / 2) / (sum(pos) * sum(!pos))
}

comparison <- do.call(rbind, lapply(names(classifiers), function(name) {
  p <- numeric(nrow(students))
  for (k in 1:10) p[folds == k] <- classifiers[[name]](students[folds != k, ], students[folds == k, ])
  pred <- ifelse(p >= 0.5, "High", "Low")
  data.frame(name = name, accuracy = mean(pred == students$high),
             caught = mean(pred[students$high == "High"] == "High"),
             auc = auc(p, students$high))
}))
comparison <- comparison[order(-comparison$auc), ]
cat("\n== Classification (10-fold cross-validation) ==\n"); print(comparison, row.names = FALSE)

# --- 2. Regression: predict the stress score itself ---
g <- reformulate(features, "stress_score")
regressors <- list(
  "Linear regression" = function(tr, te) predict(lm(g, tr), te),
  "Regression tree"   = function(tr, te) predict(rpart(g, tr), te),
  "Random forest"     = function(tr, te) predict(randomForest(g, tr), te),
  "Support vector regression" = function(tr, te) predict(svm(g, tr), te)
)
regression <- do.call(rbind, lapply(names(regressors), function(name) {
  p <- numeric(nrow(students))
  for (k in 1:10) p[folds == k] <- regressors[[name]](students[folds != k, ], students[folds == k, ])
  err <- students$stress_score - p
  data.frame(name = name, rmse = sqrt(mean(err^2)),
             r2 = 1 - sum(err^2) / sum((students$stress_score - mean(students$stress_score))^2))
}))
regression <- regression[order(regression$rmse), ]
cat("\n== Regression ==\n"); print(regression, row.names = FALSE)

# --- 3. Clustering: group students with similar habits (stress is not used) ---
x <- scale(students[features])
km <- kmeans(x, centers = 3, nstart = 25)
avg <- aggregate(students[c(features, "stress_score")], list(cluster = km$cluster), mean)
ord <- order(avg$stress_score)
avg <- avg[ord, ]
avg$size <- as.vector(table(km$cluster))[ord]
cat("\n== Clusters ==\n"); print(avg, row.names = FALSE)

# --- Add everything to the website's results file ---
results <- fromJSON(sub(";\\s*$", "", sub("^const RESULTS = ", "",
                    paste(readLines("results.js"), collapse = ""))), simplifyVector = FALSE)
results$cv <- comparison
results$regression <- regression
results$linear <- as.list(coef(lm(g, students)))
results$clusters <- list(center = as.list(attr(x, "scaled:center")),
                         scale = as.list(attr(x, "scaled:scale")),
                         centers = as.data.frame(km$centers[ord, ]),
                         summary = avg)
results$points <- students[c("sleep_hours", "stress_score")]
writeLines(paste0("const RESULTS = ", toJSON(results, auto_unbox = TRUE, digits = 8), ";"), "results.js")
cat("\nUpdated results.js\n")
