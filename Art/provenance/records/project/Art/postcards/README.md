# Postcard wordmark — Vintage

Original Roampass lettering for **exported/shared postcards only**, not for the
unlettered place illustration masters, stamps, or app icon.

## Assets

- `roampass-wordmark-cream.svg` and vector PDF: cream letters `#F3E0B5`,
  ochre brush flourish `#D3833E`, intended for dark image regions.
- `roampass-wordmark-dark.svg` and vector PDF: navy letters `#0E1B33`,
  rust flourish `#B76A32`, intended for light image regions.
- `roampass-wordmark-proof.png`: visual comparison only; do not bundle.

Both SVGs and PDFs use the same transparent-background 460 × 140 vector
geometry, no live text, font dependencies, or embedded raster image. Letter
silhouettes are vectorized from the project's own commissioned Uluru postcard
reference, with cleaned contour outlines and an original tapered vector
flourish. The reference is `generated_images/exec-5e587cc1-2490-4bcb-814a-4acf82401fa7.png`;
the production place master is the separate unlettered `Art/places/wd_Q251999.png`.
The wordmark retains its brush-edged shapes rather than approximating them with
a system script font.

## Developer typography recommendation

Choose **Baskerville** for the dynamic title (confirm availability on the target iOS
runtime); use the system serif design as a fallback. No external font is bundled.
Optima is a humanist sans-serif and gives a less faithful vintage look. Begin
with a regular/semibold Baskerville uppercase title, approx. 0.12–0.18 em tracking,
scale down with measured text and keep it readable. The optional type line uses
smaller uppercase Baskerville with 0.18–0.24 em tracking. Country uses the same
serif face with approx. 0.25 em tracking, warm gold when readable, with short
decorative rules flanking it.

Reproduce the reference composition with a centered wordmark over the title,
type line, and country, but keep titles live in SwiftUI. Prefer the cream variant
on dark artwork and the navy variant on pale artwork. Allow alternate position
or gentle local contrast treatment when needed. Never modify the source
illustration when rendering the postcard. Export through system sharing at user
request; no backend or automatic sending.
