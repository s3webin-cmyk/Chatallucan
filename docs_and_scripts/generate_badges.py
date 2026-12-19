import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math

def generate_vip_badge(level, output_path):
    size = (300, 300)
    img = Image.new('RGBA', size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Colors for different tiers
    if level <= 3:
        # Bronze / Copper
        base_color = (205, 127, 50, 255)
        border_color = (255, 215, 0, 255)
        text_color = (255, 255, 255, 255)
    elif level <= 6:
        # Silver / Platinum
        base_color = (192, 192, 192, 255)
        border_color = (220, 220, 220, 255)
        text_color = (255, 255, 255, 255)
    elif level <= 9:
        # Gold
        base_color = (255, 215, 0, 255)
        border_color = (255, 255, 255, 255)
        text_color = (0, 0, 0, 255)
    else:
        # Diamond / Amethyst / Ruby (Premium SVIP colors)
        base_color = (148, 0, 211, 255) # Dark violet
        border_color = (0, 255, 255, 255) # Cyan glow
        text_color = (255, 255, 255, 255)

    # Draw a stylized hexagon or circle
    # We will draw a glowing circle for simplicity
    center_x, center_y = 150, 150
    radius = 120

    # Draw outer glow
    for r in range(radius + 20, radius, -2):
        alpha = int(255 * (1 - (r - radius) / 20))
        draw.ellipse([center_x - r, center_y - r, center_x + r, center_y + r], outline=border_color[:3] + (alpha,), width=2)

    # Draw main body
    draw.ellipse([center_x - radius, center_y - radius, center_x + radius, center_y + radius], fill=base_color, outline=border_color, width=8)

    # Draw Inner star
    # A simple star or just text
    # Let's add some inner ring
    draw.ellipse([center_x - radius + 20, center_y - radius + 20, center_x + radius - 20, center_y + radius - 20], outline=(255, 255, 255, 100), width=4)

    # Draw Text
    text = f"VIP\n{level}"
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 60)
    except:
        font = ImageFont.load_default()

    # Center text manually
    draw.text((center_x, center_y - 20), "VIP", font=font, fill=text_color, anchor="mm")
    draw.text((center_x, center_y + 40), str(level), font=font, fill=text_color, anchor="mm")

    # Add some premium accents (diamonds or stars around)
    if level > 6:
        # Add 3 stars at the top
        for dx in [-50, 0, 50]:
            dy = -100 if dx == 0 else -80
            draw.text((center_x + dx, center_y + dy), "★", font=font, fill=border_color, anchor="mm")

    img.save(output_path)

out_dir = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/Images/Profile"
os.makedirs(out_dir, exist_ok=True)

for i in range(1, 13):
    generate_vip_badge(i, os.path.join(out_dir, f"vip{i}.png"))

print("Successfully generated 12 unique VIP badges!")
