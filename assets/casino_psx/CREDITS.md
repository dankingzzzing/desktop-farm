# Open art: PSX Casino Kit Free

PSX Casino Kit Free by heyheythere - https://heyheythere.itch.io/psx-casino-kit - CC BY 4.0

Only the 15-piece Slot Bank Sampler (free demo), v1.2.0, was used, not the separately licensed full kit. [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) applies to the two derived assets and texture in this directory; the unmodified author license is in LICENSE.txt. Source archive SHA-256: `1f1f1e2b213279b5762099a083c002dd60c829f97e4a08a347eb3f7eb5f36c22`.

We kept two published static meshes and their original atlas and authored pivots; converted GLB geometry to native offline Godot PackedScenes, shared a single external native ImageTexture, and generated mipmaps/used linear-with-mipmap filtering instead of the optional PS1 effect. Binary PackedScenes are accessed through the matching .tscn wrappers. No external code, shader, project, collision, gameplay animation, or paid assets are bundled. Units are metres. The models are visual only; map collision and lamps are owned by the casino scene.

| Native scene | Original GLB | Geometry |
| --- | --- | --- |
| `wall_panel.tscn` | `wall_casino.glb` | 2 m wide, 3 m high; wall center sits on local Z=0 |
| `wall_sconce.tscn` | `sconce_casino.glb` | Bracket at local Z=0, extends +Z; lamp sits 1.880-2.156 m from the origin on the floor |

Original model SHA-256 checksums:
- `wall_casino.glb`: `946cfb43536aef6fb17001d85c2fa154e510b2763c2c27550f6936c923395405`
- `sconce_casino.glb`: `df66edc53c5446a2e1b6a3f0ac01f6986a239503e455d420b627ebc1ebe0d3ed`
- `textures/atlas.png`: `6aa4d65a5f32eb16577a7276f5ac54934dd3617d0f296e0c82bbcc5c2825f2a5`
