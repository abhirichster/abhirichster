#!/usr/bin/env python3
"""
Test PyRcmdr Installation

This script checks if all required dependencies are installed correctly.
"""

import sys


def test_imports():
    """Test if all required modules can be imported"""
    print("Testing PyRcmdr Dependencies...")
    print("="*60)

    required_modules = [
        ('tkinter', 'GUI framework'),
        ('pandas', 'Data manipulation'),
        ('numpy', 'Numerical computing'),
        ('scipy', 'Scientific computing'),
        ('matplotlib', 'Plotting'),
        ('seaborn', 'Statistical visualization'),
        ('sklearn', 'Machine learning'),
        ('openpyxl', 'Excel support'),
    ]

    all_ok = True

    for module_name, description in required_modules:
        try:
            __import__(module_name)
            print(f"✓ {module_name:15s} - OK ({description})")
        except ImportError as e:
            print(f"✗ {module_name:15s} - MISSING ({description})")
            print(f"  Error: {e}")
            all_ok = False

    print("="*60)

    if all_ok:
        print("✓ All dependencies installed successfully!")
        print()
        print("You can now run PyRcmdr:")
        print("  python rcmdr.py")
        print()
        print("Or generate sample data first:")
        print("  python generate_sample_data.py")
        return True
    else:
        print("✗ Some dependencies are missing.")
        print()
        print("Install missing packages with:")
        print("  pip install -r requirements.txt")
        print()
        print("Or install individually, e.g.:")
        print("  pip install pandas numpy scipy matplotlib seaborn scikit-learn openpyxl")
        return False


def test_python_version():
    """Check if Python version is adequate"""
    print("\nChecking Python version...")
    print("="*60)

    version = sys.version_info
    current_version = f"{version.major}.{version.minor}.{version.micro}"

    print(f"Python version: {current_version}")

    if version.major >= 3 and version.minor >= 8:
        print("✓ Python version is adequate (3.8+)")
        return True
    else:
        print("✗ Python version is too old")
        print("  PyRcmdr requires Python 3.8 or higher")
        print("  Please upgrade your Python installation")
        return False


def main():
    """Run all tests"""
    print("\n" + "="*60)
    print("PyRcmdr Installation Test")
    print("="*60 + "\n")

    python_ok = test_python_version()
    print()

    if python_ok:
        modules_ok = test_imports()
        print()

        if modules_ok:
            print("="*60)
            print("Installation test completed successfully! ✓")
            print("="*60)
            sys.exit(0)
        else:
            print("="*60)
            print("Installation test failed - missing dependencies ✗")
            print("="*60)
            sys.exit(1)
    else:
        print("="*60)
        print("Installation test failed - Python version too old ✗")
        print("="*60)
        sys.exit(1)


if __name__ == "__main__":
    main()
