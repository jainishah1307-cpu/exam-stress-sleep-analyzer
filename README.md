# Exam Stress & Sleep Impact Analyzer

A beginner machine learning project in R that predicts whether a student has **high exam stress** from sleep, study, screen time, exercise and caffeine.

> **Note:** the data is **simulated**. The relationships were written into the generator script, so the results show the method and are not findings about real students.

## Website
![Website screenshot](output/website.png)

Open `index.html` in a browser. R trains the models and saves `results.js`; JavaScript uses those values for the live prediction.

| File | Purpose |
|---|---|
| `R/` | Data generation and machine learning |
| `index.html`, `style.css`, `script.js` | Website |

## Machine learning in R
- Classification: logistic regression, decision tree, random forest, KNN, SVM, Naive Bayes
- Regression: linear, tree, random forest, SVM
- Clustering: k-means
- Evaluation: 10-fold cross-validation, AUC, RMSE, R²

## How to run the analysis
```r
install.packages(c("randomForest", "jsonlite", "e1071"))
```
Then, from the project folder:
```
Rscript R/01_generate_data.R
Rscript R/02_analyze_and_model.R
Rscript R/03_advanced_ml.R
```

## Results (test set of 120 students)
| Model | Accuracy | High-stress students caught |
|---|---|---|
| Baseline (always "Low") | 71.7% | 0% |
| Logistic regression | 80.8% | 55.9% |
| Random forest | 80.0% | 55.9% |

Both models beat the baseline, but still miss many high-stress students.

![Sleep vs stress](output/sleep_vs_stress.png)
![Feature importance](output/feature_importance.png)

## Next steps
- Collect real, anonymous survey data with consent
- Try a lower decision threshold to catch more high-stress students
- Use cross-validation
