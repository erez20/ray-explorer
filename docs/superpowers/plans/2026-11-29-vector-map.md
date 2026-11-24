# Upright vector map labels

Goal: Replace raster tiles with no-key OSM vector tiles and free MapLibre.
Keep sensor/cubit architecture, beam, pan/pinch, and 10-NM recenter behavior.

1. Bundle CC0 Shortbread style, viewport-align labels, identify native requests,
   retain native HTTP cache, keep OSM attribution, no bulk/offline downloads.
2. Replace map canvas/controller and project beam origin through native API.
   Heading sets geographic camera bearing; user gestures preserve zoom.
3. Port the 10-NM solver for 512-pixel MapLibre world size and migrate tests.
4. Generate DI, remove raster dependency, test/analysis, Android runtime visual
   checks, native build checks and README update.

Use maplibre_gl (Android/iOS), iOS15.5+ / Android24+. No account/card or API key.
Provider URL remains configurable through composition-root module/style asset.
