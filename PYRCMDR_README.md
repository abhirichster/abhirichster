# Python R Commander (PyRcmdr)

A platform-independent GUI-based statistical analysis tool for Python, inspired by R Commander (Rcmdr).

![Python Version](https://img.shields.io/badge/python-3.8+-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)

## Overview

PyRcmdr is a graphical user interface for performing statistical analyses in Python, designed to make statistical computing accessible without requiring programming knowledge. It's inspired by the R Commander package but built entirely in Python using modern data science libraries.

## Features

### Data Management
- **Import/Export**: Load data from CSV and Excel files
- **Data Viewing**: Browse your dataset in a spreadsheet-like interface
- **Data Cleaning**: Remove missing values, filter rows, select columns
- **Data Summary**: Quick overview of dataset structure and statistics

### Descriptive Statistics
- Summary statistics (mean, median, SD, quartiles, etc.)
- Frequency distributions
- Correlation matrices
- Data visualization

### Statistical Tests

#### Parametric Tests
- **One-sample t-test**: Test if a sample mean differs from a hypothesized value
- **Independent samples t-test**: Compare means between two groups
- **Paired t-test**: Compare means of related samples
- **One-way ANOVA**: Compare means across multiple groups

#### Non-Parametric Tests
- **Mann-Whitney U test**: Non-parametric alternative to independent t-test
- **Kruskal-Wallis test**: Non-parametric alternative to one-way ANOVA
- **Wilcoxon signed-rank test**: Non-parametric alternative to paired t-test

#### Categorical Data Analysis
- **Chi-square test**: Test independence between categorical variables

### Visualizations
- **Histogram**: Distribution of continuous variables
- **Box Plot**: Display quartiles and outliers
- **Scatter Plot**: Relationship between two continuous variables
- **Bar Chart**: Frequency of categorical variables
- **Line Plot**: Trends over sequence/time
- **Pair Plot**: Matrix of scatter plots for multiple variables
- **Heatmap**: Correlation matrix visualization

### Regression Analysis
- **Linear Regression**: Model relationship between continuous variables
- **Logistic Regression**: Model binary outcomes

## Installation

### Prerequisites
- Python 3.8 or higher
- tkinter (usually comes with Python)

### Install Dependencies

```bash
# Clone or download the repository
git clone https://github.com/yourusername/pyrcmdr.git
cd pyrcmdr

# Install required packages
pip install -r requirements.txt
```

Or install packages individually:

```bash
pip install pandas numpy scipy matplotlib seaborn scikit-learn openpyxl
```

## Usage

### Starting PyRcmdr

```bash
python rcmdr.py
```

Or make it executable (Linux/Mac):

```bash
chmod +x rcmdr.py
./rcmdr.py
```

### Quick Start Guide

1. **Load Your Data**
   - Click `File > Import CSV` or `File > Import Excel`
   - Select your data file
   - The dataset information will appear in the top panel

2. **Explore Your Data**
   - Click `Data > View Data` to see your dataset
   - Click `Data > Summary Statistics` for quick overview
   - Use `Statistics > Summaries > Descriptive Statistics` for detailed stats

3. **Run Statistical Tests**
   - Navigate to `Statistics` menu
   - Select appropriate test (e.g., `Means > Independent Samples t-test`)
   - Choose variables from dropdown menus
   - Click "Compute"
   - Results appear in the Output window

4. **Create Visualizations**
   - Navigate to `Graphs` menu
   - Select plot type (e.g., `Histogram`)
   - Choose variables
   - Click "Plot"

5. **Export Results**
   - Use `File > Export CSV` or `File > Export Excel` to save processed data
   - Copy results from Output window for reports

## Example Datasets

### Example 1: T-Test Analysis

```python
# Create sample data
import pandas as pd
import numpy as np

np.random.seed(42)
data = pd.DataFrame({
    'group': ['Control']*30 + ['Treatment']*30,
    'score': np.concatenate([
        np.random.normal(50, 10, 30),  # Control group
        np.random.normal(55, 10, 30)   # Treatment group
    ])
})

data.to_csv('example_ttest.csv', index=False)
```

Then in PyRcmdr:
1. Load `example_ttest.csv`
2. Go to `Statistics > Means > Independent Samples t-test`
3. Set dependent variable: `score`
4. Set grouping variable: `group`
5. View results

### Example 2: Regression Analysis

```python
# Create sample data
import pandas as pd
import numpy as np

np.random.seed(42)
x = np.random.uniform(0, 100, 100)
y = 2.5 * x + 10 + np.random.normal(0, 10, 100)

data = pd.DataFrame({
    'hours_studied': x,
    'exam_score': y
})

data.to_csv('example_regression.csv', index=False)
```

Then in PyRcmdr:
1. Load `example_regression.csv`
2. Go to `Models > Linear Regression`
3. Set Y (dependent): `exam_score`
4. Set X (independent): `hours_studied`
5. View regression results and plot

## Screenshot Examples

### Main Interface
The main window consists of:
- **Menu Bar**: Access all features
- **Dataset Information Panel**: Shows active dataset and quick stats
- **Output Window**: Displays results of analyses
- **Status Bar**: Shows current operation status

### Statistical Output
All statistical tests provide:
- Descriptive statistics for variables
- Test statistics and p-values
- Interpretation (significant/not significant at α = 0.05)
- Formatted, easy-to-read output

## Supported File Formats

- **CSV** (.csv): Comma-separated values
- **Excel** (.xlsx, .xls): Microsoft Excel files

## Statistical Output Interpretation

### P-values
- **p < 0.05**: Result is statistically significant (reject null hypothesis)
- **p ≥ 0.05**: Result is not statistically significant (fail to reject null hypothesis)

### Test Statistics
- **t-statistic**: Used in t-tests; larger absolute values indicate stronger effects
- **F-statistic**: Used in ANOVA; larger values indicate stronger group differences
- **Chi-square**: Used in categorical tests; larger values indicate stronger associations
- **R-squared**: In regression, proportion of variance explained (0-1 scale)

## Comparison with R Commander

| Feature | R Commander | PyRcmdr |
|---------|------------|---------|
| Language | R | Python |
| GUI Framework | Tcl/Tk | tkinter |
| Data Structures | data.frame | pandas DataFrame |
| Statistics | R stats | scipy.stats |
| Plotting | R graphics | matplotlib/seaborn |
| Machine Learning | Various R packages | scikit-learn |

## Technical Details

### Architecture
- **GUI**: Built with tkinter (Python's standard GUI library)
- **Data Handling**: pandas DataFrames
- **Statistics**: scipy.stats for statistical tests
- **Visualization**: matplotlib and seaborn
- **Machine Learning**: scikit-learn for regression models

### Data Flow
1. User imports data → pandas DataFrame
2. User selects analysis → Dialog appears
3. User configures analysis → Code executed
4. Results displayed in Output window
5. Plots shown in separate matplotlib windows

## Limitations

- **Large Datasets**: GUI may be slow with datasets > 100,000 rows
- **Advanced Models**: Limited to basic regression; no mixed models, time series, etc.
- **Missing Features**: Some R Commander features not yet implemented
- **Platform**: Best on desktop; not designed for mobile/web

## Future Enhancements

Potential features for future versions:
- [ ] More advanced regression models (polynomial, ridge, lasso)
- [ ] Time series analysis
- [ ] Survival analysis
- [ ] Mixed-effects models
- [ ] Power analysis tools
- [ ] Custom plot styling
- [ ] Export plots as images
- [ ] Script generation (show Python code for reproducibility)
- [ ] Data transformation tools
- [ ] Multiple dataset management
- [ ] Undo/redo functionality

## Troubleshooting

### Common Issues

**Problem**: "tkinter not found"
```bash
# Ubuntu/Debian
sudo apt-get install python3-tk

# macOS (usually pre-installed)
# If needed, reinstall Python from python.org

# Windows (usually pre-installed with Python)
```

**Problem**: "Module not found" errors
```bash
# Install all dependencies
pip install -r requirements.txt
```

**Problem**: Plots not showing
```bash
# Ensure matplotlib backend is configured
# Try running with different backend:
export MPLBACKEND=TkAgg
python rcmdr.py
```

**Problem**: Excel files won't load
```bash
# Install Excel support
pip install openpyxl xlrd
```

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Acknowledgments

- Inspired by **R Commander** (Rcmdr) by John Fox
- Built with Python's excellent data science ecosystem:
  - pandas
  - NumPy
  - SciPy
  - matplotlib
  - seaborn
  - scikit-learn

## Contact

For questions, issues, or suggestions, please open an issue on GitHub.

## References

- R Commander: https://socialsciences.mcmaster.ca/jfox/Misc/Rcmdr/
- pandas: https://pandas.pydata.org/
- scipy.stats: https://docs.scipy.org/doc/scipy/reference/stats.html
- matplotlib: https://matplotlib.org/
- scikit-learn: https://scikit-learn.org/

---

**Made with Python** 🐍
