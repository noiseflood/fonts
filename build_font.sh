#!/bin/bash
# Build font from PNG glyph images
# Usage: ./build_font.sh [font_name]
# Example: ./build_font.sh soldier

FONT_NAME=${1:-soldier}
FONT_TITLE="$(echo "$FONT_NAME" | sed 's/\b\(.\)/\u\1/g')Mono"  # Capitalize first letter and add Mono

echo "Building $FONT_TITLE font from glyphs/$FONT_NAME..."
echo

# Check if glyph directory exists
if [ ! -d "glyphs/$FONT_NAME" ]; then
    echo "Error: glyphs/$FONT_NAME directory not found!"
    exit 1
fi

# Create directories
mkdir -p "build/svg_$FONT_NAME"
mkdir -p "output/$FONT_NAME"

# Step 1: Convert all PNGs to SVGs
echo "Step 1: Converting PNGs to SVGs..."

count=0
total=$(ls -1 glyphs/$FONT_NAME/*.png 2>/dev/null | wc -l)

if [ $total -eq 0 ]; then
    echo "Error: No PNG files found in glyphs/$FONT_NAME/"
    exit 1
fi

for png in glyphs/$FONT_NAME/*.png; do
    filename=$(basename "$png" .png)
    unicode_value=$((16#$filename))

    # Skip if outside ASCII printable range
    if [ $unicode_value -lt 32 ] || [ $unicode_value -gt 126 ]; then
        continue
    fi

    count=$((count + 1))
    echo -n "[$count/$total] Converting $filename..."

    # Special case for space (0x20)
    if [ $unicode_value -eq 32 ]; then
        echo '<?xml version="1.0" standalone="no"?><svg version="1.1" xmlns="http://www.w3.org/2000/svg"></svg>' > "build/svg_$FONT_NAME/$filename.svg"
        echo " (space)"
    else
        # Convert PNG to PBM then to SVG
        # -trim removes whitespace around the glyph for proper positioning
        # -bordercolor white -border 1 adds minimal border to prevent edge clipping
        magick "$png" -alpha remove -threshold 50% -trim -bordercolor white -border 1 -type bilevel "build/svg_$FONT_NAME/$filename.pbm" 2>/dev/null
        potrace -s "build/svg_$FONT_NAME/$filename.pbm" -o "build/svg_$FONT_NAME/$filename.svg" 2>/dev/null
        rm -f "build/svg_$FONT_NAME/$filename.pbm"
        echo " ✓"
    fi
done

echo
echo "Step 2: Generating font with FontForge..."

# Step 2: Create FontForge script and run it
fontforge -lang=py -c "
import fontforge
import psMat
import sys
import os
from pathlib import Path

print('Creating $FONT_TITLE font...', file=sys.stderr)

# Create font
font = fontforge.font()
font.fontname = '$FONT_TITLE'
font.familyname = '$FONT_TITLE'
font.fullname = '$FONT_TITLE Regular'
font.copyright = 'Copyright (c) 2024'
font.version = '1.0'
font.em = 1000
font.ascent = 800
font.descent = 200

# Import all SVG files
svg_dir = Path('build/svg_$FONT_NAME')
svg_files = sorted(svg_dir.glob('*.svg'))
print(f'Found {len(svg_files)} SVG files', file=sys.stderr)

GLYPH_WIDTH = 600  # Monospace width
GLYPH_HEIGHT = 800  # Target height (ascent)
BASELINE_OFFSET = 0  # Y offset from baseline

success_count = 0
for svg_path in svg_files:
    filename = svg_path.stem
    try:
        unicode_value = int(filename, 16)

        glyph = font.createChar(unicode_value)

        # Don't import outline for space
        if unicode_value != 0x20:
            glyph.importOutlines(str(svg_path))
            glyph.removeOverlap()
            glyph.correctDirection()

            # Get the bounding box of the imported glyph
            bbox = glyph.boundingBox()  # Returns (xmin, ymin, xmax, ymax)
            if bbox[2] > bbox[0]:  # If glyph has content
                glyph_w = bbox[2] - bbox[0]
                glyph_h = bbox[3] - bbox[1]

                # Scale to fit within target height while maintaining aspect ratio
                if glyph_h > 0:
                    scale = GLYPH_HEIGHT / glyph_h
                    # Cap the scale so glyphs don't get too wide
                    if glyph_w * scale > GLYPH_WIDTH * 0.9:
                        scale = (GLYPH_WIDTH * 0.9) / glyph_w

                    # Apply scaling from origin
                    transform = psMat.scale(scale)
                    glyph.transform(transform)

                    # Get new bounding box after scaling
                    bbox = glyph.boundingBox()
                    glyph_w = bbox[2] - bbox[0]
                    glyph_h = bbox[3] - bbox[1]

                # Calculate centering: move glyph so it's centered in GLYPH_WIDTH
                # and positioned correctly on the baseline
                target_left = (GLYPH_WIDTH - glyph_w) / 2
                target_bottom = BASELINE_OFFSET

                move_x = target_left - bbox[0]
                move_y = target_bottom - bbox[1]

                transform = psMat.translate(move_x, move_y)
                glyph.transform(transform)

            glyph.canonicalContours()
            glyph.canonicalStart()

        glyph.width = GLYPH_WIDTH  # Monospace width
        success_count += 1

    except Exception as e:
        print(f'Error with {filename}: {e}', file=sys.stderr)

print(f'Successfully imported {success_count} glyphs', file=sys.stderr)

# Generate font files
print('Generating font files...', file=sys.stderr)
font.generate('output/$FONT_NAME/$FONT_TITLE.ttf')
print('Generated TTF', file=sys.stderr)

font.generate('output/$FONT_NAME/$FONT_TITLE.otf')
print('Generated OTF', file=sys.stderr)

font.generate('output/$FONT_NAME/$FONT_TITLE.woff')
print('Generated WOFF', file=sys.stderr)

font.generate('output/$FONT_NAME/$FONT_TITLE.woff2')
print('Generated WOFF2', file=sys.stderr)

print('Font generation complete!', file=sys.stderr)
" 2>&1 | grep -v "Copyright\|License\|Version:\|Core python\|Based on sources"

echo
echo "Step 3: Checking output..."
if ls output/$FONT_NAME/*.ttf 1> /dev/null 2>&1; then
    echo "✅ Success! Font files generated in output/$FONT_NAME/:"
    ls -lh output/$FONT_NAME/*
else
    echo "❌ Error: Font files were not generated"
    exit 1
fi