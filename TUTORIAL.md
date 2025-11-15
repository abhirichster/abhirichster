# PyRcmdr Tutorial

This tutorial will guide you through using Python R Commander (PyRcmdr) for statistical analysis.

## Table of Contents
1. [Installation](#installation)
2. [Getting Started](#getting-started)
3. [Example 1: T-Test Analysis](#example-1-t-test-analysis)
4. [Example 2: Regression Analysis](#example-2-regression-analysis)
5. [Example 3: ANOVA](#example-3-anova)
6. [Example 4: Correlation Analysis](#example-4-correlation-analysis)
7. [Example 5: Chi-Square Test](#example-5-chi-square-test)
8. [Tips and Best Practices](#tips-and-best-practices)

---

## Installation

### Step 1: Install Python
Make sure you have Python 3.8+ installed:
```bash
python --version
```

### Step 2: Install Dependencies
```bash
pip install -r requirements.txt
```

Or install individually:
```bash
pip install pandas numpy scipy matplotlib seaborn scikit-learn openpyxl
```

### Step 3: Generate Sample Data
```bash
python generate_sample_data.py
```

This creates several CSV files you can use to practice.

---

## Getting Started

### Launch PyRcmdr
```bash
python rcmdr.py
```

You should see the main PyRcmdr window with:
- Menu bar at the top
- Dataset information panel
- Output window
- Status bar at the bottom

---

## Example 1: T-Test Analysis

**Scenario**: Compare test scores between control and treatment groups.

### Step-by-Step:

1. **Load the Data**
   - Click: `File > Import CSV`
   - Select: `sample_data_ttest.csv`
   - You should see: "Successfully loaded: sample_data_ttest.csv"

2. **View the Data**
   - Click: `Data > View Data`
   - Observe the columns: `group`, `score`, `age`, `gender`
   - Close the data viewer

3. **Check Summary Statistics**
   - Click: `Data > Summary Statistics`
   - Review mean, median, std for numeric columns

4. **Run Independent Samples t-test**
   - Click: `Statistics > Means > Independent Samples t-test`
   - Select dependent variable: `score`
   - Select grouping variable: `group`
   - Click: `Compute`

5. **Interpret Results**
   Look at the output window:
   - Group means and standard deviations
   - t-statistic
   - p-value
   - If p < 0.05: Significant difference between groups

6. **Visualize**
   - Click: `Graphs > Box Plot`
   - Select variable: `score`
   - Group by: `group`
   - Click: `Plot`

**What to look for:**
- Are the group means different?
- Is the p-value < 0.05?
- Do the box plots show visual separation?

---

## Example 2: Regression Analysis

**Scenario**: Predict exam scores based on hours studied.

### Step-by-Step:

1. **Load Data**
   - Click: `File > Import CSV`
   - Select: `sample_data_regression.csv`

2. **View Data**
   - Click: `Data > View Data`
   - Columns: `hours_studied`, `hours_sleep`, `motivation`, `exam_score`, `passed`

3. **Create Scatter Plot**
   - Click: `Graphs > Scatter Plot`
   - X variable: `hours_studied`
   - Y variable: `exam_score`
   - Click: `Plot`
   - Look for linear relationship

4. **Run Linear Regression**
   - Click: `Models > Linear Regression`
   - Y (dependent): `exam_score`
   - X (independent): Select `hours_studied`
   - Click: `Compute`

5. **Interpret Results**
   - **Intercept**: Starting point (score with 0 hours)
   - **Coefficient**: Change in score per hour studied
   - **R-squared**: Proportion of variance explained (higher is better)
   - **RMSE**: Average prediction error (lower is better)
   - View the fitted line plot

6. **Multiple Regression** (Optional)
   - Repeat regression
   - Select multiple X variables: `hours_studied`, `hours_sleep`, `motivation`
   - Compare R-squared with single predictor

**What to look for:**
- Is the coefficient positive (more hours → higher scores)?
- Is R-squared > 0.5 (good fit)?
- Does the fitted line match the data points?

---

## Example 3: ANOVA

**Scenario**: Compare response across three dose levels.

### Step-by-Step:

1. **Load Data**
   - Click: `File > Import CSV`
   - Select: `sample_data_anova.csv`

2. **View Data**
   - Columns: `dose_level` (Low, Medium, High), `response`, `batch`

3. **Descriptive Statistics by Group**
   - Click: `Graphs > Box Plot`
   - Variable: `response`
   - Group by: `dose_level`
   - Click: `Plot`

4. **Run One-Way ANOVA**
   - Click: `Statistics > Means > One-Way ANOVA`
   - Dependent variable: `response`
   - Grouping variable: `dose_level`
   - Click: `Compute`

5. **Interpret Results**
   - Review mean and SD for each group
   - F-statistic: Ratio of between-group to within-group variance
   - p-value < 0.05: At least one group differs

**What to look for:**
- Do the box plots show different medians?
- Is F-statistic large?
- Is p-value significant?

---

## Example 4: Correlation Analysis

**Scenario**: Examine relationships between health metrics.

### Step-by-Step:

1. **Load Data**
   - Click: `File > Import CSV`
   - Select: `sample_data_correlation.csv`

2. **View Data**
   - Columns: `height_cm`, `weight_kg`, `age_years`, `blood_pressure`, `cholesterol`

3. **Correlation Matrix**
   - Click: `Statistics > Summaries > Correlation Matrix`
   - Review correlations (range: -1 to 1)
   - Values near ±1: Strong correlation
   - Values near 0: Weak correlation

4. **Visualize Correlations**
   - Click: `Graphs > Heatmap`
   - A color-coded correlation matrix appears
   - Red: Positive correlation
   - Blue: Negative correlation

5. **Pair Plot** (Optional)
   - Click: `Graphs > Pair Plot`
   - Shows scatter plots for all pairs
   - Diagonal: Distribution histograms

6. **Scatter Plot for Specific Pair**
   - Click: `Graphs > Scatter Plot`
   - X: `height_cm`
   - Y: `weight_kg`
   - Look for linear pattern

**What to look for:**
- Which variables are strongly correlated?
- Are correlations positive or negative?
- Do scatter plots show linear relationships?

---

## Example 5: Chi-Square Test

**Scenario**: Test if smoking status is associated with disease.

### Step-by-Step:

1. **Load Data**
   - Click: `File > Import CSV`
   - Select: `sample_data_categorical.csv`

2. **Frequency Distribution**
   - Click: `Statistics > Summaries > Frequency Distribution`
   - Variable: `smoking_status`
   - Review counts

3. **Contingency Table** (Manual)
   - We'll create this with chi-square test

4. **Run Chi-Square Test**
   - Click: `Statistics > Proportions > Chi-Square Test`
   - First variable: `smoking_status`
   - Second variable: `disease`
   - Click: `Compute`

5. **Interpret Results**
   - Contingency table shows observed frequencies
   - Chi-square statistic: Deviation from independence
   - p-value < 0.05: Variables are associated

6. **Visualize**
   - Click: `Graphs > Bar Chart`
   - Variable: `smoking_status`
   - Create another for `disease`

**What to look for:**
- Is chi-square statistic large?
- Is p-value < 0.05?
- Does the contingency table show patterns?

---

## Tips and Best Practices

### Data Preparation
1. **Check for Missing Values**
   - Click: `Data > Data Info`
   - Review null counts
   - Use: `Data > Remove Missing Values` if needed

2. **Understand Your Data**
   - Always view data first
   - Check variable types (numeric vs categorical)
   - Review summary statistics

### Statistical Analysis
1. **Choose the Right Test**
   - **Comparing 2 groups**: t-test or Mann-Whitney
   - **Comparing 3+ groups**: ANOVA or Kruskal-Wallis
   - **Paired data**: Paired t-test or Wilcoxon
   - **Categorical associations**: Chi-square

2. **Check Assumptions**
   - Parametric tests assume normality
   - Use histograms to check distributions
   - If skewed, consider non-parametric tests

3. **Effect Size Matters**
   - p-value tells you IF there's an effect
   - Effect size tells you HOW BIG it is
   - Look at means, differences, R-squared

### Visualization
1. **Explore Before Testing**
   - Create plots before running tests
   - Visual inspection can reveal patterns

2. **Multiple Views**
   - Box plots: Show distributions and outliers
   - Histograms: Show shape of distribution
   - Scatter plots: Show relationships

### Interpretation
1. **p-value Guidelines**
   - p < 0.001: Very strong evidence
   - p < 0.01: Strong evidence
   - p < 0.05: Moderate evidence (conventional threshold)
   - p > 0.05: Insufficient evidence

2. **Report Your Findings**
   - Include descriptive statistics
   - Report test statistics and p-values
   - Provide confidence intervals (if available)
   - Describe practical significance

### Common Pitfalls
1. **Don't** assume causation from correlation
2. **Don't** ignore outliers without investigation
3. **Don't** run many tests without correction
4. **Do** visualize your data
5. **Do** check assumptions
6. **Do** report effect sizes

---

## Keyboard Shortcuts

Currently, PyRcmdr is menu-driven, but you can:
- Use Alt+F for File menu
- Use Alt+D for Data menu
- Use Alt+S for Statistics menu
- Use Alt+G for Graphs menu

---

## Exporting Results

### Copy Output
1. Select text in Output window
2. Ctrl+C (Cmd+C on Mac) to copy
3. Paste into your document

### Export Data
1. After processing data
2. Click: `File > Export CSV` or `Export Excel`
3. Save modified dataset

### Save Plots
- When a plot appears, use matplotlib's save button
- Or: right-click plot → Save image

---

## Next Steps

1. **Practice with Sample Data**
   - Run all examples above
   - Try different variable combinations
   - Compare different tests

2. **Use Your Own Data**
   - Prepare CSV/Excel file
   - Ensure proper column names (no spaces)
   - Remove special characters

3. **Learn More Statistics**
   - Understand test assumptions
   - Learn about effect sizes
   - Study proper interpretation

4. **Explore Advanced Features**
   - Multiple regression
   - Logistic regression
   - Non-parametric tests

---

## Troubleshooting

### Data won't load
- Check file format (CSV or Excel)
- Ensure no corrupted cells
- Try opening in spreadsheet software first

### Test fails
- Check for missing values
- Ensure correct variable types
- Verify grouping variables have correct levels

### Plot doesn't show
- Check if data has numeric values
- Ensure matplotlib backend is working
- Try restarting PyRcmdr

---

## Additional Resources

- **Statistics**: Khan Academy Statistics course
- **Python**: Official Python documentation
- **pandas**: pandas.pydata.org
- **Statistical Tests**: Wikipedia (surprisingly good!)

---

## Feedback

Found a bug? Have a suggestion?
Please open an issue on GitHub!

---

**Happy analyzing! 📊**
