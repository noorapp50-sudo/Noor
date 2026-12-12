# Mushaf page pipeline (1441H King Fahd print)

Source of truth for the page is the 1441 print:
https://huggingface.co/datasets/masterclass1997/madina/resolve/main/images/{NNN}.jpg (3200x4751)

Per page, in this order:

1. `assets/mushaf/NNN.json` — words from the quran.ws word index
   (`quran-svg-elements-hafs-kfgqpc/index/by-page/NNN.json`), one entry per
   word: k=word_key, a=ayah, b=index box, c=QPC glyph, l=line, t=uthmani.
2. Page size is one number per page: 100 * sum(index box widths) /
   sum(glyph ink widths at font size 100). One baseline per line, from the
   index box bottom minus ink bottom, median across the line.
3. Markers: position from the print's own cream disc (the medallion's filled
   oval, colour ~ (243,230,221), detected by connected components). The ayah
   of a marker is NOT taken from ordering: it is the ayah of the word
   immediately to the right of the disc in the same line, read from the index.
   The glyph comes from quran.com `code_v2` for that ayah. This cannot swap.
4. `ms` (marker scale) is set so the drawn ring measures the print's 177 px.
   Measure it, do not compute it: threshold the render, label components, take
   the component nearest the disc centre, and compare its bbox with the print's
   same measurement at the same coordinates.
5. Composite: white 3200x4751 canvas, plate render scaled by 4248/plate.height
   and pasted at (254, 259 + offset), frame on top, then the print's whole
   top and bottom bands (full width, never per-word crops).

Measured so far: page 3 offset 0, page 604 offset 43, page 118 offset 94.
Marker scale: 3 = 1.147, 604 = 1.199, 118 = 1.023. Print medallion = 177 px.

## Pages 1 and 2 (the illuminated spread)

Different geometry, still open. The frame is already extracted: the illuminated
border and the surah cartouche are kept, the white text panel is filled to
white, saved as `assets/mushaf/frames/001.webp` and `002.webp`. Page 1 fits
print_y = -80 + 7.13 * idx_y and print_x = 377 + 7.11 * idx_x with residuals
within 7 px on all 7 lines. Page 2's line bands need re-detecting (two of them
merged into one 796 px band in the first pass), so its offset and scale are not
settled yet. Medallions on these two pages are smaller: cream oval 88x59
against 119x80 on the body pages, so `ms` will come out near 0.6.

Update: page 1 now renders. The frames are saved with the text panel transparent,
so the plate goes underneath and the ornament on top. Page 1's fit is
print_y = -80 + 7.13*idx_y, print_x = 377 + 7.11*idx_x, residuals under 7 px.
The print's medallion on pages 1 and 2 is 132 px, not 177, so `ms` is per page
here too (page 1 = 1.0). Still open: two medallions on page 1 touch the words
beside them (fix by centring on the marker's own ink, as on the body pages),
and page 2's line bands need re-detecting before its offset can be fitted.
