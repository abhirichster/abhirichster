#!/usr/bin/env python3
"""
Generate Sample Datasets for PyRcmdr Testing

This script creates various sample datasets to demonstrate
PyRcmdr's capabilities.
"""

import pandas as pd
import numpy as np


def generate_ttest_data():
    """Generate data for t-test example"""
    np.random.seed(42)

    # Independent samples t-test data
    data = pd.DataFrame({
        'group': ['Control']*30 + ['Treatment']*30,
        'score': np.concatenate([
            np.random.normal(50, 10, 30),  # Control group
            np.random.normal(55, 10, 30)   # Treatment group
        ]),
        'age': np.random.randint(18, 65, 60),
        'gender': np.random.choice(['M', 'F'], 60)
    })

    data.to_csv('sample_data_ttest.csv', index=False)
    print("✓ Created: sample_data_ttest.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_anova_data():
    """Generate data for ANOVA example"""
    np.random.seed(123)

    # One-way ANOVA data with 3 groups
    groups = []
    scores = []

    for group, mean in [('Low', 45), ('Medium', 55), ('High', 65)]:
        n = 25
        groups.extend([group] * n)
        scores.extend(np.random.normal(mean, 8, n))

    data = pd.DataFrame({
        'dose_level': groups,
        'response': scores,
        'batch': np.random.choice(['A', 'B', 'C'], len(groups))
    })

    data.to_csv('sample_data_anova.csv', index=False)
    print("✓ Created: sample_data_anova.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_regression_data():
    """Generate data for regression example"""
    np.random.seed(456)

    n = 100
    hours_studied = np.random.uniform(0, 50, n)
    hours_sleep = np.random.uniform(4, 10, n)
    motivation = np.random.uniform(1, 10, n)

    # Linear relationship with some noise
    exam_score = (
        1.5 * hours_studied +
        2.0 * hours_sleep +
        3.0 * motivation +
        np.random.normal(0, 8, n)
    )

    # Clip to 0-100 range
    exam_score = np.clip(exam_score, 0, 100)

    data = pd.DataFrame({
        'hours_studied': hours_studied,
        'hours_sleep': hours_sleep,
        'motivation': motivation,
        'exam_score': exam_score,
        'passed': (exam_score >= 60).astype(int)
    })

    data.to_csv('sample_data_regression.csv', index=False)
    print("✓ Created: sample_data_regression.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_categorical_data():
    """Generate data for chi-square test"""
    np.random.seed(789)

    n = 200

    # Create dependent relationship between smoking and disease
    smoking = np.random.choice(['Non-smoker', 'Smoker'], n, p=[0.6, 0.4])
    disease = []

    for s in smoking:
        if s == 'Non-smoker':
            disease.append(np.random.choice(['No', 'Yes'], p=[0.85, 0.15]))
        else:
            disease.append(np.random.choice(['No', 'Yes'], p=[0.60, 0.40]))

    data = pd.DataFrame({
        'smoking_status': smoking,
        'disease': disease,
        'age_group': np.random.choice(['18-30', '31-50', '51+'], n),
        'education': np.random.choice(['High School', 'Bachelor', 'Graduate'], n)
    })

    data.to_csv('sample_data_categorical.csv', index=False)
    print("✓ Created: sample_data_categorical.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_correlation_data():
    """Generate data for correlation analysis"""
    np.random.seed(321)

    n = 80

    # Create correlated variables
    height = np.random.normal(170, 10, n)
    weight = 0.8 * height + np.random.normal(0, 5, n)
    age = np.random.randint(20, 70, n)
    blood_pressure = 0.5 * age + 0.3 * weight + np.random.normal(0, 10, n)

    data = pd.DataFrame({
        'height_cm': height,
        'weight_kg': weight,
        'age_years': age,
        'blood_pressure': blood_pressure,
        'cholesterol': np.random.normal(200, 30, n)
    })

    data.to_csv('sample_data_correlation.csv', index=False)
    print("✓ Created: sample_data_correlation.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_paired_data():
    """Generate data for paired t-test"""
    np.random.seed(654)

    n = 30
    subject_id = range(1, n + 1)

    # Before and after measurements
    before = np.random.normal(140, 15, n)  # Blood pressure before treatment
    after = before - np.random.normal(10, 5, n)  # Generally lower after treatment

    data = pd.DataFrame({
        'subject_id': subject_id,
        'bp_before': before,
        'bp_after': after,
        'age': np.random.randint(30, 70, n),
        'gender': np.random.choice(['M', 'F'], n)
    })

    data.to_csv('sample_data_paired.csv', index=False)
    print("✓ Created: sample_data_paired.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_time_series_data():
    """Generate simple time series data"""
    np.random.seed(987)

    n = 100
    dates = pd.date_range('2023-01-01', periods=n, freq='D')

    # Trend + seasonality + noise
    trend = np.linspace(100, 150, n)
    seasonal = 10 * np.sin(np.linspace(0, 4*np.pi, n))
    noise = np.random.normal(0, 5, n)

    sales = trend + seasonal + noise

    data = pd.DataFrame({
        'date': dates,
        'sales': sales,
        'advertising': np.random.uniform(1000, 5000, n),
        'temperature': np.random.normal(20, 5, n)
    })

    data.to_csv('sample_data_timeseries.csv', index=False)
    print("✓ Created: sample_data_timeseries.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def generate_iris_like_data():
    """Generate data similar to iris dataset"""
    np.random.seed(111)

    species_params = {
        'setosa': {'sepal_length': (5.0, 0.35), 'sepal_width': (3.4, 0.38),
                   'petal_length': (1.5, 0.17), 'petal_width': (0.2, 0.1)},
        'versicolor': {'sepal_length': (5.9, 0.52), 'sepal_width': (2.8, 0.31),
                       'petal_length': (4.3, 0.47), 'petal_width': (1.3, 0.2)},
        'virginica': {'sepal_length': (6.6, 0.64), 'sepal_width': (3.0, 0.32),
                      'petal_length': (5.6, 0.55), 'petal_width': (2.0, 0.27)}
    }

    data_list = []

    for species, params in species_params.items():
        n = 50
        for i in range(n):
            row = {'species': species}
            for feature, (mean, std) in params.items():
                row[feature] = np.random.normal(mean, std)
            data_list.append(row)

    data = pd.DataFrame(data_list)

    data.to_csv('sample_data_iris.csv', index=False)
    print("✓ Created: sample_data_iris.csv")
    print(f"  - {len(data)} observations")
    print(f"  - Variables: {', '.join(data.columns)}")
    print()


def main():
    """Generate all sample datasets"""
    print("="*60)
    print("Generating Sample Datasets for PyRcmdr")
    print("="*60)
    print()

    generate_ttest_data()
    generate_anova_data()
    generate_regression_data()
    generate_categorical_data()
    generate_correlation_data()
    generate_paired_data()
    generate_time_series_data()
    generate_iris_like_data()

    print("="*60)
    print("All sample datasets created successfully!")
    print("="*60)
    print()
    print("You can now use these files in PyRcmdr:")
    print("1. Run: python rcmdr.py")
    print("2. Click File > Import CSV")
    print("3. Select any of the generated CSV files")
    print("4. Explore the data and run analyses!")


if __name__ == "__main__":
    main()
