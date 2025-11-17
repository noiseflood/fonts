# Font Generator

Convert PNG glyph images into font files (TTF, OTF, WOFF, WOFF2).

## Directory Structure

```
.
├── glyphs/               # Source PNG images for each font
│   └── soldier/          # Soldier font glyphs (95 characters, ASCII 0x20-0x7E)
│       ├── 0041.png      # Character 'A'
│       ├── 0042.png      # Character 'B'
│       └── ...           # One PNG per character, named by hex Unicode value
│
├── output/               # Generated font files (organized by font name)
│   └── soldier/
│       ├── SoldierMono.ttf   # TrueType Font (15K)
│       ├── SoldierMono.otf   # OpenType Font (57K)
│       ├── SoldierMono.woff  # Web Font (9.9K)
│       └── SoldierMono.woff2 # Compressed Web Font (8.6K)
│
├── build/                # Build artifacts (gitignored)
│   └── svg_soldier/      # Intermediate SVG files for faster rebuilds
│
└── build_font.sh         # Build script
```

## Building Fonts

### Build a specific font
```bash
./build_font.sh soldier    # Builds SoldierMono font
```

### Build script usage
```bash
./build_font.sh [font_name]
```
The script will:
1. Look for PNG glyphs in `glyphs/[font_name]/`
2. Convert them to SVG (stored in `build/svg_[font_name]/`)
3. Generate fonts in `output/[font_name]/`

## Adding New Fonts

1. Create a new directory in `glyphs/` with your font name
2. Add PNG images named by their Unicode hex value (e.g., `0041.png` for 'A')
3. Run `./build_font.sh your_font_name`

## Requirements

- macOS with Homebrew
- ImageMagick 7+ (`brew install imagemagick`)
- Potrace (`brew install potrace`)
- FontForge (`brew install fontforge`)

## Using the Fonts

### Desktop (macOS)
```bash
# Install to user fonts
cp output/soldier/SoldierMono.ttf ~/Library/Fonts/
```

### Web
```css
@font-face {
    font-family: 'SoldierMono';
    src: url('fonts/SoldierMono.woff2') format('woff2'),
         url('fonts/SoldierMono.woff') format('woff');
}

body {
    font-family: 'SoldierMono', monospace;
}
```

## Font Specifications

- **Type**: Monospace
- **Character Width**: 600 units
- **EM Square**: 1000 units
- **Ascent**: 800 units
- **Descent**: 200 units
- **Character Range**: ASCII printable (0x20-0x7E)

## PNG Glyph Requirements

- **Format**: Black text on transparent background
- **Naming**: 4-digit hexadecimal Unicode value (e.g., `0041.png` for 'A')
- **Size**: Higher resolution is better (at least 200x200px recommended)
- **Color**: Pure black (#000000) for best vectorization