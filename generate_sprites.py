import os
from PIL import Image, ImageDraw


def create_sprite(filename, size, color, shape="rect", eye_color=None, force=False):
    """Create a placeholder sprite ONLY if the file does not already exist.
    Pass force=True to overwrite existing files."""
    if os.path.exists(filename) and not force:
        print(f"SKIP {filename} (already exists -- use force=True to overwrite)")
        return

    img = Image.new("RGBA", size, (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    w, h = size
    if shape == "circle":
        d.ellipse([0, 0, w - 1, h - 1], fill=color)
    elif shape == "rect":
        d.rectangle([0, 0, w - 1, h - 1], fill=color)
    elif shape == "triangle":
        d.polygon([(w / 2, 0), (0, h - 1), (w - 1, h - 1)], fill=color)

    if eye_color:
        ew = min(w, h) // 5
        lx = int(w * 0.28)
        rx = int(w * 0.58)
        ey = int(h * 0.28)
        d.ellipse([lx, ey, lx + ew, ey + ew], fill=eye_color)
        d.ellipse([rx, ey, rx + ew, ey + ew], fill=eye_color)

    img.save(filename)
    print(f"CREATED {filename}")


def create_walk_sprite(filename, size, color, eye_color, leg_offset, force=False):
    """Create a simple walk-frame sprite with shifted 'legs' for animation."""
    if os.path.exists(filename) and not force:
        print(f"SKIP {filename} (already exists)")
        return

    w, h = size
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    # Body
    body_r = w // 3
    cx, cy = w // 2, h // 2 - 2
    d.ellipse([cx - body_r, cy - body_r, cx + body_r, cy + body_r], fill=color)
    # Eyes
    ew = max(2, w // 8)
    d.ellipse([cx - body_r // 2 - ew // 2, cy - ew, cx - body_r // 2 + ew // 2, cy], fill=eye_color)
    d.ellipse([cx + body_r // 2 - ew // 2, cy - ew, cx + body_r // 2 + ew // 2, cy], fill=eye_color)
    # Legs (offset creates walk cycle)
    leg_w = max(2, w // 8)
    leg_h = max(3, h // 5)
    y_base = cy + body_r
    d.rectangle([cx - body_r // 2 - leg_offset, y_base,
                 cx - body_r // 2 - leg_offset + leg_w, y_base + leg_h], fill=color)
    d.rectangle([cx + body_r // 2 + leg_offset, y_base,
                 cx + body_r // 2 + leg_offset + leg_w, y_base + leg_h], fill=color)

    img.save(filename)
    print(f"CREATED {filename}")


def main():
    os.makedirs("assets/images", exist_ok=True)

    # ── Dragons (stages) -- only creates missing placeholders ──
    create_sprite("assets/images/dragon_hatchling.png", (30, 30), "#4CAF50", "circle", "black")
    create_sprite("assets/images/dragon_young.png", (45, 45), "#388E3C", "circle", "black")
    create_sprite("assets/images/dragon_adult.png", (60, 60), "#2E7D32", "circle", "white")
    create_sprite("assets/images/dragon_elder.png", (75, 75), "#1B5E20", "circle", "red")
    create_sprite("assets/images/dragon_ancient.png", (100, 100), "#000000", "circle", "red")

    # ── Walk animation frames for hatchling ──
    create_walk_sprite("assets/images/dragon_hatchling_walk1.png", (30, 30), "#4CAF50", "black", leg_offset=-2)
    create_walk_sprite("assets/images/dragon_hatchling_walk2.png", (30, 30), "#4CAF50", "black", leg_offset=2)

    # ── Enemies ──
    create_sprite("assets/images/enemy_slime.png", (25, 25), "#00BCD4", "circle", "white")
    create_sprite("assets/images/enemy_bat.png", (35, 35), "#9C27B0", "triangle", "red")
    create_sprite("assets/images/enemy_skeleton.png", (30, 45), "#E0E0E0", "rect", "black")
    create_sprite("assets/images/enemy_golem.png", (60, 60), "#795548", "rect", "black")
    create_sprite("assets/images/enemy_demon.png", (50, 50), "#D32F2F", "triangle", "yellow")
    create_sprite("assets/images/enemy_dragon_boss.png", (120, 120), "#BF360C", "circle", "black")

    # ── Projectiles ──
    create_sprite("assets/images/projectile_fireball.png", (20, 20), "#FF5722", "circle")
    create_sprite("assets/images/projectile_generic.png", (15, 15), "#9E9E9E", "circle")

    # ── Environment ──
    create_sprite("assets/images/map_tile_grass.png", (128, 128), "#8BC34A", "rect")

    # ── Title ──
    create_sprite("assets/images/title_screen.png", (400, 300), "#1A1A2E", "rect")

    print("\n=== Done! Only MISSING sprites were generated. ===")
    print("=== Existing sprites were NOT overwritten.      ===")


if __name__ == '__main__':
    main()
