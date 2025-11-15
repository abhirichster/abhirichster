#!/usr/bin/env python3
"""
Python R Commander (PyRcmdr)
A GUI-based statistical analysis tool for Python, inspired by R Commander.
"""

import tkinter as tk
from tkinter import ttk, filedialog, messagebox, scrolledtext
import pandas as pd
import numpy as np
from scipy import stats
import matplotlib.pyplot as plt
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg
import seaborn as sns
from typing import Optional
import sys


class PyRcmdr:
    """Main application class for Python R Commander"""

    def __init__(self, root):
        self.root = root
        self.root.title("Python R Commander (PyRcmdr)")
        self.root.geometry("1200x800")

        # Data storage
        self.data: Optional[pd.DataFrame] = None
        self.data_name = "No active dataset"

        # Configure style
        self.style = ttk.Style()
        self.style.theme_use('clam')

        # Create main menu
        self.create_menu()

        # Create main layout
        self.create_layout()

        # Status bar
        self.create_status_bar()

        # Welcome message
        self.log_message("Welcome to Python R Commander!")
        self.log_message("Load a dataset to begin analysis.")

    def create_menu(self):
        """Create the main menu bar"""
        menubar = tk.Menu(self.root)
        self.root.config(menu=menubar)

        # File Menu
        file_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="File", menu=file_menu)
        file_menu.add_command(label="Import CSV...", command=self.import_csv)
        file_menu.add_command(label="Import Excel...", command=self.import_excel)
        file_menu.add_separator()
        file_menu.add_command(label="Export CSV...", command=self.export_csv)
        file_menu.add_command(label="Export Excel...", command=self.export_excel)
        file_menu.add_separator()
        file_menu.add_command(label="Exit", command=self.root.quit)

        # Data Menu
        data_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Data", menu=data_menu)
        data_menu.add_command(label="View Data", command=self.view_data)
        data_menu.add_command(label="Summary Statistics", command=self.summary_statistics)
        data_menu.add_command(label="Data Info", command=self.data_info)
        data_menu.add_separator()
        data_menu.add_command(label="Filter Rows...", command=self.filter_rows)
        data_menu.add_command(label="Select Columns...", command=self.select_columns)
        data_menu.add_command(label="Remove Missing Values", command=self.remove_missing)

        # Statistics Menu
        stats_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Statistics", menu=stats_menu)

        # Summaries submenu
        summaries_menu = tk.Menu(stats_menu, tearoff=0)
        stats_menu.add_cascade(label="Summaries", menu=summaries_menu)
        summaries_menu.add_command(label="Descriptive Statistics", command=self.descriptive_stats)
        summaries_menu.add_command(label="Frequency Distribution", command=self.frequency_dist)
        summaries_menu.add_command(label="Correlation Matrix", command=self.correlation_matrix)

        # Means submenu
        means_menu = tk.Menu(stats_menu, tearoff=0)
        stats_menu.add_cascade(label="Means", menu=means_menu)
        means_menu.add_command(label="One-Sample t-test", command=self.one_sample_ttest)
        means_menu.add_command(label="Independent Samples t-test", command=self.independent_ttest)
        means_menu.add_command(label="Paired t-test", command=self.paired_ttest)
        means_menu.add_command(label="One-Way ANOVA", command=self.one_way_anova)

        # Proportions submenu
        prop_menu = tk.Menu(stats_menu, tearoff=0)
        stats_menu.add_cascade(label="Proportions", menu=prop_menu)
        prop_menu.add_command(label="Chi-Square Test", command=self.chi_square_test)

        # Non-parametric submenu
        nonparam_menu = tk.Menu(stats_menu, tearoff=0)
        stats_menu.add_cascade(label="Non-parametric Tests", menu=nonparam_menu)
        nonparam_menu.add_command(label="Mann-Whitney U Test", command=self.mann_whitney_test)
        nonparam_menu.add_command(label="Kruskal-Wallis Test", command=self.kruskal_wallis_test)
        nonparam_menu.add_command(label="Wilcoxon Signed-Rank Test", command=self.wilcoxon_test)

        # Graphs Menu
        graphs_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Graphs", menu=graphs_menu)
        graphs_menu.add_command(label="Histogram", command=self.plot_histogram)
        graphs_menu.add_command(label="Box Plot", command=self.plot_boxplot)
        graphs_menu.add_command(label="Scatter Plot", command=self.plot_scatter)
        graphs_menu.add_command(label="Bar Chart", command=self.plot_bar)
        graphs_menu.add_command(label="Line Plot", command=self.plot_line)
        graphs_menu.add_separator()
        graphs_menu.add_command(label="Pair Plot", command=self.plot_pairplot)
        graphs_menu.add_command(label="Heatmap", command=self.plot_heatmap)

        # Models Menu
        models_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Models", menu=models_menu)
        models_menu.add_command(label="Linear Regression", command=self.linear_regression)
        models_menu.add_command(label="Logistic Regression", command=self.logistic_regression)

        # Help Menu
        help_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Help", menu=help_menu)
        help_menu.add_command(label="About", command=self.show_about)
        help_menu.add_command(label="Help", command=self.show_help)

    def create_layout(self):
        """Create the main application layout"""
        # Create paned window for resizable sections
        paned = ttk.PanedWindow(self.root, orient=tk.VERTICAL)
        paned.pack(fill=tk.BOTH, expand=True, padx=5, pady=5)

        # Top frame - Dataset info and quick actions
        top_frame = ttk.LabelFrame(paned, text="Dataset Information", padding=10)
        paned.add(top_frame, weight=1)

        self.dataset_label = ttk.Label(
            top_frame,
            text=f"Active Dataset: {self.data_name}",
            font=('Arial', 10, 'bold')
        )
        self.dataset_label.pack(anchor='w')

        self.info_label = ttk.Label(top_frame, text="No dataset loaded")
        self.info_label.pack(anchor='w', pady=5)

        # Quick actions frame
        actions_frame = ttk.Frame(top_frame)
        actions_frame.pack(fill=tk.X, pady=5)

        ttk.Button(
            actions_frame,
            text="Import CSV",
            command=self.import_csv
        ).pack(side=tk.LEFT, padx=2)

        ttk.Button(
            actions_frame,
            text="View Data",
            command=self.view_data
        ).pack(side=tk.LEFT, padx=2)

        ttk.Button(
            actions_frame,
            text="Summary",
            command=self.summary_statistics
        ).pack(side=tk.LEFT, padx=2)

        # Middle frame - Output window
        output_frame = ttk.LabelFrame(paned, text="Output", padding=10)
        paned.add(output_frame, weight=3)

        # Create scrolled text widget for output
        self.output_text = scrolledtext.ScrolledText(
            output_frame,
            wrap=tk.WORD,
            width=80,
            height=20,
            font=('Courier', 10)
        )
        self.output_text.pack(fill=tk.BOTH, expand=True)

        # Configure tags for colored output
        self.output_text.tag_config('header', font=('Courier', 10, 'bold'), foreground='blue')
        self.output_text.tag_config('error', foreground='red')
        self.output_text.tag_config('success', foreground='green')

    def create_status_bar(self):
        """Create status bar at the bottom"""
        self.status_bar = ttk.Label(
            self.root,
            text="Ready",
            relief=tk.SUNKEN,
            anchor=tk.W
        )
        self.status_bar.pack(side=tk.BOTTOM, fill=tk.X)

    def log_message(self, message, tag='normal'):
        """Log a message to the output window"""
        self.output_text.insert(tk.END, message + "\n", tag)
        self.output_text.see(tk.END)
        self.status_bar.config(text=message)

    def clear_output(self):
        """Clear the output window"""
        self.output_text.delete('1.0', tk.END)

    def update_dataset_info(self):
        """Update dataset information display"""
        if self.data is not None:
            n_rows, n_cols = self.data.shape
            info = f"Rows: {n_rows}, Columns: {n_cols}"
            self.info_label.config(text=info)
            self.dataset_label.config(text=f"Active Dataset: {self.data_name}")
        else:
            self.info_label.config(text="No dataset loaded")
            self.dataset_label.config(text="Active Dataset: None")

    # ========== File Operations ==========

    def import_csv(self):
        """Import data from CSV file"""
        filename = filedialog.askopenfilename(
            title="Select CSV file",
            filetypes=[("CSV files", "*.csv"), ("All files", "*.*")]
        )
        if filename:
            try:
                self.data = pd.read_csv(filename)
                self.data_name = filename.split('/')[-1]
                self.update_dataset_info()
                self.log_message(f"Successfully loaded: {self.data_name}", 'success')
                self.log_message(f"Dataset shape: {self.data.shape}")
            except Exception as e:
                self.log_message(f"Error loading CSV: {str(e)}", 'error')
                messagebox.showerror("Error", f"Failed to load CSV:\n{str(e)}")

    def import_excel(self):
        """Import data from Excel file"""
        filename = filedialog.askopenfilename(
            title="Select Excel file",
            filetypes=[("Excel files", "*.xlsx *.xls"), ("All files", "*.*")]
        )
        if filename:
            try:
                self.data = pd.read_excel(filename)
                self.data_name = filename.split('/')[-1]
                self.update_dataset_info()
                self.log_message(f"Successfully loaded: {self.data_name}", 'success')
                self.log_message(f"Dataset shape: {self.data.shape}")
            except Exception as e:
                self.log_message(f"Error loading Excel: {str(e)}", 'error')
                messagebox.showerror("Error", f"Failed to load Excel:\n{str(e)}")

    def export_csv(self):
        """Export data to CSV file"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset to export")
            return

        filename = filedialog.asksaveasfilename(
            title="Save as CSV",
            defaultextension=".csv",
            filetypes=[("CSV files", "*.csv"), ("All files", "*.*")]
        )
        if filename:
            try:
                self.data.to_csv(filename, index=False)
                self.log_message(f"Data exported to: {filename}", 'success')
            except Exception as e:
                self.log_message(f"Error exporting CSV: {str(e)}", 'error')
                messagebox.showerror("Error", f"Failed to export CSV:\n{str(e)}")

    def export_excel(self):
        """Export data to Excel file"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset to export")
            return

        filename = filedialog.asksaveasfilename(
            title="Save as Excel",
            defaultextension=".xlsx",
            filetypes=[("Excel files", "*.xlsx"), ("All files", "*.*")]
        )
        if filename:
            try:
                self.data.to_excel(filename, index=False)
                self.log_message(f"Data exported to: {filename}", 'success')
            except Exception as e:
                self.log_message(f"Error exporting Excel: {str(e)}", 'error')
                messagebox.showerror("Error", f"Failed to export Excel:\n{str(e)}")

    # ========== Data Operations ==========

    def view_data(self):
        """Display the dataset in a new window"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        # Create new window
        view_window = tk.Toplevel(self.root)
        view_window.title(f"Data Viewer - {self.data_name}")
        view_window.geometry("800x600")

        # Create frame for tree and scrollbars
        frame = ttk.Frame(view_window)
        frame.pack(fill=tk.BOTH, expand=True, padx=5, pady=5)

        # Create scrollbars
        vsb = ttk.Scrollbar(frame, orient="vertical")
        hsb = ttk.Scrollbar(frame, orient="horizontal")

        # Create treeview
        tree = ttk.Treeview(
            frame,
            columns=list(self.data.columns),
            show='headings',
            yscrollcommand=vsb.set,
            xscrollcommand=hsb.set
        )

        vsb.config(command=tree.yview)
        hsb.config(command=tree.xview)

        # Configure columns
        for col in self.data.columns:
            tree.heading(col, text=col)
            tree.column(col, width=100)

        # Insert data
        for idx, row in self.data.iterrows():
            tree.insert("", tk.END, values=list(row))

        # Pack widgets
        tree.grid(row=0, column=0, sticky='nsew')
        vsb.grid(row=0, column=1, sticky='ns')
        hsb.grid(row=1, column=0, sticky='ew')

        frame.grid_rowconfigure(0, weight=1)
        frame.grid_columnconfigure(0, weight=1)

    def summary_statistics(self):
        """Display summary statistics"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        self.clear_output()
        self.log_message("="*60, 'header')
        self.log_message("SUMMARY STATISTICS", 'header')
        self.log_message("="*60, 'header')
        self.log_message("")
        self.log_message(str(self.data.describe()))

    def data_info(self):
        """Display dataset information"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        self.clear_output()
        self.log_message("="*60, 'header')
        self.log_message("DATASET INFORMATION", 'header')
        self.log_message("="*60, 'header')
        self.log_message("")
        self.log_message(f"Dataset: {self.data_name}")
        self.log_message(f"Shape: {self.data.shape[0]} rows × {self.data.shape[1]} columns")
        self.log_message("")
        self.log_message("Column Information:")
        self.log_message("-" * 60)

        for col in self.data.columns:
            dtype = self.data[col].dtype
            null_count = self.data[col].isnull().sum()
            self.log_message(f"{col:30s} {str(dtype):15s} {null_count} nulls")

        self.log_message("")
        self.log_message(f"Total missing values: {self.data.isnull().sum().sum()}")

    def descriptive_stats(self):
        """Show descriptive statistics for selected column"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        # Get numeric columns
        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        if not numeric_cols:
            messagebox.showwarning("Warning", "No numeric columns in dataset")
            return

        # Create dialog to select column
        dialog = tk.Toplevel(self.root)
        dialog.title("Select Column")
        dialog.geometry("300x150")

        ttk.Label(dialog, text="Select column:").pack(pady=10)

        column_var = tk.StringVar()
        column_combo = ttk.Combobox(dialog, textvariable=column_var, values=numeric_cols)
        column_combo.pack(pady=5)
        column_combo.current(0)

        def compute():
            col = column_var.get()
            data_col = self.data[col].dropna()

            self.clear_output()
            self.log_message("="*60, 'header')
            self.log_message(f"DESCRIPTIVE STATISTICS: {col}", 'header')
            self.log_message("="*60, 'header')
            self.log_message("")
            self.log_message(f"Count:        {len(data_col)}")
            self.log_message(f"Mean:         {data_col.mean():.4f}")
            self.log_message(f"Std Dev:      {data_col.std():.4f}")
            self.log_message(f"Minimum:      {data_col.min():.4f}")
            self.log_message(f"25th %ile:    {data_col.quantile(0.25):.4f}")
            self.log_message(f"Median:       {data_col.median():.4f}")
            self.log_message(f"75th %ile:    {data_col.quantile(0.75):.4f}")
            self.log_message(f"Maximum:      {data_col.max():.4f}")
            self.log_message(f"Skewness:     {data_col.skew():.4f}")
            self.log_message(f"Kurtosis:     {data_col.kurtosis():.4f}")

            dialog.destroy()

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def frequency_dist(self):
        """Show frequency distribution for selected column"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        # Create dialog to select column
        dialog = tk.Toplevel(self.root)
        dialog.title("Frequency Distribution")
        dialog.geometry("300x150")

        ttk.Label(dialog, text="Select column:").pack(pady=10)

        column_var = tk.StringVar()
        column_combo = ttk.Combobox(dialog, textvariable=column_var, values=list(self.data.columns))
        column_combo.pack(pady=5)
        column_combo.current(0)

        def compute():
            col = column_var.get()
            freq = self.data[col].value_counts().sort_index()

            self.clear_output()
            self.log_message("="*60, 'header')
            self.log_message(f"FREQUENCY DISTRIBUTION: {col}", 'header')
            self.log_message("="*60, 'header')
            self.log_message("")
            self.log_message(str(freq))

            dialog.destroy()

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def correlation_matrix(self):
        """Display correlation matrix"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_data = self.data.select_dtypes(include=[np.number])

        if numeric_data.empty:
            messagebox.showwarning("Warning", "No numeric columns for correlation")
            return

        corr = numeric_data.corr()

        self.clear_output()
        self.log_message("="*60, 'header')
        self.log_message("CORRELATION MATRIX", 'header')
        self.log_message("="*60, 'header')
        self.log_message("")
        self.log_message(str(corr))

    def filter_rows(self):
        """Filter rows based on condition"""
        messagebox.showinfo("Info", "Feature under development")

    def select_columns(self):
        """Select specific columns"""
        messagebox.showinfo("Info", "Feature under development")

    def remove_missing(self):
        """Remove rows with missing values"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        before = len(self.data)
        self.data = self.data.dropna()
        after = len(self.data)

        self.update_dataset_info()
        self.log_message(f"Removed {before - after} rows with missing values", 'success')
        self.log_message(f"Dataset now has {after} rows")

    # ========== Statistical Tests ==========

    def one_sample_ttest(self):
        """One-sample t-test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        if not numeric_cols:
            messagebox.showwarning("Warning", "No numeric columns")
            return

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("One-Sample t-test")
        dialog.geometry("350x200")

        ttk.Label(dialog, text="Select variable:").pack(pady=5)
        var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Test value (mu):").pack(pady=5)
        mu_var = tk.StringVar(value="0")
        ttk.Entry(dialog, textvariable=mu_var).pack(pady=5)

        def compute():
            try:
                col = var.get()
                mu = float(mu_var.get())
                data_col = self.data[col].dropna()

                t_stat, p_value = stats.ttest_1samp(data_col, mu)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("ONE-SAMPLE T-TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Variable:     {col}")
                self.log_message(f"Test value:   {mu}")
                self.log_message(f"Sample mean:  {data_col.mean():.4f}")
                self.log_message(f"Sample SD:    {data_col.std():.4f}")
                self.log_message(f"N:            {len(data_col)}")
                self.log_message("")
                self.log_message(f"t-statistic:  {t_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def independent_ttest(self):
        """Independent samples t-test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        if not numeric_cols:
            messagebox.showwarning("Warning", "No numeric columns")
            return

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Independent Samples t-test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select dependent variable:").pack(pady=5)
        dep_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=dep_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select grouping variable:").pack(pady=5)
        group_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=group_var, values=all_cols).pack(pady=5)

        def compute():
            try:
                dep = dep_var.get()
                grp = group_var.get()

                groups = self.data.groupby(grp)[dep].apply(list)
                if len(groups) != 2:
                    messagebox.showerror("Error", "Grouping variable must have exactly 2 levels")
                    return

                group1, group2 = groups.iloc[0], groups.iloc[1]
                group1 = [x for x in group1 if not pd.isna(x)]
                group2 = [x for x in group2 if not pd.isna(x)]

                t_stat, p_value = stats.ttest_ind(group1, group2)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("INDEPENDENT SAMPLES T-TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:  {dep}")
                self.log_message(f"Grouping variable:   {grp}")
                self.log_message("")
                self.log_message(f"Group 1 ({groups.index[0]}): n={len(group1)}, mean={np.mean(group1):.4f}, sd={np.std(group1, ddof=1):.4f}")
                self.log_message(f"Group 2 ({groups.index[1]}): n={len(group2)}, mean={np.mean(group2):.4f}, sd={np.std(group2, ddof=1):.4f}")
                self.log_message("")
                self.log_message(f"t-statistic:  {t_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def paired_ttest(self):
        """Paired t-test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        if len(numeric_cols) < 2:
            messagebox.showwarning("Warning", "Need at least 2 numeric columns")
            return

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Paired t-test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select first variable:").pack(pady=5)
        var1 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var1, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select second variable:").pack(pady=5)
        var2 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var2, values=numeric_cols).pack(pady=5)

        def compute():
            try:
                col1 = var1.get()
                col2 = var2.get()

                data1 = self.data[col1].dropna()
                data2 = self.data[col2].dropna()

                # Ensure same length
                min_len = min(len(data1), len(data2))
                data1 = data1.iloc[:min_len]
                data2 = data2.iloc[:min_len]

                t_stat, p_value = stats.ttest_rel(data1, data2)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("PAIRED T-TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Variable 1:   {col1}")
                self.log_message(f"Variable 2:   {col2}")
                self.log_message(f"N pairs:      {min_len}")
                self.log_message("")
                self.log_message(f"Mean 1:       {data1.mean():.4f}")
                self.log_message(f"Mean 2:       {data2.mean():.4f}")
                self.log_message(f"Mean diff:    {(data1 - data2).mean():.4f}")
                self.log_message("")
                self.log_message(f"t-statistic:  {t_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def one_way_anova(self):
        """One-way ANOVA"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("One-Way ANOVA")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select dependent variable:").pack(pady=5)
        dep_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=dep_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select grouping variable:").pack(pady=5)
        group_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=group_var, values=all_cols).pack(pady=5)

        def compute():
            try:
                dep = dep_var.get()
                grp = group_var.get()

                groups = self.data.groupby(grp)[dep].apply(list)
                groups_clean = [list(filter(lambda x: not pd.isna(x), g)) for g in groups]

                f_stat, p_value = stats.f_oneway(*groups_clean)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("ONE-WAY ANOVA", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:  {dep}")
                self.log_message(f"Grouping variable:   {grp}")
                self.log_message(f"Number of groups:    {len(groups)}")
                self.log_message("")

                for i, (name, group) in enumerate(zip(groups.index, groups_clean)):
                    self.log_message(f"Group {i+1} ({name}): n={len(group)}, mean={np.mean(group):.4f}, sd={np.std(group, ddof=1):.4f}")

                self.log_message("")
                self.log_message(f"F-statistic:  {f_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def chi_square_test(self):
        """Chi-square test of independence"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Chi-Square Test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select first variable:").pack(pady=5)
        var1 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var1, values=all_cols).pack(pady=5)

        ttk.Label(dialog, text="Select second variable:").pack(pady=5)
        var2 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var2, values=all_cols).pack(pady=5)

        def compute():
            try:
                col1 = var1.get()
                col2 = var2.get()

                contingency_table = pd.crosstab(self.data[col1], self.data[col2])
                chi2, p_value, dof, expected = stats.chi2_contingency(contingency_table)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("CHI-SQUARE TEST OF INDEPENDENCE", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Variable 1:   {col1}")
                self.log_message(f"Variable 2:   {col2}")
                self.log_message("")
                self.log_message("Contingency Table:")
                self.log_message(str(contingency_table))
                self.log_message("")
                self.log_message(f"Chi-square:   {chi2:.4f}")
                self.log_message(f"df:           {dof}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def mann_whitney_test(self):
        """Mann-Whitney U test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Mann-Whitney U Test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select dependent variable:").pack(pady=5)
        dep_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=dep_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select grouping variable:").pack(pady=5)
        group_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=group_var, values=all_cols).pack(pady=5)

        def compute():
            try:
                dep = dep_var.get()
                grp = group_var.get()

                groups = self.data.groupby(grp)[dep].apply(list)
                if len(groups) != 2:
                    messagebox.showerror("Error", "Grouping variable must have exactly 2 levels")
                    return

                group1, group2 = groups.iloc[0], groups.iloc[1]
                group1 = [x for x in group1 if not pd.isna(x)]
                group2 = [x for x in group2 if not pd.isna(x)]

                u_stat, p_value = stats.mannwhitneyu(group1, group2)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("MANN-WHITNEY U TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:  {dep}")
                self.log_message(f"Grouping variable:   {grp}")
                self.log_message("")
                self.log_message(f"Group 1 ({groups.index[0]}): n={len(group1)}, median={np.median(group1):.4f}")
                self.log_message(f"Group 2 ({groups.index[1]}): n={len(group2)}, median={np.median(group2):.4f}")
                self.log_message("")
                self.log_message(f"U-statistic:  {u_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def kruskal_wallis_test(self):
        """Kruskal-Wallis H test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Kruskal-Wallis Test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select dependent variable:").pack(pady=5)
        dep_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=dep_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select grouping variable:").pack(pady=5)
        group_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=group_var, values=all_cols).pack(pady=5)

        def compute():
            try:
                dep = dep_var.get()
                grp = group_var.get()

                groups = self.data.groupby(grp)[dep].apply(list)
                groups_clean = [list(filter(lambda x: not pd.isna(x), g)) for g in groups]

                h_stat, p_value = stats.kruskal(*groups_clean)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("KRUSKAL-WALLIS H TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:  {dep}")
                self.log_message(f"Grouping variable:   {grp}")
                self.log_message(f"Number of groups:    {len(groups)}")
                self.log_message("")

                for i, (name, group) in enumerate(zip(groups.index, groups_clean)):
                    self.log_message(f"Group {i+1} ({name}): n={len(group)}, median={np.median(group):.4f}")

                self.log_message("")
                self.log_message(f"H-statistic:  {h_stat:.4f}")
                self.log_message(f"p-value:      {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def wilcoxon_test(self):
        """Wilcoxon signed-rank test"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Wilcoxon Signed-Rank Test")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select first variable:").pack(pady=5)
        var1 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var1, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select second variable:").pack(pady=5)
        var2 = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var2, values=numeric_cols).pack(pady=5)

        def compute():
            try:
                col1 = var1.get()
                col2 = var2.get()

                data1 = self.data[col1].dropna()
                data2 = self.data[col2].dropna()

                min_len = min(len(data1), len(data2))
                data1 = data1.iloc[:min_len]
                data2 = data2.iloc[:min_len]

                w_stat, p_value = stats.wilcoxon(data1, data2)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("WILCOXON SIGNED-RANK TEST", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Variable 1:     {col1}")
                self.log_message(f"Variable 2:     {col2}")
                self.log_message(f"N pairs:        {min_len}")
                self.log_message("")
                self.log_message(f"Median 1:       {data1.median():.4f}")
                self.log_message(f"Median 2:       {data2.median():.4f}")
                self.log_message("")
                self.log_message(f"W-statistic:    {w_stat:.4f}")
                self.log_message(f"p-value:        {p_value:.6f}")

                if p_value < 0.05:
                    self.log_message("\nResult: Significant at α = 0.05", 'success')
                else:
                    self.log_message("\nResult: Not significant at α = 0.05")

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    # ========== Plotting Functions ==========

    def plot_histogram(self):
        """Create histogram"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Histogram")
        dialog.geometry("350x200")

        ttk.Label(dialog, text="Select variable:").pack(pady=5)
        var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Number of bins:").pack(pady=5)
        bins_var = tk.StringVar(value="20")
        ttk.Entry(dialog, textvariable=bins_var).pack(pady=5)

        def plot():
            try:
                col = var.get()
                bins = int(bins_var.get())

                fig, ax = plt.subplots(figsize=(8, 6))
                self.data[col].dropna().hist(bins=bins, ax=ax, edgecolor='black')
                ax.set_xlabel(col)
                ax.set_ylabel('Frequency')
                ax.set_title(f'Histogram of {col}')
                plt.tight_layout()
                plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Plot", command=plot).pack(pady=10)

    def plot_boxplot(self):
        """Create box plot"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Box Plot")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select variable:").pack(pady=5)
        var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Group by (optional):").pack(pady=5)
        group_var = tk.StringVar()
        combo = ttk.Combobox(dialog, textvariable=group_var, values=["None"] + all_cols)
        combo.pack(pady=5)
        combo.current(0)

        def plot():
            try:
                col = var.get()
                grp = group_var.get()

                fig, ax = plt.subplots(figsize=(8, 6))

                if grp == "None" or grp == "":
                    self.data[[col]].boxplot(ax=ax)
                else:
                    self.data.boxplot(column=col, by=grp, ax=ax)
                    ax.set_title(f'Box Plot of {col} by {grp}')

                plt.tight_layout()
                plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Plot", command=plot).pack(pady=10)

    def plot_scatter(self):
        """Create scatter plot"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Scatter Plot")
        dialog.geometry("350x250")

        ttk.Label(dialog, text="Select X variable:").pack(pady=5)
        x_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=x_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select Y variable:").pack(pady=5)
        y_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=y_var, values=numeric_cols).pack(pady=5)

        def plot():
            try:
                x_col = x_var.get()
                y_col = y_var.get()

                fig, ax = plt.subplots(figsize=(8, 6))
                ax.scatter(self.data[x_col], self.data[y_col], alpha=0.6)
                ax.set_xlabel(x_col)
                ax.set_ylabel(y_col)
                ax.set_title(f'{y_col} vs {x_col}')
                ax.grid(True, alpha=0.3)
                plt.tight_layout()
                plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Plot", command=plot).pack(pady=10)

    def plot_bar(self):
        """Create bar chart"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Bar Chart")
        dialog.geometry("350x150")

        ttk.Label(dialog, text="Select variable:").pack(pady=5)
        var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=var, values=all_cols).pack(pady=5)

        def plot():
            try:
                col = var.get()
                value_counts = self.data[col].value_counts()

                fig, ax = plt.subplots(figsize=(10, 6))
                value_counts.plot(kind='bar', ax=ax, edgecolor='black')
                ax.set_xlabel(col)
                ax.set_ylabel('Count')
                ax.set_title(f'Bar Chart of {col}')
                plt.xticks(rotation=45, ha='right')
                plt.tight_layout()
                plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Plot", command=plot).pack(pady=10)

    def plot_line(self):
        """Create line plot"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Line Plot")
        dialog.geometry("350x150")

        ttk.Label(dialog, text="Select variable(s):").pack(pady=5)

        # Listbox for multiple selection
        listbox = tk.Listbox(dialog, selectmode=tk.MULTIPLE, height=5)
        for col in numeric_cols:
            listbox.insert(tk.END, col)
        listbox.pack(pady=5, fill=tk.BOTH, expand=True, padx=10)

        def plot():
            try:
                selection = listbox.curselection()
                if not selection:
                    messagebox.showwarning("Warning", "Please select at least one variable")
                    return

                selected_cols = [numeric_cols[i] for i in selection]

                fig, ax = plt.subplots(figsize=(10, 6))
                for col in selected_cols:
                    ax.plot(self.data[col], label=col, marker='o', markersize=3)

                ax.set_xlabel('Index')
                ax.set_ylabel('Value')
                ax.set_title('Line Plot')
                ax.legend()
                ax.grid(True, alpha=0.3)
                plt.tight_layout()
                plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Plot", command=plot).pack(pady=10)

    def plot_pairplot(self):
        """Create pair plot"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        try:
            numeric_data = self.data.select_dtypes(include=[np.number])

            if numeric_data.shape[1] < 2:
                messagebox.showwarning("Warning", "Need at least 2 numeric columns")
                return

            if numeric_data.shape[1] > 10:
                result = messagebox.askyesno(
                    "Confirmation",
                    f"Creating pairplot with {numeric_data.shape[1]} variables may be slow. Continue?"
                )
                if not result:
                    return

            self.log_message("Creating pairplot... This may take a moment.")
            sns.pairplot(numeric_data)
            plt.show()
            self.log_message("Pairplot created successfully", 'success')
        except Exception as e:
            messagebox.showerror("Error", str(e))

    def plot_heatmap(self):
        """Create correlation heatmap"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        try:
            numeric_data = self.data.select_dtypes(include=[np.number])

            if numeric_data.empty:
                messagebox.showwarning("Warning", "No numeric columns for heatmap")
                return

            corr = numeric_data.corr()

            fig, ax = plt.subplots(figsize=(10, 8))
            sns.heatmap(corr, annot=True, fmt='.2f', cmap='coolwarm',
                       center=0, square=True, ax=ax,
                       cbar_kws={"shrink": 0.8})
            ax.set_title('Correlation Heatmap')
            plt.tight_layout()
            plt.show()
        except Exception as e:
            messagebox.showerror("Error", str(e))

    # ========== Regression ==========

    def linear_regression(self):
        """Linear regression analysis"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        try:
            from sklearn.linear_model import LinearRegression
            from sklearn.metrics import r2_score, mean_squared_error
        except ImportError:
            messagebox.showerror("Error", "scikit-learn not installed")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Linear Regression")
        dialog.geometry("350x300")

        ttk.Label(dialog, text="Select dependent variable (Y):").pack(pady=5)
        y_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=y_var, values=numeric_cols).pack(pady=5)

        ttk.Label(dialog, text="Select independent variable(s) (X):").pack(pady=5)

        listbox = tk.Listbox(dialog, selectmode=tk.MULTIPLE, height=5)
        for col in numeric_cols:
            listbox.insert(tk.END, col)
        listbox.pack(pady=5, fill=tk.BOTH, expand=True, padx=10)

        def compute():
            try:
                y_col = y_var.get()
                selection = listbox.curselection()

                if not selection:
                    messagebox.showwarning("Warning", "Please select at least one X variable")
                    return

                x_cols = [numeric_cols[i] for i in selection]

                if y_col in x_cols:
                    messagebox.showerror("Error", "Y variable cannot be in X variables")
                    return

                # Prepare data
                df_clean = self.data[[y_col] + x_cols].dropna()
                X = df_clean[x_cols].values
                y = df_clean[y_col].values

                # Fit model
                model = LinearRegression()
                model.fit(X, y)

                # Predictions
                y_pred = model.predict(X)

                # Metrics
                r2 = r2_score(y, y_pred)
                rmse = np.sqrt(mean_squared_error(y, y_pred))

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("LINEAR REGRESSION", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:   {y_col}")
                self.log_message(f"Independent variable(s): {', '.join(x_cols)}")
                self.log_message(f"N observations:       {len(df_clean)}")
                self.log_message("")
                self.log_message("Coefficients:")
                self.log_message(f"  Intercept:          {model.intercept_:.4f}")
                for col, coef in zip(x_cols, model.coef_):
                    self.log_message(f"  {col:20s} {coef:.4f}")
                self.log_message("")
                self.log_message(f"R-squared:            {r2:.4f}")
                self.log_message(f"RMSE:                 {rmse:.4f}")

                # Plot if single predictor
                if len(x_cols) == 1:
                    fig, ax = plt.subplots(figsize=(8, 6))
                    ax.scatter(X, y, alpha=0.6, label='Actual')
                    ax.plot(X, y_pred, 'r-', linewidth=2, label='Fitted')
                    ax.set_xlabel(x_cols[0])
                    ax.set_ylabel(y_col)
                    ax.set_title(f'Linear Regression: {y_col} vs {x_cols[0]}')
                    ax.legend()
                    ax.grid(True, alpha=0.3)
                    plt.tight_layout()
                    plt.show()

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    def logistic_regression(self):
        """Logistic regression analysis"""
        if self.data is None:
            messagebox.showwarning("Warning", "No dataset loaded")
            return

        try:
            from sklearn.linear_model import LogisticRegression
            from sklearn.metrics import accuracy_score, classification_report
        except ImportError:
            messagebox.showerror("Error", "scikit-learn not installed")
            return

        numeric_cols = self.data.select_dtypes(include=[np.number]).columns.tolist()
        all_cols = list(self.data.columns)

        # Create dialog
        dialog = tk.Toplevel(self.root)
        dialog.title("Logistic Regression")
        dialog.geometry("350x300")

        ttk.Label(dialog, text="Select dependent variable (Y):").pack(pady=5)
        y_var = tk.StringVar()
        ttk.Combobox(dialog, textvariable=y_var, values=all_cols).pack(pady=5)

        ttk.Label(dialog, text="Select independent variable(s) (X):").pack(pady=5)

        listbox = tk.Listbox(dialog, selectmode=tk.MULTIPLE, height=5)
        for col in numeric_cols:
            listbox.insert(tk.END, col)
        listbox.pack(pady=5, fill=tk.BOTH, expand=True, padx=10)

        def compute():
            try:
                y_col = y_var.get()
                selection = listbox.curselection()

                if not selection:
                    messagebox.showwarning("Warning", "Please select at least one X variable")
                    return

                x_cols = [numeric_cols[i] for i in selection]

                # Prepare data
                df_clean = self.data[[y_col] + x_cols].dropna()
                X = df_clean[x_cols].values
                y = df_clean[y_col].values

                # Fit model
                model = LogisticRegression(max_iter=1000)
                model.fit(X, y)

                # Predictions
                y_pred = model.predict(X)

                # Metrics
                accuracy = accuracy_score(y, y_pred)

                self.clear_output()
                self.log_message("="*60, 'header')
                self.log_message("LOGISTIC REGRESSION", 'header')
                self.log_message("="*60, 'header')
                self.log_message("")
                self.log_message(f"Dependent variable:   {y_col}")
                self.log_message(f"Independent variable(s): {', '.join(x_cols)}")
                self.log_message(f"N observations:       {len(df_clean)}")
                self.log_message("")
                self.log_message("Coefficients:")
                self.log_message(f"  Intercept:          {model.intercept_[0]:.4f}")
                for col, coef in zip(x_cols, model.coef_[0]):
                    self.log_message(f"  {col:20s} {coef:.4f}")
                self.log_message("")
                self.log_message(f"Accuracy:             {accuracy:.4f}")
                self.log_message("")
                self.log_message("Classification Report:")
                self.log_message(classification_report(y, y_pred))

                dialog.destroy()
            except Exception as e:
                messagebox.showerror("Error", str(e))

        ttk.Button(dialog, text="Compute", command=compute).pack(pady=10)

    # ========== Help ==========

    def show_about(self):
        """Show about dialog"""
        messagebox.showinfo(
            "About PyRcmdr",
            "Python R Commander (PyRcmdr)\n\n"
            "Version 1.0\n\n"
            "A GUI-based statistical analysis tool for Python,\n"
            "inspired by R Commander.\n\n"
            "Built with Python, tkinter, pandas, scipy, and matplotlib.\n\n"
            "© 2025"
        )

    def show_help(self):
        """Show help information"""
        help_text = """
Python R Commander (PyRcmdr) - Help

GETTING STARTED:
1. Import your data using File > Import CSV/Excel
2. View your data using Data > View Data
3. Run statistical analyses using the Statistics menu
4. Create visualizations using the Graphs menu

FEATURES:
- Data Management: Import/export CSV and Excel files
- Summary Statistics: Descriptive stats, frequencies, correlations
- Statistical Tests: t-tests, ANOVA, chi-square, non-parametric tests
- Visualizations: Histograms, box plots, scatter plots, heatmaps
- Regression: Linear and logistic regression

TIPS:
- All output appears in the Output window
- Statistical results show whether findings are significant at α = 0.05
- Use View Data to explore your dataset structure
- Remove missing values before analysis if needed

For more information, visit the documentation.
        """

        help_window = tk.Toplevel(self.root)
        help_window.title("Help")
        help_window.geometry("600x500")

        text = scrolledtext.ScrolledText(help_window, wrap=tk.WORD, font=('Arial', 10))
        text.pack(fill=tk.BOTH, expand=True, padx=10, pady=10)
        text.insert('1.0', help_text)
        text.config(state='disabled')


def main():
    """Main entry point"""
    root = tk.Tk()
    app = PyRcmdr(root)
    root.mainloop()


if __name__ == "__main__":
    main()
