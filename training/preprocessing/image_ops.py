"""
Core image transform functions.

These functions are intentionally kept small and single-purpose so they can
be unit tested individually and so the conceptual pipeline (orient -> convert
to RGB -> resize) stays easy to compare against the equivalent steps in the
Dart-side FrameProcessor (lib/services/frame_processor.dart), even though the
two implementations are in different languages and run at different stages
(training-time vs. live inference-time).

Design notes
------------
- Resize uses bilinear interpolation (Pillow's default for `Image.resize`
  with `Image.BILINEAR`), chosen for quality since training-time preprocessing
  has no real-time performance constraint. The Dart FrameProcessor currently
  uses nearest-neighbor resizing for on-device speed. This is a known,
  temporary train/inference inconsistency -- flagged for review at the
  "Flutter Integration" milestone, not addressed here.
- Normalization (scaling pixel values to [0, 1] or applying mean/std) is
  deliberately NOT performed in this module. Processed images are saved to
  disk as standard uint8 RGB images. Normalization will be applied in-memory
  at training time and, later, at inference time in Dart -- keeping it out of
  the on-disk format avoids locking in a normalization scheme prematurely and
  avoids bloating storage with float data.
"""

from pathlib import Path

from PIL import Image, ImageOps, UnidentifiedImageError


class ImageLoadError(Exception):
    """Raised when an image file cannot be read or decoded."""


def load_image(path: Path) -> Image.Image:
    """
    Loads an image from disk, correcting EXIF orientation.

    Phone cameras frequently store images "sideways" with an EXIF orientation
    tag describing how to display them upright. `ImageOps.exif_transpose`
    bakes that rotation into the actual pixel data so downstream steps
    (resize, model input) see the image the way a person would view it.

    Note: some files in the raw dataset may have a ".png" extension but
    actually contain JPEG-encoded bytes (see config.py notes). Pillow
    identifies the format from the file's contents, not its extension, so
    this is handled transparently here.

    Raises:
        ImageLoadError: if the file doesn't exist or can't be decoded as an
            image.
    """
    if not path.is_file():
        raise ImageLoadError(f"File not found: {path}")

    try:
        with Image.open(path) as img:
            img = ImageOps.exif_transpose(img)
            # Force-load pixel data now, while the file handle is open.
            img.load()
            return img
    except (UnidentifiedImageError, OSError) as e:
        raise ImageLoadError(f"Could not decode image at {path}: {e}") from e


def to_rgb(image: Image.Image) -> Image.Image:
    """
    Converts an image to standard 3-channel RGB.

    Handles grayscale ("L"), RGBA (drops alpha), and palette ("P") images,
    all of which can occasionally show up depending on camera/OS quirks.
    """
    if image.mode == "RGB":
        return image
    return image.convert("RGB")


def resize_image(image: Image.Image, size: int) -> Image.Image:
    """
    Resizes an image to a square (size x size) using bilinear interpolation.

    This does a direct resize (not a center-crop) to match the target
    dimensions, matching how the Dart FrameProcessor maps the full source
    frame onto a 224x224 output.
    """
    return image.resize((size, size), Image.BILINEAR)


def preprocess_image(path: Path, size: int) -> Image.Image:
    """
    Runs the full single-image preprocessing sequence:
    load (+ EXIF correction) -> convert to RGB -> resize.

    Raises:
        ImageLoadError: propagated from `load_image` if the file is unreadable.
    """
    image = load_image(path)
    image = to_rgb(image)
    image = resize_image(image, size)
    return image


def preprocess_image_with_original_size(
    path: Path, size: int
) -> tuple[Image.Image, tuple[int, int]]:
    """
    Same sequence as `preprocess_image`, but additionally returns the
    original (width, height) of the image -- measured after EXIF orientation
    correction but before resizing -- for dataset statistics reporting.

    This does not change the preprocessing sequence itself; it only exposes
    an extra piece of information (the pre-resize dimensions) that the
    dataset-level orchestration uses to compute average width/height stats.

    Raises:
        ImageLoadError: propagated from `load_image` if the file is unreadable.
    """
    image = load_image(path)
    original_size = image.size  # (width, height), post-EXIF-correction
    image = to_rgb(image)
    image = resize_image(image, size)
    return image, original_size
