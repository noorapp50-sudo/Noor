# Adhan screen backgrounds

Provenance record for the generated prayer backgrounds, kept because the release
notes have to flag which images in the app are AI-generated.

All backgrounds are generated with `tools image create` (smart tier, 9:16, 2K).
Nothing here is stock photography, so there is no third-party licence to honour
and no attribution requirement. The record below exists to say plainly that the
image is synthetic and to keep the prompt that produced it.

Shared rules in every prompt:
- photorealistic photograph, real camera and lens named, natural light
- no people, no faces, no figures, no text, no letters, no watermark, no logo
- not an illustration, not a painting, not a 3D render, not stylised
- portrait vertical composition, architecture detail in the upper third,
  calm low-detail ground in the middle and lower third for the name and clock

## Asr — `assets/images/adhan/prayer_asr.png`

Prompt: empty stone courtyard arcade of an old mosque in the late afternoon, low
warm sun raking in from the right at a shallow angle, long soft shadows across
pale limestone paving, thin dust haze glowing in the light, deep shade under the
arches, muted warm palette of honey, sand and aged stone with a little cool blue
in the shade, 35mm at f/5.6, fine film grain.

Calm areas: the top third carries the architecture (arches, carved capitals,
beam ceiling, dome and minaret at the right). The middle band through the bottom
two thirds is empty shadowed paving with only soft gradients.

Layout it was built for: label at 43% of the height, name at 55%, clock at 82%,
close button at the foot.

## Style backgrounds, all shown on Asr

Five styles were shown to pick from, each with its own generated background.
Files and prompts:

- `prayer_asr.png` (style «مشربية») — the courtyard arcade prompt above.
- `prayer_midad.png` (style «مداد») — warm limestone wall, 50mm at f/2.8, low
  sun raking from the left revealing grain and seams, one soft shadow edge
  crossing diagonally, sand and pale ochre, almost no architecture.
- `prayer_sukoon.png` (style «سكون») — shadowed stone colonnade at blue hour,
  35mm at f/2.8, deep indigo shadows, one warm brass hanging lamp with a small
  amber pool on the floor, far end falling to darkness.
- `prayer_athar.png` (style «أثر») — a single slender stone minaret against an
  open sky, 85mm at f/4, sun low behind it, gold near the horizon to soft blue,
  the minaret in the upper third. SUPERSEDED: the sky read closer to sunset
  than to afternoon, wrong for a 3:23 Asr. Replaced by the generation below.
- `prayer_athar.png` (style «أثر») — v2, the one now shipped: an 85mm f/4
  frame with the minaret cropped by the right edge, the left two thirds and the
  whole middle band open mid-afternoon sky, a hazy out-of-focus Cairo rooftop
  skyline along the bottom edge with a faint pyramid silhouette. Prompt asked
  explicitly for high sun, no golden hour, no sunset orange, no pink, no dusk,
  and no text or lettering. Source original: /downloads/noor_bg_athar3.png.
- `prayer_dhil.png` (style «ظل») — empty stone courtyard, 35mm at f/5.6, long
  raking shadows from a low wall out of frame, terracotta and umber, the
  architecture only at the very top edge.

## Pending — the other four prayers per style

Only the Asr background exists for each style. Fajr, Dhuhr, Maghrib and Isha
get generated once a style is picked, so four generations are not spent on a
style that is thrown away.

### Prompts prepared for the other four

Written and ready to run the moment the Asr look is approved. Each keeps the
shared rules above and names its own hour.

Fajr: the courtyard of an old stone mosque at blue hour, before sunrise, sky a
deep cold blue with the first pale gold along the horizon, a single lit lamp
under the arcade, wet-looking pale stone, everything still and empty. Cool blue
with a thin warm edge. Calm: the whole sky and the empty paving.

Dhuhr: the same courtyard at high noon, hard overhead sun, short black shadows
under the arches, white-hot limestone, a clear deep blue sky, heat shimmer low
over the paving. Calm: the bright sky band and the flat sunlit paving.

Maghrib: the courtyard at sunset, the sky a band of orange and rose behind the
minaret, the arcade in silhouette, long warm shadows across the paving, the last
light catching the top of the columns. Calm: the sky and the shadowed paving.

Isha: the courtyard at night, a deep indigo sky with stars, the arcade lit by
warm hanging lamps, pools of light on the stone, the rest in blue shadow.
Calm: the dark sky and the unlit paving.
