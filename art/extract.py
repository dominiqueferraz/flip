"""Extract full-resolution assets from the archived Beam Blips concept sheets."""
from pathlib import Path
from statistics import median
from html import escape
import os
import shutil
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ART = Path(__file__).resolve().parent
SOURCES = ART / "sources"
LIBRARY = ART / "library"
RUNTIME = ART.parent / "assets/art"
CHAPTERS = ("flip", "glass", "color", "traffic", "swivel", "trail")


def parts(source, names, columns, rows=1):
    with Image.open(SOURCES / (source + ".png")) as image:
        width, height = image.size
        for i, name in enumerate(names):
            x, y = i % columns, i // columns
            yield name, image.crop((x*width//columns, y*height//rows,
                                    (x+1)*width//columns, (y+1)*height//rows))


def save(image, path, *, lossless=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix == ".webp":
        image.save(path, quality=90, method=6, lossless=lossless, exact=lossless)
    else:
        image.save(path)


def home_logos():
    for edition in ("zen", "pocket"):
        with Image.open(SOURCES / "home" / f"{edition}-logo.png") as source:
            alpha = source.getchannel("A")
            ink = alpha.point(lambda value: 255 if value > 20 else 0)
            left, top, right, bottom = ink.getbbox()
            logo = source.crop((max(0, left - 4), max(0, top - 4),
                                min(source.width, right + 4), min(source.height, bottom + 4)))
            logo.thumbnail((1440, 720), Image.Resampling.LANCZOS)
            save(logo, RUNTIME / "covers" / f"{edition}-logo.webp")


def cutout(image, bounds, shape=None):
    """Antialiased local silhouette, preserving all original interior pixels."""
    part = image.crop(bounds).convert("RGBA")
    w, h = part.size
    mask = Image.new("L", (w*4, h*4))
    draw = ImageDraw.Draw(mask)
    if shape is None:
        draw.ellipse((1, 1, w*4-2, h*4-2), fill=255)
    else:
        draw.polygon([(4*x, 4*y) for x, y in shape], fill=255)
    part.putalpha(mask.resize(part.size, Image.Resampling.LANCZOS))
    return part


def blade(image, a, b, width):
    """Use an antialiased capsule mask on the original painted mirror."""
    radius = width / 2
    box = (int(min(a[0], b[0])-radius), int(min(a[1], b[1])-radius),
           int(max(a[0], b[0])+radius+1), int(max(a[1], b[1])+radius+1))
    piece = image.crop(box).convert("RGBA")
    mask = Image.new("L", (piece.width*4, piece.height*4))
    draw = ImageDraw.Draw(mask)
    ends = [((x-box[0])*4, (y-box[1])*4) for x, y in (a,b)]
    draw.line(ends, width=width*4, fill=255)
    for x,y in ends:
        draw.ellipse((x-radius*4,y-radius*4,x+radius*4,y+radius*4),fill=255)
    piece.putalpha(mask.resize(piece.size,Image.Resampling.LANCZOS))
    return piece


def zen_wildlife():
    for chapter, cell in parts("zen-wildlife-atlas", CHAPTERS, 3, 2):
        butterfly = chapter == "color"
        if butterfly:
            # The butterfly's feet overlap a leaf. Trace the toes where the
            # paint touches so both feet stay with the butterfly.
            ImageDraw.Draw(cell).polygon([
                (225, 380), (247, 399), (250, 407), (254, 410),
                (255, 408), (252, 405), (249, 399), (273, 384),
                (278, 389), (284, 394), (287, 394), (286, 392),
                (282, 391), (277, 385), (276, 381), (385, 378),
                (385, 455), (225, 455),
            ], fill=(0, 0, 0, 0))
            # The right edge of this sample follows the painted body's axis.
            cell = cell.transform((256, 512), Image.Transform.QUAD,
                                  (18, -7, -64, 505, 223, 512, 305, 0),
                                  Image.Resampling.BICUBIC)
        # Faint matte noise extends to the atlas edges. Measure the visible
        # silhouette but retain its original alpha and a slim antialias margin.
        alpha = cell.getchannel("A")
        x0, y0, x1, y1 = alpha.point(lambda a: 255 if a >= 8 else 0).getbbox()
        sprite = cell.crop((max(0, x0-2), max(0, y0-2),
                            min(cell.width, x1+2), min(cell.height, y1+2)))
        sprite.thumbnail((128 if butterfly else 256, 256), Image.Resampling.LANCZOS)
        if butterfly:
            half = sprite
            sprite = Image.new("RGBA", (2 * half.width, half.height))
            sprite.paste(half, (0, 0))
            sprite.paste(ImageOps.mirror(half), (half.width, 0))
        path = RUNTIME / "sprites" / f"zen-{chapter}-animal.webp"
        save(sprite, path, lossless=butterfly)


def extra_sprites():
    # Absolute coordinates in the original sheets, keeping pivot and orientation.
    mirrors = [
        ("pocket-parade","pocket-parade",(978,662),(1021,706),19),
        ("turntable","turntable",(1010,668),(1047,625),15),
        ("afterglow","afterglow",(966,691),(998,659),8),
        ("glass-and-court","milk-glass",(658,506),(715,450),15),
        ("glass-and-court","night-court",(1426,511),(1488,450),12),
        ("water-and-light","stillwater",(554,426),(590,464),8),
        ("water-and-light","passing-light",(1323,426),(1357,464),8),
        ("zen-chapters","zen/flip",(209,139),(300,229),4),
        ("zen-chapters","zen/glass",(557,270),(625,196),4),
        ("zen-chapters","zen/color",(1227,146),(1299,218),4),
        ("zen-chapters","zen/traffic",(132,661),(197,592),5),
        ("zen-chapters","zen/swivel",(787,856),(857,778),5),
        ("zen-chapters","zen/trail",(1392,731),(1454,801),5),
    ]
    for source, directory, a, b, width in mirrors:
        with Image.open(SOURCES/(source+".png")) as image:
            save(blade(image,a,b,width),LIBRARY/directory/"mirror.png")
    with Image.open(SOURCES/"zen-chapters.png") as image:
        for chapter,box in zip(CHAPTERS,[(78,189,105,215),(592,291,619,318),
                (1102,330,1130,359),(86,808,113,835),(593,804,621,831),(1354,670,1380,696)]):
            save(cutout(image,box),LIBRARY/"zen"/chapter/"blip.png")
        save(image.crop((740,185,874,343)), LIBRARY/"zen/glass/pane.png")
        save(blade(image,(225,737),(225,702),12),LIBRARY/"zen/traffic/gate-post.png")
        save(cutout(image,(1395,630,1411,647),[(8,0),(16,8),(8,17),(0,8)]),
             LIBRARY/"zen/trail/bit.png")
    with Image.open(SOURCES/"pocket-parade.png") as image:
        save(image.crop((37,52,533,621)), LIBRARY/"pocket-parade/title-print.png")
        save(cutout(image,(111,672,405,961)),LIBRARY/"pocket-parade/cover-blip.png")
    for source, names in [("zen-clean-plates",CHAPTERS),("pocket-clean-plates",CHAPTERS)]:
        with Image.open(SOURCES/(source+".png")) as image:
            assert image.size == (1536,1024), (source, image.size)


def pigment_wake(panel, x, y, ink):
    """Recover a brush alpha from the paper immediately above and below it."""
    width, height = 60, 30
    piece = Image.new("RGBA", (width, height))
    for u in range(width):
        sx = x - 12 - width + u
        paper = [tuple(median(panel.getpixel((sx, sy))[c] for sy in rows)
                       for c in range(3))
                 for rows in (range(y-20, y-14), range(y+15, y+21))]
        for v in range(height):
            f = v / (height-1)
            bg = [top*(1-f) + bottom*f for top,bottom in zip(*paper)]
            delta = [fg-b for fg,b in zip(ink,bg)]
            sample = panel.getpixel((sx,y-height//2+v))
            alpha = sum((px-b)*d for px,b,d in zip(sample,bg,delta)) / max(1,sum(d*d for d in delta))
            feather = min(1,u/7,v/5,(height-1-v)/5)
            piece.putpixel((u,v), (*ink,round(255*max(0,min(1,alpha-.018))*feather)))
    return piece


def portrait_plate(clean, original, chapter):
    """Keep both painted edges at their original scale on a tall canvas.

    Extend a quiet band of paper between them. A sloping band passes between
    the two Color washes and between the two Glass facets.
    """
    width, height = clean.size
    original = original.convert("RGB").resize(clean.size)
    clean = clean.convert("RGB").copy()
    # Beyond the last grid row the archived painting is free of game marks.
    edge = Image.new("L", (1,height))
    edge_start = .915 if chapter == "glass" else .865
    edge.putdata([int(255*max(0,min(1,(y/height-edge_start)/.045))) for y in range(height)])
    clean.paste(original,(0,0),edge.resize(clean.size))
    # The Traffic drawing has a narrow wall shadow along its left side.
    if chapter == "traffic":
        margin = Image.new("L", clean.size)
        ImageDraw.Draw(margin).polygon([(0,62),(23,62),(18,450),(0,450)],fill=255)
        clean.paste(original,(0,0),margin.filter(ImageFilter.GaussianBlur(3)))
    quiet = {"color": (.27,.80), "glass": (.66,.32)}.get(chapter,(.48,.48))
    # These pieces of paper avoid both the board marks and the painted facet
    # edges, which would become repeated diamonds when mirrored across a tile.
    gx,gy = {"traffic": (330,433), "flip": (280,16)}.get(chapter,(12,433))
    grain = original.crop((gx,gy,gx+100,gy+64))
    grain = ImageChops.subtract(grain,grain.filter(ImageFilter.GaussianBlur(2.2)),offset=128)
    strip = Image.new("RGB",(200,128))
    strip.paste(grain,(0,0))
    strip.paste(ImageOps.mirror(grain),(100,0))
    strip.paste(ImageOps.flip(strip.crop((0,0,200,64))),(0,64))
    tall = Image.new("RGB",(width,height*2))
    mask = Image.new("L",tall.size)
    blur = clean.filter(ImageFilter.GaussianBlur(5))
    for x in range(width):
        center = round(height*(quiet[0]+(quiet[1]-quiet[0])*x/(width-1)))
        a,b = center-38,center+38
        tall.paste(clean.crop((x,0,x+1,a)),(x,0))
        tall.paste(blur.crop((x,a,x+1,b)).resize((1,b-a+height),Image.Resampling.BICUBIC),(x,a))
        tall.paste(clean.crop((x,b,x+1,height)),(x,b+height))
        ImageDraw.Draw(mask).line((x,a,x,b+height),fill=255)
    paper = Image.new("RGB",tall.size)
    for y in range(0,tall.height,strip.height):
        for x in range(0,width,strip.width):
            paper.paste(strip,(x,y))
    tall.paste(ImageChops.add(tall,paper,offset=-128),mask=mask)
    return tall


def zen_atlas():
    """One decoded texture for the live board. Columns follow chapter order."""
    cell = 128
    atlas = Image.new("RGBA", (len(CHAPTERS)*cell, 7*cell))

    def stamp(image, column, row):
        piece = image.convert("RGBA").resize((cell-4,cell-4),Image.Resampling.LANCZOS)
        atlas.paste(piece,(column*cell+2,row*cell+2))

    for column,chapter in enumerate(CHAPTERS):
        folder = LIBRARY/"zen"/chapter
        with Image.open(folder/"blip.png") as bead:
            stamp(bead,column,0)
        with Image.open(folder/"mirror.png") as mirror:
            # Store all six as backslashes with the pivot in the middle.
            if chapter in ("glass","traffic","swivel"):
                mirror = mirror.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            # The painted holes are off the center of several source crops.
            # Register the shaft around its photographed axle before rotation.
            pivot = (.579,.49,.52,.50,.475,.492)[column]
            w,h = mirror.size
            halves = [(0,.5,0,pivot),(.5,1,pivot,1)]
            mesh = []
            for x0,x1,u0,u1 in halves:
                for y0,y1,v0,v1 in halves:
                    dest = tuple(round(v*124) for v in (x0,y0,x1,y1))
                    mesh.append((dest,(u0*w,v0*h,u0*w,v1*h,u1*w,v1*h,u1*w,v0*h)))
            registered = mirror.transform((124,124),Image.Transform.MESH,mesh,Image.Resampling.BICUBIC)
            stamp(registered,column,1)
    # The Trail study has a solid ribbon. The other five have a pigment wake.
    for column,(chapter, xy, ink) in enumerate(zip(CHAPTERS,
            [(91,202),(93,304),(92,344),(100,309),(95,305)],
            [(58,67,106),(54,91,95),(81,57,146),(91,51,37),(247,230,201)])):
        folder = LIBRARY/"zen"/chapter
        with Image.open(folder/"level.png") as panel:
            wake = pigment_wake(panel,*xy,ink)
        save(wake,folder/"wake.png")
        stamp(wake,column,3)
    # Only the upper-right quadrant is clear of the printed blade and path.
    # Reflect that original sector around the live pivot.
    with Image.open(LIBRARY/"zen/flip/level.png") as panel:
        sector = panel.crop((262,140,314,192)).convert("RGB")
        paper = (241,230,222)
        ripple = Image.new("RGBA",sector.size)
        for y in range(52):
            for x in range(52):
                radius = (x*x+(51-y)**2)**.5
                feather = max(0,min(1,(52-radius)/7,(radius-7)/2))
                alpha = max(0,(sum(paper)-sum(sector.getpixel((x,y))))/495-.018)
                ripple.putpixel((x,y),(58,67,106,round(min(1,alpha)*255*feather)))
        pivot = Image.new("RGBA",(104,104))
        pivot.paste(ripple,(52,0))
        pivot.paste(ImageOps.mirror(ripple),(0,0))
        pivot.paste(ImageOps.flip(pivot.crop((0,0,104,52))),(0,52))
        save(pivot,LIBRARY/"zen/flip/ripples.png")
        stamp(pivot,0,2)
    # Keep the four photographed bevels. Reconstruct the flat interior where
    # the example trajectory and impact were printed over the glass.
    with Image.open(LIBRARY/"zen/glass/pane.png") as pane:
        inner = pane.crop((14,17,55,53)).resize((110,133),Image.Resampling.BICUBIC)
        pane.paste(inner,(12,12))
        pane.paste(pane.crop((54,0,61,12)),(69,0))
        pane.paste(pane.crop((0,81,12,88)),(0,116))
        stamp(pane,1,2)
    for column,chapter,part in [(3,"traffic","gate-post"),(5,"trail","bit")]:
        with Image.open(LIBRARY/"zen"/chapter/(part+".png")) as image:
            stamp(image,column,2)
    # Trim transparent margins to register each painted state in its board cell.
    for i, specimen in parts("zen-botanical-pieces", range(16), 4, 4):
        visible = specimen.getchannel("A").point(lambda alpha: 255 if alpha > 48 else 0)
        # The open bamboo and rain pool need a deeper wash over the pale board.
        if i in (7, 8):
            specimen = ImageEnhance.Brightness(specimen).enhance(.76)
        stamp(specimen.crop(visible.getbbox()), i % 6, 4 + i // 6)
    save(atlas,RUNTIME/"sprites/zen-pieces.png")


def sunday_ink_atlas():
    """Pack the original comic inks. The paddle's axle is separate so a
    symmetric pair of printed faces can turn around the simulation's center."""
    library = LIBRARY / "pocket-parade"
    character = Image.open(RUNTIME / "sprites/pocket-blip.png").convert("RGBA")
    hue, sat, val = character.convert("RGB").convert("HSV").split()
    red = ImageChops.multiply(
        hue.point(lambda h: 255 if h < 20 or h > 236 else 0),
        sat.point(lambda s: 255 if s > 112 else 0))
    hue.paste(196, mask=red)
    violet = Image.merge("HSV", (hue, sat, val)).convert("RGBA")
    violet.putalpha(character.getchannel("A"))
    face = Image.open(library / "mirror.png").rotate(
        45, Image.Resampling.BICUBIC, expand=True).crop((19, 37, 62, 52))
    with Image.open(SOURCES / "pocket-parade.png") as drawing:
        hub = cutout(drawing, (1012, 697, 1031, 716))
    atlas = Image.new("RGBA", (6 * 128, 2 * 128))
    for column, piece in enumerate([character, violet, Image.open(library / "pickup.png"),
                                    Image.open(library / "exit.png"), face, hub]):
        # Each cell has a two-pixel gutter. The renderer supplies the aspect
        # ratio of the paddle face and draws round pieces at equal dimensions.
        atlas.paste(piece.resize((124, 124), Image.Resampling.LANCZOS), (128 * column + 2, 2))
    for column, (_, cell) in enumerate(parts("pocket-expansion-hardware", EXPANSION_CHAPTERS, 3, 2)):
        # Ignore nearly transparent fringe when finding the printed silhouette.
        bounds = cell.getchannel("A").point(lambda a: 255 if a >= 96 else 0).getbbox()
        piece = cell.crop(bounds).resize((124, 124), Image.Resampling.LANCZOS)
        atlas.paste(piece, (128 * column + 2, 130))
    save(atlas, RUNTIME / "sprites/sunday-ink-pieces.png")


EXPANSION_CHAPTERS = ("masonry", "fault_lines", "switchboard", "freight", "furnace", "clockwork")


# Insets in pixels of the original 887 x 1774 industrial prints.
SUNDAY_PRINT_INSETS = {
    "masonry": 18, "fault_lines": 5, "switchboard": 12,
    "freight": 5, "furnace": 17, "clockwork": 12,
}


def timed_book_plates():
    timed_portraits_and_pieces()
    # Sunday Ink vignettes retain the rectangular comic panels. Zen uses
    # isolated specimens, so the chapter paper shows through around each clock.
    rows = [
        ("stones", 5, 180, 1165),
        ("terrace", 185, 365, 1310),
        ("pond", 370, 543, 1306),
        ("channels", 548, 712, 1240),
        ("crossing", 717, 863, 1142),
        ("daybreak", 868, 1018, 1272),
    ]
    with Image.open(ART / "review" / "timed-books.png") as comic, \
         Image.open(SOURCES / "timed" / "zen-emblems.png") as emblems:
        for index, (chapter, top, bottom, focus) in enumerate(rows):
            half = bottom - top
            panel = comic.crop((focus - half, top, focus + half, bottom))
            save(panel, RUNTIME / "sprites" / f"pocket-timed-{chapter}-detail.webp")
            left = index % 3 * 512
            top, bottom = (0, 472) if index < 3 else (472, 1024)
            emblem = emblems.crop((left, top, left + 512, bottom))
            alpha = emblem.getchannel("A").point(lambda n: n if n > 16 else 0)
            emblem.putalpha(alpha)
            emblem = emblem.crop(alpha.getbbox())
            emblem.thumbnail((250, 250), Image.Resampling.LANCZOS)
            save(ImageOps.expand(emblem, border=3), RUNTIME / "sprites" / f"zen-timed-{chapter}-detail.webp")


def timed_piece(cell, paper_matte, glass):
    if paper_matte:
        # Remove the exterior white backing while keeping white material inside
        # the silhouette. A padded border connects all four sides for flood fill.
        red, green, blue = cell.convert("RGB").split()
        minimum = ImageChops.darker(ImageChops.darker(red, green), blue)
        outline = minimum.point(lambda n: 255 if n < 203 else 0)
        padded = ImageOps.expand(outline, border=1, fill=0)
        ImageDraw.floodfill(padded, (0, 0), 128)
        alpha = padded.crop((1, 1, cell.width + 1, cell.height + 1))
        cell.putalpha(alpha.point(lambda n: 0 if n == 128 else 255))
    bounds = cell.getchannel("A").point(lambda n: 255 if n > 96 else 0).getbbox()
    if bounds is None:
        raise ValueError("Missing timed game piece")
    cell = cell.crop(bounds)
    if glass:
        # Let the surface under the glass show through its pale center.
        transparency = cell.convert("L").point(lambda n: max(60, 255 - max(0, n - 116) * 2))
        cell.putalpha(ImageChops.multiply(cell.getchannel("A"), transparency))
    return cell


def timed_portraits_and_pieces():
    chapters = ("stones", "terrace", "pond", "channels", "crossing", "daybreak")
    # Vertical and horizontal gutters measured on the four source sprite sheets.
    trims = {
        ("zen", "a"): ([0, 251, 598, 825, 1108, 1348, 1674, 1914], [0, 284, 560, 822]),
        ("zen", "b"): ([0, 258, 609, 850, 1139, 1376, 1690, 1914], [0, 285, 554, 822]),
        ("pocket", "a"): ([0, 262, 558, 818, 1091, 1352, 1662, 1893], [0, 281, 558, 831]),
        ("pocket", "b"): ([0, 257, 569, 819, 1115, 1368, 1684, 1915], [0, 279, 550, 821]),
    }
    for (edition, batch), (xs, ys) in trims.items():
        with Image.open(SOURCES / "timed" / f"{edition}-plates-{batch}.png") as plates, \
             Image.open(SOURCES / "timed" / f"{edition}-pieces-{batch}.png") as pieces:
            for row in range(3):
                chapter = chapters[row + (3 if batch == "b" else 0)]
                name = f"{edition}-timed-{chapter}"
                width, height = plates.size
                save(plates.crop((row * width // 3, 0, (row + 1) * width // 3, height)),
                     RUNTIME / "backdrops" / f"{name}.webp")
                strip = Image.new("RGBA", (7 * 160, 160))
                for col, (left, right) in enumerate(zip(xs, xs[1:])):
                    cell = pieces.crop((left, ys[row], right, ys[row + 1]))
                    cell = timed_piece(cell, (edition, batch) in {("zen", "b"), ("pocket", "a")}, col == 6)
                    # The renderer sets the physical width and height of each part.
                    strip.paste(cell.resize((156, 156), Image.Resampling.LANCZOS), (col * 160 + 2, 2))
                save(strip, RUNTIME / "sprites" / f"{name}-pieces.webp")


def zen_course_pieces(source, destination):
    """Give the painted pieces an ink contour that survives board-size rendering."""
    with Image.open(source) as atlas:
        packed = Image.new("RGBA", atlas.size)
        for y in range(0, atlas.height, 128):
            for x in range(0, atlas.width, 128):
                cell = atlas.crop((x, y, x + 128, y + 128))
                alpha = cell.getchannel("A")
                pigment = cell.convert("RGB").point(lambda n: (n - 156) * 1.42 + 138)
                pigment.putalpha(alpha)
                # Expand only the solid silhouette, so faint paint outside it
                # never turns into a dark box around the piece.
                contour = alpha.point(lambda a: max(0, (a - 80) * 2))
                contour = contour.filter(ImageFilter.MaxFilter(7))
                ink = Image.new("RGBA", cell.size, (26, 24, 40))
                ink.putalpha(contour)
                ink.alpha_composite(pigment)
                packed.paste(ink, (x, y))
        save(packed, destination, lossless=True)


def insane_book_art():
    """Use the reviewed portraits and the eight-cell, transparent piece sheets."""
    sources = SOURCES / "insane"
    for number, cell in parts("insane/zen-emblems", range(1, 7), 3, 2):
        cell.thumbnail((256, 256), Image.Resampling.LANCZOS)
        # Remove near-invisible matte speckles in the atlas gutters.
        cell.putalpha(cell.getchannel("A").point(lambda a: a if a > 4 else 0))
        save(cell, RUNTIME / "sprites" / f"zen-insane-{number}-detail.webp", lossless=True)
    zen = sources / "astronomy-and-quanta-v2"
    ink = sources / "particle-experiments"
    for number in range(1, 7):
        for style, folder, tag in (
            ("zen", zen, "zen"),
            ("pocket", ink / "revised-opening" if number <= 3 else ink, "sunday-ink"),
        ):
            portrait, = folder.glob(f"{number:02}-{tag}-*.png")
            atlas, = (LIBRARY / "insane" / "elements").glob(f"{number:02}-{style}-*.webp")
            name = f"{style}-insane-{number}"
            with Image.open(portrait) as image:
                plate = image.convert("RGB")
                plate.thumbnail((640, 1280), Image.Resampling.LANCZOS)
                save(plate, RUNTIME / "backdrops" / f"{name}.webp")
                if style == "pocket":
                    top = (0.08, 0.02, 0.01, 0.06, 0.39, 0.18)
                    detail = ImageOps.fit(plate, (256, 256), Image.Resampling.LANCZOS,
                                          centering=(0.5, top[number - 1]))
                    save(detail, RUNTIME / "sprites" / f"{name}-detail.webp")
            pieces = RUNTIME / "sprites" / f"{name}-pieces.webp"
            if style == "zen":
                zen_course_pieces(atlas, pieces)
            else:
                shutil.copyfile(atlas, pieces)


def expansion_plates():
    """Pack each portrait, Sunday Ink vignette and transparent Zen emblem."""
    for style in ("pocket", "zen"):
        for chapter in EXPANSION_CHAPTERS:
            name = f"{style}-{chapter}"
            with Image.open(SOURCES / "expansion" / (name + ".png")) as source:
                plate = source.convert("RGB")
                if style == "pocket":
                    if chapter == "masonry":
                        with Image.open(SOURCES / "pocket-masonry-corners.png") as corners:
                            plate.paste(corners, (0, 0), corners.getchannel("A"))
                    plate = ImageOps.crop(plate, SUNDAY_PRINT_INSETS[chapter])
                plate.thumbnail((640, 1280), Image.Resampling.LANCZOS)
                save(plate, RUNTIME / "backdrops" / (name + ".webp"))

    for chapter, cell in parts("pocket-expansion-emblems", EXPANSION_CHAPTERS, 3, 2):
        cell.thumbnail((320, 320), Image.Resampling.LANCZOS)
        save(cell, RUNTIME / "sprites" / f"pocket-{chapter}-detail.webp")

    for chapter, cell in parts("zen-expansion-emblems", EXPANSION_CHAPTERS, 3, 2):
        # Clear the atlas's faint background wash, retaining soft painted edges.
        alpha = cell.getchannel("A").point(lambda a: max(0, (a - 64) * 255 / 191))
        cell.putalpha(alpha)
        emblem = cell.crop(alpha.getbbox())
        emblem.thumbnail((256, 256), Image.Resampling.LANCZOS)
        save(emblem, RUNTIME / "sprites" / f"zen-{chapter}-detail.webp")


def gallery():
    # A static index can be opened directly from a checkout, including offline.
    html = ["""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>Beam Blips art library</title>
<style>body{max-width:1100px;margin:auto;padding:24px;background:#f5f0e7;color:#302b32;font:16px system-ui}
h1,h2{font-family:Georgia,serif}section{display:flex;flex-wrap:wrap;gap:12px}a{color:inherit}
figure{width:142px;margin:0}img{background:#cbc8c0;width:142px;height:96px;object-fit:contain}
figcaption{overflow-wrap:anywhere}h2{margin-top:36px}</style><h1>Beam Blips art library</h1>"""]
    groups = [(p.name,p) for p in sorted(LIBRARY.iterdir()) if p.is_dir() and p.name != "zen"]
    groups += [("Zen · "+name,LIBRARY/"zen"/name) for name in CHAPTERS]
    groups += [("Game "+p.name,p) for p in sorted(RUNTIME.iterdir())]
    groups += [("Source sheets", SOURCES), ("Expansion paintings", SOURCES / "expansion")]
    for name,folder in groups:
        html.append("<h2>"+escape(name.replace("-"," ").title())+"</h2><section>")
        for asset in sorted(folder.iterdir()):
            if asset.suffix not in (".webp",".png",".svg"): continue
            url = os.path.relpath(asset,ART)
            label = escape(asset.stem.replace("-"," "))
            html.append(f'<a href="{url}"><figure><img loading="lazy" src="{url}" alt=""><figcaption>{label}</figcaption></figure></a>')
        html.append("</section>")
    html.append('<p><a href="sources/first-directions.html">Original interactive directions</a></p></html>')
    (ART/"index.html").write_text("\n".join(html),encoding="utf-8")


def main():
    for direction in ("pocket-parade", "turntable", "afterglow"):
        for name, panel in parts(direction, ["home", "level"], 2):
            save(panel, LIBRARY / direction / (name + ".png"))
    for source, names in [("glass-and-court", ["milk-glass", "night-court"]),
                          ("water-and-light", ["stillwater", "passing-light"])]:
        for name, panel in parts(source, names, 2):
            save(panel, LIBRARY / name / "level.png")
    for name, panel in parts("zen-chapters", CHAPTERS, 3, 2):
        save(panel, LIBRARY / "zen" / name / "level.png")

    # Swatches are unobstructed regions of each original, useful for new layouts.
    for direction, bounds in {
        "pocket-parade": (125,110,400,370), "turntable": (65,175,360,345),
        "afterglow": (80,120,400,420), "milk-glass": (4,825,755,1012),
        "night-court": (60,805,690,994), "stillwater": (0,815,760,1020),
        "passing-light": (20,820,730,1010)
    }.items():
        with Image.open(LIBRARY/direction/"level.png") as panel:
            save(panel.crop(bounds), LIBRARY/direction/"surface.png")

    # Source panel coordinates, measured at original resolution.
    sprites = [
        ("pocket-parade", (184,725,246,791), "blip", None),
        ("pocket-parade", (304,665,347,708), "exit", "ring"),
        ("pocket-parade", (364,666,402,707), "pickup", "diamond"),
        ("turntable", (246,691,286,736), "blip", None),
        ("turntable", (348,628,398,674), "exit", "ring"),
        ("afterglow", (258,712,297,752), "blip", None),
        ("afterglow", (316,654,357,696), "exit", "ring"),
        ("milk-glass", (126,537,178,587), "blip", None),
        ("night-court", (130,539,178,585), "blip", None),
        ("stillwater", (426,452,450,476), "blip", None),
        ("passing-light", (427,451,451,476), "blip", None),
    ]
    for direction, bounds, name, shape in sprites:
        with Image.open(LIBRARY/direction/"level.png") as panel:
            w, h = bounds[2]-bounds[0], bounds[3]-bounds[1]
            polygon = [(w/2,0),(w,h/2),(w/2,h),(0,h/2)] if shape=="diamond" else None
            sprite=cutout(panel,bounds,polygon)
            if shape=="ring":
                alpha=sprite.getchannel("A")
                ImageDraw.Draw(alpha).ellipse((w*.22,h*.22,w*.78,h*.78),fill=0)
                sprite.putalpha(alpha)
            out = RUNTIME/"sprites"/"pocket-blip.png" if (direction,name)==("pocket-parade","blip") else LIBRARY/direction/(name+".png")
            save(sprite,out)
    with Image.open(SOURCES/"pocket-parade.png") as image:
        save(image.crop((12,630,537,1125)),RUNTIME/"covers"/"pocket.webp")
        # Remove printed yellow only where it reaches the outside of the poster.
        # Enclosed areas such as the character's eyes keep their original ink.
        poster = image.crop((6,8,537,1254)).convert("RGBA")
        hue,saturation,_ = poster.convert("RGB").convert("HSV").split()
        yellow = Image.eval(hue,lambda n: 255 if 23<=n<=45 else 0)
        yellow.paste(0, mask=saturation.point(lambda n: 255 if n<65 else 0))
        padded = Image.new("L",(poster.width+2,poster.height+2),255)
        padded.paste(yellow,(1,1))
        ImageDraw.floodfill(padded,(0,0),128)
        alpha=padded.crop((1,1,poster.width+1,poster.height+1)).point(lambda v: 0 if v==128 else 255)
        poster.putalpha(alpha.filter(ImageFilter.GaussianBlur(.45)))
        save(poster,RUNTIME/"covers"/"pocket-poster.webp")
    with Image.open(SOURCES/"water-and-light.png") as image:
        save(image.crop((72,357,715,762)),RUNTIME/"covers"/"zen.webp")
    home_logos()
    extra_sprites()
    zen_atlas()
    zen_wildlife()
    sunday_ink_atlas()
    for mode in ["pocket","zen"]:
        for chapter, panel in parts(mode+"-clean-plates",CHAPTERS,3,2):
            if mode == "zen":
                # Exclude the neighboring color at the printed atlas boundaries.
                panel = panel.crop((3,3,panel.width-3,panel.height-3))
                with Image.open(LIBRARY/"zen"/chapter/"level.png") as source:
                    portrait = portrait_plate(panel,source.crop((3,3,509,509)),chapter)
                save(portrait,RUNTIME/"backdrops"/("zen-"+chapter+"-portrait.webp"))
            else:
                # Remove the ink rules separating the six Sunday Ink atlas panels.
                panel = ImageOps.crop(panel, 5)
            save(panel, RUNTIME/"backdrops"/(mode+"-"+chapter+".webp"))

    expansion_plates()
    timed_book_plates()
    insane_book_art()
    gallery()


if __name__ == "__main__":
    main()
