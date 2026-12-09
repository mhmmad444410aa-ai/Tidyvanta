# Third-party assets — 0.2.0
- Kenney Furniture Kit, CC0 1.0: https://kenney.nl/assets/furniture-kit
- Kenney Food Kit, CC0 1.0: https://kenney.nl/assets/food-kit
- License: https://creativecommons.org/publicdomain/zero/1.0/
- tools/import_kenney.py downloads unchanged CC0 archives from the public WaviestSun/atelier-packs release packs-2 (published SHA-256 checked before extraction), selects only allowlisted objects, preserves GLTF dependencies, and writes exact archive and model SHA-256 provenance.
- Mirror documentation: https://github.com/WaviestSun/atelier-packs . Original source and license remain Kenney.
- CI verifies the actual imported meshes. Missing matches use original procedural geometry; exact external coverage is in data/model_provenance.json in build evidence.
- No music. Original UI, procedural fallback meshes and synthetic placement sound.
