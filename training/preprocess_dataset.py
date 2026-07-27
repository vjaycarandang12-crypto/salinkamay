#!/usr/bin/env python3
"""
CLI entry point for Milestone 3.5.1 -- Image Preprocessing.

Usage:
    python preprocess_dataset.py
    python preprocess_dataset.py --input /path/to/SALINKAMAY_DATASET --output data/processed
    python preprocess_dataset.py --img-size 224

Reads the raw collected dataset, validates class folders against labels.txt,
preprocesses every image (EXIF-correct orientation -> RGB -> resize), writes
the results to the processed dataset directory, and saves a JSON report
summarizing the run.

This script only reads from the input directory. It never modifies or
deletes anything in it.
"""

import argparse
import sys
from pathlib import Path

import config
from preprocessing.dataset_preprocessor import (
    DatasetPreprocessor,
    save_report,
    write_dataset_statistics_csv,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Preprocess the SALINKAMAY raw dataset (Milestone 3.5.1)."
    )
    parser.add_argument(
        "--input",
        type=Path,
        default=config.RAW_DATASET_DIR,
        help=f"Path to the raw dataset directory (default: {config.RAW_DATASET_DIR})",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=config.PROCESSED_DATASET_DIR,
        help=f"Path to write the processed dataset (default: {config.PROCESSED_DATASET_DIR})",
    )
    parser.add_argument(
        "--labels",
        type=Path,
        default=config.LABELS_FILE,
        help=f"Path to labels.txt (default: {config.LABELS_FILE})",
    )
    parser.add_argument(
        "--img-size",
        type=int,
        default=config.IMG_SIZE,
        help=f"Target square image size in pixels (default: {config.IMG_SIZE})",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()

    preprocessor = DatasetPreprocessor(
        raw_dir=args.input,
        processed_dir=args.output,
        labels_file=args.labels,
        image_size=args.img_size,
        valid_extensions=config.VALID_INPUT_EXTENSIONS,
    )

    print(f"Reading raw dataset from : {args.input}")
    print(f"Writing processed images to: {args.output}")
    print(f"Using labels file        : {args.labels}")
    print(f"Target image size        : {args.img_size}x{args.img_size}")
    print("-" * 60)

    try:
        report = preprocessor.run()
    except FileNotFoundError as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 1

    report_path = config.REPORTS_DIR / "preprocessing_report.json"
    save_report(report, report_path)

    stats_csv_path = config.REPORTS_DIR / "dataset_statistics.csv"
    write_dataset_statistics_csv(report, stats_csv_path)

    print(f"Classes found         : {report.total_classes}")
    print(f"Images processed       : {report.total_images_processed}")
    print(f"Images skipped         : {report.total_images_skipped}")
    print(f"Average width          : {report.average_width:.1f}px")
    print(f"Average height         : {report.average_height:.1f}px")
    print(f"Processed dataset size : {report.dataset_size_mb:.2f} MB")

    if report.unrecognized_folders:
        print(
            f"WARNING: {len(report.unrecognized_folders)} folder(s) did not "
            f"match any known label: {report.unrecognized_folders}"
        )
    if report.known_labels_missing:
        print(
            f"NOTE: {len(report.known_labels_missing)} known label(s) have "
            f"no collected data yet: {report.known_labels_missing}"
        )

    print(f"Full report written to: {report_path}")
    print(f"Per-class CSV written to: {stats_csv_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
