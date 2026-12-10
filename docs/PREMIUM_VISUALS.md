# Premium visual rebuild 0.5.0

Actual user-approved generated reference images are the source of the 24 WebP assets in assets/premium. The hero is a full-resolution crop of the original home concept. Individual room illustrations, controls, stars, medal, daily challenge art and frame textures are extracted; the blank green pill is reassembled to remove baked Arabic labels. Text remains live in all five languages. No full-screen fake gameplay image or baked touch hotspots: native buttons handle input.

The inventory thumbnail generator renders the actual 3D mesh for each of the 17 playable object types. The game continues to use the original Board class and 12 level definitions. A continuous 3D drag preview follows the pointer while the valid/invalid cell marker remains snapped, and the object settles into the chosen slot.

Stage-specific CC0 surface downloads use the Poly Haven build-time API with a unique user agent, hash checks and documented fallback. Sources: https://polyhaven.com/our-api and https://polyhaven.com/license. Kenney and motion licenses remain in the project. All runtime data is local, no music, target 60 FPS; physical Android measurement still required. No arbitrary APK padding. The workflow prints actual APK size and whether the requested 100 MB target was met.
