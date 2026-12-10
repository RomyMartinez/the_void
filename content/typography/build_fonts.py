"""Build The Void's original TrueType fonts from editable paths.

Requires Python 3.12+, fonttools, shapely and pillow.
"""

import unicodedata
from pathlib import Path

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from PIL import Image, ImageDraw, ImageFont
from shapely import LineString, box, union_all
from shapely.geometry.polygon import orient


# Paths run along stroke centerlines. Each cell uses a 10-unit cap height.
# A slash lifts the pen. Repeating the first point closes a path.
GLYPHS = {
    "A": (8, "0,0 0,7.7 2.3,10 5.7,10 8,7.7 8,0 / 0,4.1 8,4.1"),
    "B": (7.7, "0,0 0,10 5.7,10 7.2,8.5 7.2,6.6 5.8,5.2 0,5.2 / 5.8,5.2 7.7,3.5 7.7,1.7 6,0 0,0"),
    "C": (7.8, "7.8,8.4 6.2,10 2.1,10 0,7.9 0,2.1 2.1,0 6.2,0 7.8,1.6"),
    "D": (8, "0,0 0,10 5.5,10 8,7.5 8,2.5 5.5,0 0,0"),
    "E": (7.2, "7.2,10 0,10 0,0 7.2,0 / 0,5.2 5.9,5.2"),
    "F": (7.2, "7.2,10 0,10 0,0 / 0,5.2 5.9,5.2"),
    "G": (8, "8,8.4 6.4,10 2.1,10 0,7.9 0,2.1 2.1,0 6.4,0 8,1.6 8,4.7 4.6,4.7"),
    "H": (8, "0,0 0,10 / 8,0 8,10 / 0,5.2 8,5.2"),
    "I": (0, "0,0 0,10"),
    "J": (7, "7,10 7,2 5,0 1.8,0 0,1.8 0,3"),
    "K": (7.8, "0,0 0,10 / 7.4,10 2.6,5.2 0,5.2 / 2.6,5.2 7.8,0"),
    "L": (7.1, "0,10 0,0 7.1,0"),
    "M": (9.5, "0,0 0,10 1.1,10 4.75,5.6 8.4,10 9.5,10 9.5,0"),
    "N": (8.2, "0,0 0,10 1.1,10 8.2,0 8.2,10"),
    "O": (8.4, "2.2,0 0,2.2 0,7.8 2.2,10 6.2,10 8.4,7.8 8.4,2.2 6.2,0 2.2,0"),
    "P": (7.6, "0,0 0,10 5.8,10 7.6,8.2 7.6,6 5.8,4.2 0,4.2"),
    "Q": (8.9, "2.2,0 0,2.2 0,7.8 2.2,10 6.2,10 8.4,7.8 8.4,2.2 6.2,0 2.2,0 / 5.6,3.1 8.9,-0.2"),
    "R": (8, "0,0 0,10 5.8,10 7.6,8.2 7.6,6.2 5.8,4.4 0,4.4 / 4.6,4.4 8,0"),
    "S": (7.5, "7.5,8.6 6.1,10 1.7,10 0,8.3 0,6.7 1.55,5.15 5.9,5.15 7.5,3.55 7.5,1.7 5.8,0 1.45,0 0,1.45"),
    "T": (8.2, "0,10 8.2,10 / 4.1,10 4.1,0"),
    "U": (8.1, "0,10 0,2.1 2.1,0 6,0 8.1,2.1 8.1,10"),
    "V": (8.4, "0,10 4.2,0 8.4,10"),
    "W": (11, "0,10 2.35,0 3.15,0 5.5,6.4 7.85,0 8.65,0 11,10"),
    "X": (8.2, "0,0 8.2,10 / 0,10 8.2,0"),
    "Y": (8.2, "0,10 4.1,5 8.2,10 / 4.1,5 4.1,0"),
    "Z": (7.8, "0,10 7.8,10 7.8,9.6 0,0.4 0,0 7.8,0"),
    "a": (6.2, "0.4,6.2 1.35,7.15 4.75,7.15 6.2,5.7 6.2,0 / 6.2,3.9 1.35,3.9 0,2.65 0,1.15 1.25,0 4.7,0 6.2,1.5"),
    "b": (6.2, "0,10.3 0,0 / 0,5.6 1.55,7.15 4.65,7.15 6.2,5.6 6.2,1.55 4.65,0 1.55,0 0,1.55"),
    "c": (5.9, "5.9,5.95 4.7,7.15 1.55,7.15 0,5.6 0,1.55 1.55,0 4.7,0 5.9,1.2"),
    "d": (6.2, "6.2,10.3 6.2,0 / 6.2,5.6 4.65,7.15 1.55,7.15 0,5.6 0,1.55 1.55,0 4.65,0 6.2,1.55"),
    "e": (6.2, "0,3.7 6.2,3.7 6.2,5.6 4.65,7.15 1.55,7.15 0,5.6 0,1.55 1.55,0 4.9,0 6,1.1"),
    "f": (4.55, "4.55,10.3 3,10.3 1.55,8.85 1.55,0 / 0,7.15 4.3,7.15"),
    "g": (6.2, "6.2,7.15 6.2,-1.4 4.65,-2.95 1.4,-2.95 0.55,-2.1 / 6.2,5.55 4.6,7.15 1.55,7.15 0,5.6 0,1.55 1.55,0 4.6,0 6.2,1.6"),
    "h": (6, "0,0 0,10.3 / 0,5.6 1.55,7.15 4.55,7.15 6,5.7 6,0"),
    "i": (0, "0,0 0,7.15 / 0,9.25 0,10.3"),
    "j": (2.15, "0,-2.95 0.9,-2.95 2.15,-1.7 2.15,7.15 / 2.15,9.25 2.15,10.3"),
    "k": (6, "0,0 0,10.3 / 0,3.45 2.2,3.45 5.9,7.15 / 2.2,3.45 6,0"),
    "l": (1.5, "0,10.3 0,1.3 1.3,0 1.5,0"),
    "m": (9.45, "0,0 0,7.15 / 0,5.85 1.3,7.15 3.45,7.15 4.75,5.85 4.75,0 / 4.75,5.85 6.05,7.15 8.15,7.15 9.45,5.85 9.45,0"),
    "n": (6, "0,0 0,7.15 / 0,5.6 1.55,7.15 4.55,7.15 6,5.7 6,0"),
    "o": (6.2, "1.55,0 0,1.55 0,5.6 1.55,7.15 4.65,7.15 6.2,5.6 6.2,1.55 4.65,0 1.55,0"),
    "p": (6.2, "0,-2.95 0,7.15 / 0,5.6 1.55,7.15 4.65,7.15 6.2,5.6 6.2,1.55 4.65,0 1.55,0 0,1.55"),
    "q": (6.2, "6.2,-2.95 6.2,7.15 / 6.2,5.6 4.65,7.15 1.55,7.15 0,5.6 0,1.55 1.55,0 4.65,0 6.2,1.55"),
    "r": (4.2, "0,0 0,7.15 / 0,5.45 1.7,7.15 4.2,7.15"),
    "s": (5.8, "5.8,6.1 4.75,7.15 1.3,7.15 0,5.85 0,4.9 1.15,3.75 4.65,3.75 5.8,2.6 5.8,1.25 4.55,0 1.1,0 0,1.1"),
    "t": (4.7, "1.1,9.3 1.1,1.4 2.5,0 4.7,0 / 0,7.15 4.45,7.15"),
    "u": (6, "0,7.15 0,1.45 1.45,0 4.45,0 6,1.55 / 6,7.15 6,0"),
    "v": (6.25, "0,7.15 3.125,0 6.25,7.15"),
    "w": (8.6, "0,7.15 1.9,0 2.5,0 4.3,4.8 6.1,0 6.7,0 8.6,7.15"),
    "x": (5.9, "0,0 5.9,7.15 / 0,7.15 5.9,0"),
    "y": (6.25, "0,7.15 3.15,0.2 / 6.25,7.15 1.65,-2.95"),
    "z": (5.9, "0,7.15 5.9,7.15 5.9,6.85 0,0.3 0,0 5.9,0"),
    "0": (7.8, "2,0 0,2 0,8 2,10 5.8,10 7.8,8 7.8,2 5.8,0 2,0 / 3.1,4.1 4.7,5.9"),
    "1": (6.8, "0.35,7.35 3.45,10 3.45,0 / 0,0 6.8,0"),
    "2": (7.65, "0,8.35 1.65,10 5.9,10 7.65,8.25 7.65,6.45 0,0.4 0,0 7.65,0"),
    "3": (7.45, "0,8.4 1.6,10 5.8,10 7.45,8.35 7.45,6.7 5.9,5.15 3,5.15 / 5.9,5.15 7.45,3.6 7.45,1.65 5.8,0 1.6,0 0,1.6"),
    "4": (7.7, "5.7,0 5.7,10 5.1,10 0,3.55 0,3.1 7.7,3.1"),
    "5": (7.55, "7.1,10 0.35,10 0.35,5.3 5.85,5.3 7.55,3.6 7.55,1.65 5.9,0 1.6,0 0,1.6"),
    "6": (7.65, "7.25,8.55 5.8,10 2.1,10 0,7.9 0,2 2,0 5.95,0 7.65,1.7 7.65,3.45 5.95,5.15 1.7,5.15 0,3.45"),
    "7": (7.6, "0,10 7.6,10 7.6,9.5 2.4,0"),
    "8": (7.75, "1.7,5.1 0.25,6.55 0.25,8.4 1.85,10 5.9,10 7.5,8.4 7.5,6.55 6.05,5.1 1.7,5.1 0,3.4 0,1.7 1.7,0 6.05,0 7.75,1.7 7.75,3.4 6.05,5.1"),
    "9": (7.65, "0.4,1.45 1.85,0 5.55,0 7.65,2.1 7.65,8 5.65,10 1.7,10 0,8.3 0,6.55 1.7,4.85 5.95,4.85 7.65,6.55"),
    ".": (0, "0,0 0,1.1"),
    ",": (0.65, "0.65,1.15 0.65,0.1 0,-1.25"),
    ":": (0, "0,0 0,1.1 / 0,5.85 0,6.95"),
    ";": (0.65, "0.65,1.15 0.65,0.1 0,-1.25 / 0.65,5.85 0.65,6.95"),
    "!": (0, "0,0 0,1.1 / 0,3.3 0,10"),
    "?": (6.6, "0,8.4 1.6,10 5,10 6.6,8.4 6.6,6.85 3.3,4.1 3.3,3.35 / 3.3,0 3.3,1.1"),
    "-": (4.1, "0,3.9 4.1,3.9"),
    "–": (6, "0,3.9 6,3.9"),
    "—": (9, "0,3.9 9,3.9"),
    "_": (6.3, "0,-1.45 6.3,-1.45"),
    "'": (0, "0,8.25 0,10"),
    '"': (2.15, "0,8.25 0,10 / 2.15,8.25 2.15,10"),
    "(": (2.5, "2.5,10.1 0,7.6 0,2.15 2.5,-0.35"),
    "[": (2.75, "2.75,10 0,10 0,0 2.75,0"),
    "/": (5.7, "0,-0.3 5.7,10.3"),
    "+": (6.2, "0,4.15 6.2,4.15 / 3.1,1.05 3.1,7.25"),
    "=": (5.5, "0,2.55 5.5,2.55 / 0,5.75 5.5,5.75"),
    "&": (7, "7,0 0.25,6.95 0.25,8.6 1.65,10 4.05,10 5.25,8.8 5.25,7.4 0,3 0,1.6 1.6,0 4.3,0 7,3.4 7,4.6"),
    "%": (8, "0,0 8,10 / 0,8.3 0,9.55 0.45,10 1.7,10 2.15,9.55 2.15,8.3 1.7,7.85 0.45,7.85 0,8.3 / 5.85,0.45 5.85,1.7 6.3,2.15 7.55,2.15 8,1.7 8,0.45 7.55,0 6.3,0 5.85,0.45"),
    "·": (0, "0,3.55 0,4.65"),
    "@": (9.1, "8,0 2,0 0,2 0,8 2,10 7.35,10 9.1,8.25 9.1,4.25 8.1,3.25 6.8,3.25 6.8,7.2 4.35,7.2 3.1,5.95 3.1,4.5 4.35,3.25 6.8,3.25"),
}

ACCENTS = {
    "\u0300": "-1.1,2.15 0.75,0.55",
    "\u0301": "-0.75,0.55 1.1,2.15",
    "\u0303": "-2.15,0.6 -1.15,1.65 0,1.65 0.9,0.8 1.6,0.8 2.35,1.5",
    "\u0308": "-1.25,0.65 -1.25,1.7 / 1.25,0.65 1.25,1.7",
    "\u0302": "-1.6,0.55 0,2.2 1.6,0.55",
    "\u0327": "0,0 -0.7,-0.9 0.7,-1.35 0.7,-2.0 -1.2,-2.0",
}

MIRRORED = {")": "(", "]": "[", "\\": "/", "¡": "!", "¿": "?"}
ALIASES = {"’": "'", "‘": "'", "“": '"', "”": '"'}
EXTRA = "ÁÉÍÓÚÜÑáéíóúüñÀÂÃÇÊÔÕàâãçêôõÈÌÒÙèìòù"


def parse_paths(description):
    return [
        [tuple(map(float, point.split(","))) for point in path.split()]
        for path in description.split("/")
    ]


def get_paths(character):
    if character in ALIASES:
        return get_paths(ALIASES[character])
    if character in MIRRORED:
        width, paths = get_paths(MIRRORED[character])
        if character in "¡¿":
            return width, [[(width - x, 7.15 - y) for x, y in path] for path in paths]
        return width, [[(width - x, y) for x, y in path] for path in paths]
    if character in GLYPHS:
        width, description = GLYPHS[character]
        return width, parse_paths(description)
    letter, accent = unicodedata.normalize("NFD", character)
    width, paths = get_paths(letter)
    if letter == "i":
        paths = paths[:1]
    y_offset = -0.55 if accent == "\u0327" else (11.35 if letter.isupper() else 8.75)
    for path in parse_paths(ACCENTS[accent]):
        paths.append([(x + width / 2, y + y_offset) for x, y in path])
    return width, paths


def stroke(path, thickness):
    return LineString(path).buffer(thickness / 2, cap_style="square", join_style="mitre", mitre_limit=2)


def glyph_for(character, thickness, bearing, width_scale):
    _, paths = get_paths(character)
    shape = union_all([stroke(path, thickness) for path in paths])
    if character == "V":
        shape = shape.intersection(box(-12, -thickness / 2, 16, 10 + thickness / 2))
    left, _, right, _ = shape.bounds
    x_scale = 62 * width_scale
    baseline = thickness / 2
    pen = TTGlyphPen(None)
    polygons = [shape] if shape.geom_type == "Polygon" else shape.geoms
    for component in polygons:
        polygon = orient(component, sign=-1)
        for contour in (polygon.exterior, *polygon.interiors):
            points = [(round((x - left) * x_scale + bearing), round((y + baseline) * 62)) for x, y in contour.coords[:-1]]
            unique = list(dict.fromkeys(points))
            if len(unique) < 3:
                continue
            pen.moveTo(unique[0])
            for point in unique[1:]:
                pen.lineTo(point)
            pen.closePath()
    return pen.glyph(), (round((right - left) * x_scale + bearing * 2), bearing)


def build_font(output, style, thickness, bearing, width_scale, weight):
    characters = sorted(set(GLYPHS) | set(EXTRA) | set(MIRRORED) | set(ALIASES))
    cmap = {ord(character): f"uni{ord(character):04X}" for character in characters}
    cmap.update({32: "space", 160: "space"})
    names = [".notdef", "space", *(cmap[ord(character)] for character in characters)]
    glyphs = {name: TTGlyphPen(None).glyph() for name in names[:2]}
    metrics = {".notdef": (490, 0), "space": (295, 0)}
    for character in characters:
        glyphs[cmap[ord(character)]], metrics[cmap[ord(character)]] = glyph_for(
            character, thickness, bearing, width_scale
        )
    family = "The Void Display" if style == "Display" else "The Void Interface"
    postscript = f"TheVoid{style}-Regular"
    font = FontBuilder(1000, isTTF=True)
    font.setupGlyphOrder(names)
    font.setupCharacterMap(cmap)
    font.setupGlyf(glyphs)
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=955, descent=-205, lineGap=50)
    font.setupNameTable({
        "familyName": family,
        "styleName": "Regular",
        "uniqueFontIdentifier": f"{postscript} 1.0",
        "fullName": family,
        "psName": postscript,
        "version": "Version 1.000",
    })
    font.setupOS2(
        sTypoAscender=955, sTypoDescender=-205, sTypoLineGap=50,
        usWinAscent=970, usWinDescent=230, usWeightClass=weight,
        sxHeight=round((7.15 + thickness) * 62),
        sCapHeight=round((10 + thickness) * 62),
    )
    font.setupPost()
    font.setupMaxp()
    pairs = {"AV": -40, "AW": -38, "AY": -46, "AT": -30, "TA": -30, "VA": -40, "WA": -37,
             "YA": -45, "VO": -25, "TV": -16, "To": -37, "Te": -35, "Ty": -38,
             "Va": -35, "Ve": -33, "Vo": -33, "Ye": -37, "Yo": -35, "LT": -30, "LV": -36}
    rules = [
        f"pos {cmap[ord(left)]} {cmap[ord(right)]} {value};"
        for (left, right), value in pairs.items()
    ]
    addOpenTypeFeaturesFromString(font.font, "feature kern {\n" + "\n".join(rules) + "\n} kern;")
    font.save(output / f"TheVoid{style}.ttf")


def specimen(output):
    image = Image.new("RGB", (1440, 880), "#101a29")
    draw = ImageDraw.Draw(image)
    ivory, muted, amber = "#f6e7cf", "#aebfd4", "#e8b477"
    display, interface = [output / f"TheVoid{style}.ttf" for style in ("Display", "Interface")]

    def label(x, y, text, file, size, color):
        draw.text((x, y), text, fill=color, font=ImageFont.truetype(str(file), size), anchor="lt")

    label(100, 90, "THE VOID", display, 154, ivory)
    label(108, 239, "Estación de relevo", display, 47, ivory)
    draw.line((104, 325, 1336, 325), fill="#33435a", width=2)
    draw.rectangle((105, 385, 423, 450), fill=ivory)
    label(128, 405, "Continuar", interface, 34, "#101a29")
    label(106, 491, "Crear personaje", interface, 31, ivory)
    label(106, 551, "Salir", interface, 31, muted)
    label(590, 401, "Elige tu Marca", interface, 39, ivory)
    label(590, 471, "Llama · Velo · Esencia · Abismo", interface, 31, amber)
    label(590, 531, "¿Quién responde a la señal?", interface, 28, muted)
    draw.line((104, 635, 1336, 635), fill="#33435a", width=2)
    label(106, 691, "ABCDEFGHIJKLMNOPQRSTUVWXYZ", display, 40, ivory)
    label(106, 761, "abcdefghijklmnñopqrstuvwxyz   0123456789   ÁÉÍÓÚÜ ¡¿", interface, 33, ivory)
    image.save(output / "muestra.png")


if __name__ == "__main__":
    output = Path(__file__).resolve().parent
    build_font(output, "Display", thickness=2.02, bearing=43, width_scale=1.06, weight=700)
    build_font(output, "Interface", thickness=1.27, bearing=38, width_scale=0.95, weight=400)
    specimen(output)
