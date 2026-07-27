"""
Dataset-level preprocessing orchestration.

Walks a raw dataset directory structured as:

    raw_dir/
        LABEL_A/
            LABEL_A_0001.png
            LABEL_A_0002.png
            ...
        LABEL_B/
            ...

validates the class folders against a canonical labels file, preprocesses
every image via `preprocessing.image_ops`, and writes the results to a
mirrored output directory. Produces a JSON report summarizing what happened.

The raw dataset is only ever read from, never modified or deleted.
"""

import csv
import json
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Optional

from .image_ops import ImageLoadError, preprocess_image_with_original_size


def load_labels(labels_file: Path) -> list[str]:
    """
    Loads the canonical label list, one label per non-blank line.

    Blank lines in labels.txt are treated purely as visual separators between
    categories (letters, numbers, greetings, etc.) and are ignored.
    """
    if not labels_file.is_file():
        raise FileNotFoundError(f"Labels file not found: {labels_file}")

    with open(labels_file, "r", encoding="utf-8") as f:
        lines = [line.strip() for line in f.readlines()]

    return [line for line in lines if line]


@dataclass
class ClassResult:
    label: str
    processed_count: int = 0
    skipped_files: list[str] = field(default_factory=list)
    # Sums (not per-image lists) of original, pre-resize dimensions, used to
    # compute dataset-wide average width/height without holding every
    # individual image's dimensions in memory.
    width_sum: int = 0
    height_sum: int = 0


@dataclass
class PreprocessingReport:
    started_at: str
    finished_at: str = ""
    raw_dir: str = ""
    processed_dir: str = ""
    image_size: int = 0
    total_images_processed: int = 0
    total_images_skipped: int = 0
    total_classes: int = 0
    average_width: float = 0.0
    average_height: float = 0.0
    dataset_size_mb: float = 0.0
    known_labels_found: list[str] = field(default_factory=list)
    known_labels_missing: list[str] = field(default_factory=list)
    unrecognized_folders: list[str] = field(default_factory=list)
    per_class: dict = field(default_factory=dict)

    def to_dict(self) -> dict:
        return {
            "started_at": self.started_at,
            "finished_at": self.finished_at,
            "raw_dir": self.raw_dir,
            "processed_dir": self.processed_dir,
            "image_size": self.image_size,
            # "total_images"/"total_classes" are the headline thesis-ready
            # stats; "total_images_processed" is kept for backward
            # compatibility with the Milestone 3.5.1 report format.
            "total_images": self.total_images_processed,
            "total_images_processed": self.total_images_processed,
            "total_images_skipped": self.total_images_skipped,
            "total_classes": self.total_classes,
            "average_width": round(self.average_width, 2),
            "average_height": round(self.average_height, 2),
            "dataset_size_mb": round(self.dataset_size_mb, 3),
            "known_labels_found": self.known_labels_found,
            "known_labels_missing": self.known_labels_missing,
            "unrecognized_folders": self.unrecognized_folders,
            "per_class": self.per_class,
        }


class DatasetPreprocessor:
    """
    Orchestrates preprocessing of a full raw dataset directory.
    """

    def __init__(
        self,
        raw_dir: Path,
        processed_dir: Path,
        labels_file: Path,
        image_size: int,
        valid_extensions: set[str],
    ):
        self.raw_dir = Path(raw_dir)
        self.processed_dir = Path(processed_dir)
        self.labels_file = Path(labels_file)
        self.image_size = image_size
        self.valid_extensions = {ext.lower() for ext in valid_extensions}

        # Running totals used to compute dataset-wide average width/height
        # in run(). Reset at the start of each run() call.
        self._total_width_sum = 0
        self._total_height_sum = 0

    def run(self) -> PreprocessingReport:
        """
        Executes the full preprocessing pass and returns a report describing
        what was done.
        """
        report = PreprocessingReport(started_at=_now_iso())
        report.raw_dir = str(self.raw_dir)
        report.processed_dir = str(self.processed_dir)
        report.image_size = self.image_size

        self._total_width_sum = 0
        self._total_height_sum = 0

        if not self.raw_dir.is_dir():
            raise FileNotFoundError(
                f"Raw dataset directory not found: {self.raw_dir}\n"
                f"Copy your collected dataset here, or pass --input to point "
                f"at its actual location."
            )

        known_labels = load_labels(self.labels_file)
        known_labels_set = set(known_labels)

        class_dirs = sorted(
            d for d in self.raw_dir.iterdir() if d.is_dir()
        )

        found_labels: set[str] = set()

        for class_dir in class_dirs:
            label = class_dir.name

            if label not in known_labels_set:
                report.unrecognized_folders.append(label)
                # Still process it -- better to surface unexpected data in
                # the report than to silently drop it -- but it's flagged
                # clearly so a typo'd folder doesn't go unnoticed.
            else:
                found_labels.add(label)

            class_result = self._process_class_dir(class_dir, label)
            report.per_class[label] = {
                "processed_count": class_result.processed_count,
                "skipped_files": class_result.skipped_files,
            }
            report.total_images_processed += class_result.processed_count
            report.total_images_skipped += len(class_result.skipped_files)

        report.known_labels_found = sorted(found_labels)
        report.known_labels_missing = sorted(known_labels_set - found_labels)
        report.total_classes = len(report.per_class)

        if report.total_images_processed > 0:
            report.average_width = self._total_width_sum / report.total_images_processed
            report.average_height = self._total_height_sum / report.total_images_processed

        report.dataset_size_mb = _directory_size_mb(self.processed_dir)
        report.finished_at = _now_iso()

        return report

    def _process_class_dir(self, class_dir: Path, label: str) -> ClassResult:
        result = ClassResult(label=label)

        output_class_dir = self.processed_dir / label
        output_class_dir.mkdir(parents=True, exist_ok=True)

        image_files = sorted(
            f
            for f in class_dir.iterdir()
            if f.is_file() and f.suffix.lower() in self.valid_extensions
        )

        for src_path in image_files:
            try:
                processed, original_size = preprocess_image_with_original_size(
                    src_path, self.image_size
                )
            except ImageLoadError as e:
                result.skipped_files.append(f"{src_path.name}: {e}")
                continue

            dest_path = output_class_dir / src_path.name
            processed.save(dest_path, format="PNG")
            result.processed_count += 1

            width, height = original_size
            result.width_sum += width
            result.height_sum += height
            self._total_width_sum += width
            self._total_height_sum += height

        return result


def _now_iso() -> str:
    return time.strftime("%Y-%m-%dT%H:%M:%S")


def _directory_size_mb(directory: Path) -> float:
    """Total size, in megabytes, of all files under `directory` (recursive)."""
    total_bytes = sum(
        f.stat().st_size for f in directory.rglob("*") if f.is_file()
    )
    return total_bytes / (1024 * 1024)


def save_report(report: PreprocessingReport, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    with open(destination, "w", encoding="utf-8") as f:
        json.dump(report.to_dict(), f, indent=2, ensure_ascii=False)


def write_dataset_statistics_csv(report: PreprocessingReport, destination: Path) -> None:
    """
    Writes a simple Label,Image Count CSV from the report's per-class results,
    sorted alphabetically by label. Intended for direct use in thesis tables
    and charts (dataset distribution, bar/pie charts) without needing to
    write any extra scripts.
    """
    destination.parent.mkdir(parents=True, exist_ok=True)
    with open(destination, "w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["Label", "Image Count"])
        for label in sorted(report.per_class.keys()):
            writer.writerow([label, report.per_class[label]["processed_count"]])
