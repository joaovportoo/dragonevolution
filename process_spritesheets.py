#!/usr/bin/env python3
"""
Sprite Sheet Processor for Dragon Evolution
=============================================
Processes raw sprite sheets: removes opaque backgrounds, outputs clean RGBA
sprite sheets that Flame can load directly via SpriteSheet class.

Outputs 4 clean sheets (same grid layout, transparent background):
  - hatch_idle_sheet.png      (4 cols x 1 row,  128x128 cells)
  - hatch_attack_sheet.png    (4 cols x 1 row,  128x128 cells)
  - hatch_fire_sheet.png      (4 cols x 1 row,  128x128 cells)
  - hatch_walk_sheet.png      (4 cols x 4 rows, 128x128 cells)

Safety: Original sprite sheets in dragon_hatchling/ are NEVER modified.
"""

import os
import sys
import numpy as np
from PIL import Image

# ─── Configuration ────────────────────────────────────────────────────────────

OUTPUT_DIR = "assets/images"
SOURCE_DIR = "assets/images/dragon_hatchling"

# Cell size in the output sheet (each frame is this size)
CELL_SIZE = 128

# Background removal tolerance (0-255). Higher = more aggressive removal.
BG_TOLERANCE = 38

# Padding around content after crop (pixels, before resize)
CROP_PADDING = 6

# Sheet definitions
SHEETS = [
    {
        "src": "dragon_hatchling_idle.png",
        "out": "hatch_idle_sheet.png",
        "src_cols": 4, "src_rows": 2,
        "use_rows": [0],           # only first row has actual frames
        "out_cols": 4, "out_rows": 1,
    },
    {
        "src": "dragon_attack_sheet.png",
        "out": "hatch_attack_sheet.png",
        "src_cols": 2, "src_rows": 2,
        "use_rows": None,          # use all
        "out_cols": 4, "out_rows": 1,  # flatten into 1 row
    },
    {
        "src": "dragon_shoot_motion_sheet.png",
        "out": "hatch_fire_sheet.png",
        "src_cols": 2, "src_rows": 2,
        "use_rows": None,
        "out_cols": 4, "out_rows": 1,
    },
    {
        "src": "dragon_walk_sheet.png",
        "out": "hatch_walk_sheet.png",
        "src_cols": 4, "src_rows": 4,
        "use_rows": None,          # all 4 rows: front, side, side2, back
        "out_cols": 4, "out_rows": 4,
    },
]


# ─── Background Removal ──────────────────────────────────────────────────────

def detect_bg_colors(arr):
    """Sample corners to detect background color(s)."""
    h, w = arr.shape[:2]
    samples = []
    for y0, y1 in [(0, 8), (h - 8, h)]:
        for x0, x1 in [(0, 8), (w - 8, w)]:
            block = arr[y0:y1, x0:x1].reshape(-1, arr.shape[2])
            samples.append(block)
    samples = np.concatenate(samples, axis=0)

    if arr.shape[2] == 3:
        brightness = samples.mean(axis=1)
    else:
        brightness = samples[:, :3].mean(axis=1)

    light = samples[brightness > 220]
    medium = samples[(brightness > 170) & (brightness <= 220)]

    colors = []
    if len(light) > 0:
        colors.append(light.mean(axis=0).astype(int))
    if len(medium) > len(samples) * 0.1:
        colors.append(medium.mean(axis=0).astype(int))
    return colors


def remove_background(img, tolerance=BG_TOLERANCE):
    """Remove background from an image, returning RGBA with transparency."""
    from scipy import ndimage
    from scipy.ndimage import binary_dilation

    arr = np.array(img.convert("RGBA"))
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3].copy()

    bg_colors = detect_bg_colors(arr)
    if not bg_colors:
        bg_colors = [np.array([254, 254, 254])]

    bg_mask = np.zeros(rgb.shape[:2], dtype=bool)
    for bg_color in bg_colors:
        bg_c = bg_color[:3].astype(float)
        dist = np.sqrt(np.sum((rgb.astype(float) - bg_c) ** 2, axis=2))
        bg_mask |= (dist < tolerance)

    labeled, _ = ndimage.label(bg_mask)
    corner_labels = set()
    h, w = bg_mask.shape
    for y, x in [(0, 0), (0, w - 1), (h - 1, 0), (h - 1, w - 1)]:
        if labeled[y, x] > 0:
            corner_labels.add(labeled[y, x])
    for y in range(h):
        for x in [0, w - 1]:
            if labeled[y, x] > 0:
                corner_labels.add(labeled[y, x])
    for x in range(w):
        for y in [0, h - 1]:
            if labeled[y, x] > 0:
                corner_labels.add(labeled[y, x])

    connected_bg = np.isin(labeled, list(corner_labels))

    min_dist = np.full(rgb.shape[:2], 999.0)
    for bg_color in bg_colors:
        bg_c = bg_color[:3].astype(float)
        dist = np.sqrt(np.sum((rgb.astype(float) - bg_c) ** 2, axis=2))
        min_dist = np.minimum(min_dist, dist)

    new_alpha = np.where(connected_bg, 0, 255).astype(np.uint8)

    boundary = binary_dilation(connected_bg, iterations=2) & ~connected_bg
    edge_alpha = np.clip((min_dist / tolerance) * 255, 0, 255).astype(np.uint8)
    new_alpha = np.where(boundary, np.minimum(new_alpha, edge_alpha), new_alpha)

    final_alpha = np.minimum(alpha, new_alpha)
    result = np.dstack([rgb, final_alpha])
    return Image.fromarray(result, "RGBA")


# ─── Cell Processing ──────────────────────────────────────────────────────────

def crop_to_content(img, padding=CROP_PADDING):
    """Crop to non-transparent content, keeping square."""
    arr = np.array(img)
    if arr.shape[2] < 4:
        return img

    alpha = arr[:, :, 3]
    rows_c = np.any(alpha > 10, axis=1)
    cols_c = np.any(alpha > 10, axis=0)

    if not np.any(rows_c) or not np.any(cols_c):
        return img

    y0 = int(np.argmax(rows_c))
    y1 = int(len(rows_c) - np.argmax(rows_c[::-1]))
    x0 = int(np.argmax(cols_c))
    x1 = int(len(cols_c) - np.argmax(cols_c[::-1]))

    y0 = max(0, y0 - padding)
    y1 = min(arr.shape[0], y1 + padding)
    x0 = max(0, x0 - padding)
    x1 = min(arr.shape[1], x1 + padding)

    cw, ch = x1 - x0, y1 - y0
    size = max(cw, ch)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    x0 = max(0, cx - size // 2)
    y0 = max(0, cy - size // 2)
    x1 = min(arr.shape[1], x0 + size)
    y1 = min(arr.shape[0], y0 + size)

    return img.crop((x0, y0, x1, y1))


def process_cell(cell_img):
    """Remove bg, crop, resize a single cell to CELL_SIZE x CELL_SIZE."""
    clean = remove_background(cell_img)
    cropped = crop_to_content(clean)
    return cropped.resize((CELL_SIZE, CELL_SIZE), Image.LANCZOS)


# ─── Main Processing ──────────────────────────────────────────────────────────

def process_sheet(sheet_def):
    """Process a single sprite sheet into a clean output sheet."""
    src_path = os.path.join(SOURCE_DIR, sheet_def["src"])
    if not os.path.exists(src_path):
        print(f"  SKIP {sheet_def['src']} (not found)")
        return None

    print(f"\n  Processing: {sheet_def['src']}")
    img = Image.open(src_path).convert("RGBA")
    sw, sh = img.size
    src_cols, src_rows = sheet_def["src_cols"], sheet_def["src_rows"]
    cell_w, cell_h = sw // src_cols, sh // src_rows
    print(f"    Source: {sw}x{sh}, grid {src_cols}x{src_rows}, cell {cell_w}x{cell_h}")

    use_rows = sheet_def["use_rows"]  # None = all rows
    out_cols, out_rows = sheet_def["out_cols"], sheet_def["out_rows"]

    # Extract and process cells
    cells = []
    for r in range(src_rows):
        if use_rows is not None and r not in use_rows:
            continue
        for c in range(src_cols):
            x0, y0 = c * cell_w, r * cell_h
            cell = img.crop((x0, y0, x0 + cell_w, y0 + cell_h))
            processed = process_cell(cell)
            cells.append(processed)

    # Assemble output sheet
    out_w = out_cols * CELL_SIZE
    out_h = out_rows * CELL_SIZE
    output = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))

    for idx, cell in enumerate(cells):
        col = idx % out_cols
        row = idx // out_cols
        if row >= out_rows:
            break
        output.paste(cell, (col * CELL_SIZE, row * CELL_SIZE))

    out_path = os.path.join(OUTPUT_DIR, sheet_def["out"])
    output.save(out_path)
    print(f"    -> {sheet_def['out']} ({out_w}x{out_h}, {len(cells)} frames)")
    return sheet_def["out"]


def main():
    print("=" * 60)
    print("  Dragon Evolution - Sprite Sheet Processor")
    print("  (outputs clean sheets, not individual files)")
    print("=" * 60)

    try:
        from scipy import ndimage  # noqa
    except ImportError:
        print("Installing scipy...")
        os.system(f"{sys.executable} -m pip install scipy")

    os.makedirs(OUTPUT_DIR, exist_ok=True)

    results = []
    for sheet in SHEETS:
        name = process_sheet(sheet)
        if name:
            results.append(name)

    print(f"\n{'=' * 60}")
    print(f"  Done! Generated {len(results)} clean sprite sheets:")
    for f in results:
        path = os.path.join(OUTPUT_DIR, f)
        img = Image.open(path)
        print(f"    {f}  {img.size[0]}x{img.size[1]}")
    print(f"\n  Cell size: {CELL_SIZE}x{CELL_SIZE}")
    print(f"  Originals untouched in: {SOURCE_DIR}")
    print(f"{'=' * 60}")


if __name__ == "__main__":
    main()
