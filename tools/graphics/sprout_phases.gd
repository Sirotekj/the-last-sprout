extends SceneTree
## Cuts the four sprout growth phases out of `inspirace/Sprouts_faze.png`
## (left to right: small, medium, big, wilted) into 108×108 board cells (2× of 54 px).
##
## All phases share ONE scale factor (so the growth is visible): the factor is chosen so
## the biggest drawing (big sprout's height, wilted sprout's width) fits the cell minus
## a small margin. Drawings stand on the bottom edge and are centred horizontally.
##
## Run from the project folder:
##   godot --headless --path . --script res://tools/graphics/sprout_phases.gd
## then re-import: godot --headless --path . --import

const SOURCE := "res://inspirace/Sprouts_faze.png"
const OUT := "res://assets/graphics/characters/"
const TARGETS: Array[String] = ["sprout_1.png", "sprout_2.png", "sprout_3.png", "sprout_wilted.png"]
const CELL_2X := Vector2i(108, 108)
## Free space around the biggest drawing in the cell (2× pixels).
const MARGIN := 3
## Free space below the drawings (2× pixels).
const BOTTOM_MARGIN := 2
## Paper border around each cut, in source pixels (lets the flood fill go round the figure).
const PAD := 6

## Same ink/paper conversion as cut_draft.gd.
const INK := Color(0.09, 0.08, 0.07)
const INK_DARK := 0.42
const INK_LIGHT := 0.80
const PAPER_THRESHOLD := 0.62
## Pixels darker than this count as ink when looking for the drawings.
const DETECT_THRESHOLD := 0.5
## Columns without ink this wide separate two drawings.
const MIN_GAP := 20


func _init() -> void:
	var src := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	src.convert(Image.FORMAT_RGBA8)
	var rects := _find_drawings(src)
	if rects.size() != TARGETS.size():
		push_error("sprout_phases: expected %d drawings, found %d: %s" % [TARGETS.size(), rects.size(), rects])
		quit(1)
		return

	var biggest := 0
	for r in rects:
		biggest = maxi(biggest, maxi(r.size.x, r.size.y))
	var factor := float(CELL_2X.x - 2 * MARGIN) / biggest
	print("scale factor ", factor, " (biggest side ", biggest, " px)")

	for i in rects.size():
		var r: Rect2i = rects[i]
		print(TARGETS[i], ": source rect ", r)
		var padded := Rect2i(r.position - Vector2i(PAD, PAD), r.size + Vector2i(PAD, PAD) * 2)
		var fig := _figure(src, padded)
		fig = fig.get_region(Rect2i(Vector2i(PAD, PAD), r.size))
		fig.resize(maxi(1, roundi(r.size.x * factor)), maxi(1, roundi(r.size.y * factor)),
			Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create_empty(CELL_2X.x, CELL_2X.y, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(INK, 0.0))
		var offset := Vector2i((CELL_2X.x - fig.get_width()) / 2,
			CELL_2X.y - BOTTOM_MARGIN - fig.get_height())
		canvas.blit_rect(fig, Rect2i(Vector2i.ZERO, fig.get_size()), offset)
		var path := ProjectSettings.globalize_path(OUT + TARGETS[i])
		canvas.save_png(path)
		print("saved ", path, " size ", fig.get_size(), " at ", offset)
	quit()


## Finds the bounding boxes of the drawings, left to right, separated by empty columns.
func _find_drawings(img: Image) -> Array[Rect2i]:
	var w := img.get_width()
	var h := img.get_height()
	var col_ink := PackedInt32Array()
	col_ink.resize(w)
	for x in w:
		for y in h:
			if img.get_pixel(x, y).get_luminance() < DETECT_THRESHOLD:
				col_ink[x] += 1
	var rects: Array[Rect2i] = []
	var start := -1
	var last := -1
	for x in w + MIN_GAP:
		var has_ink := x < w and col_ink[x] > 1
		if has_ink:
			if start < 0:
				start = x
			last = x
		elif start >= 0 and x - last >= MIN_GAP:
			if last - start > 20:
				rects.append(_rows(img, start, last))
			start = -1
	return rects


func _rows(img: Image, x0: int, x1: int) -> Rect2i:
	var top := img.get_height()
	var bottom := -1
	for y in img.get_height():
		var count := 0
		for x in range(x0, x1 + 1):
			if img.get_pixel(x, y).get_luminance() < DETECT_THRESHOLD:
				count += 1
		if count > 1:
			top = mini(top, y)
			bottom = y
	return Rect2i(x0, top, x1 - x0 + 1, bottom - top + 1)


## Paper connected to the border becomes transparent (soft ink edge), paper enclosed by
## the outline stays opaque. Same rule as `_figure` in cut_draft.gd.
func _figure(src: Image, rect: Rect2i) -> Image:
	var img := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var clipped := rect.intersection(Rect2i(Vector2i.ZERO, src.get_size()))
	img.blit_rect(src, clipped, clipped.position - rect.position)
	var w := img.get_width()
	var h := img.get_height()
	var outside := PackedByteArray()
	outside.resize(w * h)
	var queue := PackedInt32Array()
	for x in w:
		queue.append(x)
		queue.append((h - 1) * w + x)
	for y in h:
		queue.append(y * w)
		queue.append(y * w + w - 1)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		if outside[i] == 1:
			continue
		var x := i % w
		var y := i / w
		if img.get_pixel(x, y).get_luminance() < PAPER_THRESHOLD:
			continue
		outside[i] = 1
		if x > 0: queue.append(i - 1)
		if x < w - 1: queue.append(i + 1)
		if y > 0: queue.append(i - w)
		if y < h - 1: queue.append(i + w)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var near_outside := outside[y * w + x] == 1 \
				or (x > 0 and outside[y * w + x - 1] == 1) \
				or (x < w - 1 and outside[y * w + x + 1] == 1) \
				or (y > 0 and outside[(y - 1) * w + x] == 1) \
				or (y < h - 1 and outside[(y + 1) * w + x] == 1)
			if near_outside:
				var alpha := 1.0 - smoothstep(INK_DARK, INK_LIGHT, c.get_luminance())
				img.set_pixel(x, y, Color(INK, alpha))
			else:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	return img
