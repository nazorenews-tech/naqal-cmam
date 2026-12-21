import io
from typing import List, Tuple
from PIL import Image, ImageEnhance, ImageFilter, ImageOps


def enhance_photo_local(
    image_bytes: bytes,
    output_format: str = "JPEG",
) -> Tuple[bytes, str, List[str]]:
    """
    Real deterministic computational photography baseline using Pillow.
    NOTE: This is local algorithmic enhancement (not generative AI) and is
    explicitly labeled as 'local_computational' in API responses.
    """
    img = Image.open(io.BytesIO(image_bytes))
    img = ImageOps.exif_transpose(img).convert("RGB")

    adjustments: List[str] = []

    # 1. Gentle auto-contrast to recover highlights/shadows naturally
    img = ImageOps.autocontrast(img, cutoff=0.5)
    adjustments.append("auto_contrast_balance")

    # 2. Analyze mean brightness and gently lift underexposed images
    gray = img.convert("L")
    histogram = gray.histogram()
    total_pixels = sum(histogram) or 1
    mean_luma = sum(i * count for i, count in enumerate(histogram)) / total_pixels

    if mean_luma < 95:
        factor = min(1.28, 1.0 + (95 - mean_luma) / 220.0)
        img = ImageEnhance.Brightness(img).enhance(factor)
        adjustments.append(f"exposure_lift_{factor:.2f}x")
    elif mean_luma > 185:
        factor = max(0.88, 1.0 - (mean_luma - 185) / 260.0)
        img = ImageEnhance.Brightness(img).enhance(factor)
        adjustments.append(f"highlight_recovery_{factor:.2f}x")

    # 3. Subtle color richness & micro-contrast (kept natural, never oversaturated)
    img = ImageEnhance.Color(img).enhance(1.08)
    adjustments.append("natural_color_balance")

    img = ImageEnhance.Contrast(img).enhance(1.06)
    adjustments.append("micro_contrast")

    # 4. Very mild unsharp mask for crisp natural detail
    img = img.filter(ImageFilter.UnsharpMask(radius=1.2, percent=55, threshold=4))
    adjustments.append("adaptive_sharpening")

    buf = io.BytesIO()
    fmt = output_format.upper()
    if fmt == "PNG":
        img.save(buf, format="PNG", optimize=True)
        mime = "image/png"
    else:
        img.save(buf, format="JPEG", quality=94, optimize=True)
        mime = "image/jpeg"

    return buf.getvalue(), mime, adjustments
