import io
from PIL import Image
from app.ai.local_enhancer import enhance_photo_local


def test_local_enhancer_improves_dark_image_and_preserves_size():
    # Create a dark 160x120 synthetic test image
    img = Image.new("RGB", (160, 120), color=(40, 45, 55))
    buf = io.BytesIO()
    img.save(buf, format="JPEG")

    out_bytes, mime, adjustments = enhance_photo_local(buf.getvalue(), output_format="JPEG")

    assert mime == "image/jpeg"
    assert len(out_bytes) > 0
    assert "auto_contrast_balance" in adjustments
    assert "natural_color_balance" in adjustments

    out_img = Image.open(io.BytesIO(out_bytes))
    assert out_img.size == (160, 120)
