# Hannahs Lichtwald image prompt tracker

Manual image-generation checklist for the Lichtwald visual package.

## How to use this file

Each asset has two independent checkboxes:

- **Generated**: the image exists locally and has passed a basic visual check.
- **Integrated**: the image has been copied into the game and its package/catalog reference is updated.

When an asset is ready:

1. Change `Generated` from `[ ]` to `[x]`.
2. Record the generated file path in the table.
3. Check that the image has the requested dimensions and contains no text, watermark, or UI.
4. Copy it into the game asset folder.
5. Update the matching `imagePath` in `game/content/active/assets.json`.
6. Change `Integrated` to `[x]`.
7. Run the focused Godot story/export checks.

## Shared generation rules

- Attach `inspiration-hannah.png` as a reference image in every generation call.
- Use the exact same Hannah and young unicorn reference in every scene containing them.
- Do not generate text, letters, numbers, logos, UI frames, borders, or watermarks.
- Keep Hannah's character lock unchanged: tousled golden-blonde ponytail, purple hoodie with golden star patch, dark blue jeans, pink-and-white striped socks.
- Keep the unicorn's character lock unchanged: a cute young unicorn with a warm ivory coat, soft lavender mane and tail, one small golden spiral horn, expressive golden-brown eyes, four rounded hooves, and gentle pony proportions. No wings, scales, claws, or additional horns.
- Generate and approve the unicorn identity master and turnaround sheet in the cast workflow before using it as a scene reference. Do not copy a different companion from older inspiration art.
- Use the warm twilight 3D storybook style: deep indigo-violet sky, golden rim light, glowing stardust, fireflies, purple wildflowers, moss, and soft cinematic depth of field.
- Prefer PNG output.

## Status overview

| Priority | Total | Generated | Integrated |
|---|---:|---:|---:|
| P0 story-stage scenes | 10 | 1 | 0 |
| P1 action icons | 4 | 0 | 0 |
| P1 resource icons | 6 | 0 | 0 |
| P2 optional expansion | 3 | 0 | 0 |
| **Total** | **23** | **1** | **0** |

## P0 — Story-stage scenes

These are the most important images for the central story panel. Generate at **1600 × 900 px**, 16:9 landscape.

| Done | Asset ID | Filename | Used by | Generated file | Integrated |
|---|---|---|---|---|---|
| [ ] | `illus_spielplatz_broken` | `illus_spielplatz_broken.png` | Opening, weak outcome | - | [ ] |
| [ ] | `illus_hannah_listening` | `illus_hannah_listening.png` | Listening scene | — | [ ] |
| [ ] | `illus_juan_edge` | `illus_juan_edge.png` | Juan's wish | — | [ ] |
| [ ] | `illus_lina_wishing` | `illus_lina_wishing.png` | Lina's wish | — | [ ] |
| [ ] | `illus_tobi_wishing` | `illus_tobi_wishing.png` | Tobi's wish | — | [ ] |
| [ ] | `illus_oma_linde_wishing` | `illus_oma_linde_wishing.png` | Oma Linde's wish | — | [ ] |
| [ ] | `illus_hannah_moderating` | `illus_hannah_moderating.png` | Decision scenes | — | [ ] |
| [ ] | `illus_joy_barrier_free` | `illus_joy_barrier_free.png` | Good outcome | — | [ ] |
| [ ] | `illus_shadow_whisper` | `illus_shadow_whisper.png` | Middle/shadow outcome | — | [ ] |
| [ ] | `illus_licht_rat` | `illus_licht_rat.png` | Licht-Rat ending | — | [ ] |

**Current candidate:** The supplied `Magisches Waldspielplatz-Abenteuer.png` matches the opening-scene brief and is recorded as generated. Before integration, save or copy it as `game/assets/image/missions/spielplatz_01_start.png` (or a new `illus_spielplatz_broken.png` path), verify the final export is 1600 × 900 or another intentional 16:9 size, and update the `imagePath` for `illus_spielplatz_broken` in `game/content/active/assets.json`.

### `illus_spielplatz_broken`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the exact painterly art style, warm golden rim-lighting, deep twilight indigo-violet sky, glowing stardust, and soft cinematic depth of field of the reference image. Show a magical forest playground in a wide establishing view: a gently broken wooden slide leaning to one side, a crooked swing hanging from an old oak branch, a cracked little ball field, scattered mossy stones, purple wildflowers, red-and-white toadstools, and soft golden fireflies. Hannah stands in the foreground holding a small warm light in both hands, looking thoughtfully at the damaged playground. The young unicorn rests beside her, concerned but hopeful. The mood is gentle and inviting, never frightening: this is a place that needs care, not a dangerous ruin. Leave clear visual space around the characters and playground structures for a wide game composition. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_hannah_listening`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration in the reference's warm painterly twilight style, with golden lantern light, deep indigo-violet forest shadows, glowing fireflies, purple wildflowers, and gentle cinematic depth of field. Hannah kneels at the center of the broken forest playground and listens carefully to a small circle of friends. Include Juan in his wheelchair, Lina with energetic expressive body language, Tobi holding a small soccer ball, and Oma Linde with a calm welcoming smile. The young unicorn rests near Hannah and watches the group. Everyone should feel included and safe, with open body language and warm facial expressions. The playground remains visible in the background, but the emotional focus is the listening circle. Compose as a wide horizontal story scene with enough breathing room around the group. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_juan_edge`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration with the exact reference style: warm golden rim-lighting, deep twilight indigo-violet sky, painterly 3D surfaces, soft magical fireflies, purple wildflowers, and gentle cinematic depth of field. Show Juan, a shy young boy in a modern wheelchair, at the edge of the broken playground. He looks toward a raised wooden path and a swing that he cannot yet reach. Hannah stands nearby at his eye level, listening with kindness rather than speaking over him. The young unicorn rests beside the wheelchair and offers a small friendly glow. Juan should appear hopeful and dignified, never sad as a stereotype. Show the accessibility problem clearly through the environment: uneven ground, a broken path, and a barrier between Juan and the playground. Child-friendly, warm, inclusive, emotionally clear. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_lina_wishing`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration in the reference's warm twilight style, with golden lantern highlights, a deep indigo-violet forest background, glowing fireflies, purple wildflowers, and soft painterly depth of field. Show Lina standing excitedly beside the broken playground, explaining her idea with bright expressive gestures and a joyful smile. She points toward a colorful climbing and sliding area that could be rebuilt. Hannah listens attentively in the background, while the young unicorn watches Lina with curiosity. Lina should look energetic and enthusiastic, not aggressive or chaotic. Include tactile details such as mossy wood, tiny stars, warm light particles, and a few red-spotted toadstools. Compose the image as a wide story scene with Lina clearly readable as the main subject. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_tobi_wishing`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference's painterly 3D storybook style, warm golden rim-lighting, deep twilight indigo-violet sky, glowing stardust, fireflies, purple wildflowers, and soft cinematic depth of field. Show Tobi standing on a mossy patch holding a worn soccer ball, enthusiastically describing a small safe football area he would like to build in the playground. Hannah and the other children listen in the background. The young unicorn playfully nudges the soccer ball with one rounded hoof. Tobi should look impatient but friendly, full of energy and imagination. Include the broken playground structures behind him so his wish is connected to the shared rebuilding project. Wide horizontal composition, clear silhouette, warm child-safe mood. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_oma_linde_wishing`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference: warm golden lantern light, deep twilight indigo-violet forest, painterly 3D textures, soft magical fireflies, purple wildflowers, and gentle cinematic depth of field. Show Oma Linde sitting beneath an old linden tree beside the damaged playground, calmly sharing her idea for a quiet resting corner with a low bench, soft moss, flowers, and a little lantern. Hannah sits nearby and listens respectfully. The young unicorn rests beside Oma Linde's feet. Oma Linde should look wise, kind, and encouraging, with a gentle smile. The image should communicate that quiet spaces are valuable and welcoming. Wide storybook composition with warm light around the group. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_hannah_moderating`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration in the reference's painterly twilight style, with a deep indigo-violet sky, golden firefly light, soft cinematic depth of field, purple wildflowers, moss, and red-spotted toadstools. Show Hannah standing calmly in the center of the group at the broken playground, holding both hands open while helping everyone compare their ideas. Around her are Juan in his wheelchair, Lina, Tobi with his soccer ball, and Oma Linde. The children are listening to one another rather than arguing. The young unicorn stands beside the group, casting a small friendly golden glow. The mood is thoughtful, collaborative, and hopeful. Create a strong central composition with Hannah as the visual anchor and room around the group. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_joy_barrier_free`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference's warm painterly twilight style, with rich golden light, deep indigo-violet sky, glowing stardust, fireflies, purple flowers, and soft cinematic depth of field. Show the completed barrier-free forest playground glowing with gentle golden magic. Juan happily rides along a smooth accessible wooden path toward a roll-in swing, smiling with confidence. Hannah cheers nearby, Lina and Tobi celebrate together, Oma Linde applauds warmly, and the young unicorn trots beside them leaving a trail of golden sparkles. Include ramps, a wide path, a safe swing, mossy wood, flowers, lanterns, and welcoming open space. The emotion is shared joy and belonging, not competition. Wide celebratory composition suitable as a story ending scene. No text, no letters, no numbers, no UI, no border, no watermark.

### `illus_shadow_whisper`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference's painterly twilight style, with warm golden rim-lighting, deep indigo-violet atmosphere, soft fireflies, purple flowers, and gentle cinematic depth of field. Show a soft grey-blue mist forming a friendly, non-threatening shadow shape beside Hannah at the half-rebuilt playground. The shadow has a subtle symbolic pocket-watch shape inside the mist, suggesting hurry and impatience, but it must not look scary, monstrous, violent, or evil. Hannah stands calmly with her small golden light held in front of her. The young unicorn stays close to her and glows protectively. The background contains unfinished playground pieces and scattered building materials. The image should communicate pressure and rushing while remaining safe for young children. No horror, no sharp teeth, no weapons, no text, no letters, no numbers, no UI, no border, no watermark.

### `illus_licht_rat`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference's warm painterly twilight style, with a deep indigo-violet sky, a large warm circle of golden light, glowing fireflies, purple wildflowers, and soft cinematic depth of field. Show Hannah, Juan, Lina, Tobi, and Oma Linde sitting together in a welcoming circle beneath a large linden tree. In the center is a small glowing lantern and a circle of golden light symbolizing the newly founded Licht-Rat. The young unicorn rests beside Hannah and looks proudly at the group. The repaired playground is softly visible in the background, with ramps, flowers, lanterns, and friendly shared spaces. The mood is peaceful, democratic, hopeful, and celebratory. Wide ending composition with the circle as the emotional focus. No text, no letters, no numbers, no UI, no border, no watermark.

## P1 — Action icons

Generate at **768 × 768 px**, square 1:1.

| Done | Asset ID | Filename | Meaning | Integrated |
|---|---|---|---|---|
| [ ] | `icon_explore` | `action_explore_book.png` | Explore | [ ] |
| [ ] | `icon_forage` | `action_forage_toadstool.png` | Forage | [ ] |
| [ ] | `icon_gather` | `action_gather_stones.png` | Gather | [ ] |
| [ ] | `icon_build` | `action_build_castle.png` | Build | [ ] |

### `icon_explore`

> 3D children's storybook game icon matching the exact painterly texture, warm golden lantern rim-lighting, deep twilight indigo-violet background, soft firefly bokeh, and tactile materials of `inspiration-hannah.png`. Centered object: an open leather-bound magic storybook resting on lush green moss, with purple wildflowers around it. The pages emit warm golden light and release a gentle spiral of glowing stars and stardust into the air. Make the book silhouette instantly readable at small size. Use a rich indigo background with a soft golden halo behind the object. Square 1:1 composition, child-friendly, no characters, no text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_forage`

> 3D children's storybook game icon matching the exact painterly texture, warm golden lantern rim-lighting, deep twilight indigo-violet background, soft magical firefly bokeh, and tactile shading of `inspiration-hannah.png`. Centered object: one cheerful plump red-and-white spotted fairy mushroom beside two crossed gnarled oak twigs, a golden acorn, and fresh green leaves on a small mossy patch. Add tiny glowing dust particles around the mushroom. Keep the silhouette simple and readable as a resource-gathering action. Square 1:1 composition, child-friendly, no characters, no text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_gather`

> 3D children's storybook game icon matching the exact painterly texture, warm golden lantern rim-lighting, deep twilight indigo-violet background, gentle firefly bokeh, and rich tactile shading of `inspiration-hannah.png`. Centered object: a small collection of smooth twilight river stones covered with bright green velvet moss, tiny purple wildflowers, and a few glowing blue and crimson forest berries with dewy leaves. Add restrained golden stardust sparkles. The arrangement should feel like a precious collection gathered from the Lichtwald, not a pile of generic rocks. Square 1:1 composition, child-friendly, no characters, no text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_build`

> 3D children's storybook game icon matching the exact painterly texture, warm golden lantern rim-lighting, deep twilight indigo-violet background, soft firefly bokeh, and tactile storybook shading of `inspiration-hannah.png`. Centered object: a small miniature fairy-tale twilight castle with warm glowing golden windows, rounded towers, a friendly open gate, and a bright shining star perched atop its highest spire. Place it on a mossy stone base with a few purple flowers. The castle should symbolize building and community, not royalty or conquest. Square 1:1 composition, child-friendly, no characters, no text, no letters, no numbers, no UI frame, no border, no watermark.

## P1 — Resource icons

Generate at **512 × 512 px**, square 1:1.

| Done | Asset ID | Filename | Current package reference | Integrated |
|---|---|---|---|---|
| [ ] | `resource_wood` | `resource_wood_twigs.png` | New catalog entry | [ ] |
| [ ] | `resource_stone` | `resource_mossy_stone.png` | New catalog entry | [ ] |
| [ ] | `resource_toadstool` | `resource_toadstool.png` | New catalog entry | [ ] |
| [ ] | `icon_lichttropfen` | `resource_lichttropfen.png` | `assets.json` | [ ] |
| [ ] | `icon_mut_sterne` | `resource_mut_sterne.png` | `assets.json` | [ ] |
| [ ] | `icon_freundschaft` | `resource_freundschaft.png` | `assets.json` | [ ] |

### `resource_wood`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden lantern rim-lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show a centered bundle of two small gnarled oak twigs tied loosely with soft natural twine, with one fresh green leaf and one golden acorn attached. Use a clean, readable silhouette, warm highlights, rounded child-friendly forms, and a subtle golden glow around the object. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `resource_stone`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden rim-lighting, deep twilight indigo-violet background, and soft magical glow of `inspiration-hannah.png`. Show one round, smooth twilight river pebble covered with a cushion of lush green moss and one tiny purple wildflower blossom. The stone should have a friendly tactile shape and a clear silhouette at small size. Add restrained golden firefly particles around it. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `resource_toadstool`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden rim-lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show a single cute red-and-white spotted toadstool with a creamy stem, softly rounded cap, and warm golden rim-light. Add a small patch of moss below it, but keep the mushroom as the clear central silhouette. Child-friendly, magical, clean, and easy to recognize at a small size. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_lichttropfen`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden lantern lighting, deep twilight indigo-violet background, and soft magical firefly glow of `inspiration-hannah.png`. Show one radiant golden light drop shaped like a small rounded teardrop, surrounded by a delicate spiral of warm stardust and tiny glowing fireflies. It should look like a resource of kindness and creative energy, not like water, poison, or a sharp crystal. Use a bright golden center, soft amber halo, and a clear silhouette at small size. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_mut_sterne`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden and silver rim-lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show three small radiant five-pointed stars grouped together, with one larger warm golden star in the center and two smaller silver-gold stars beside it. Add a subtle swirl of stardust to suggest courage growing over time. Keep the silhouettes rounded and friendly, never metallic or weapon-like. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `icon_freundschaft`

> 3D children's storybook resource icon matching the exact painterly texture, warm pink-gold lantern lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show three small glowing friendship sparks forming a loose circle around a warm pink-gold center. Each spark should resemble a tiny rounded light mote rather than a sharp star. Add a gentle golden-pink halo and a few soft stardust particles. The icon should communicate connection, trust, and shared joy. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

## P2 — Optional expansion assets

These are not required for the first polished Spielplatz release.

| Done | Asset ID | Filename | Size | Integrated |
|---|---|---|---|---|
| [ ] | `resource_forest_berries` | `resource_forest_berries.png` | 512 × 512 | [ ] |
| [ ] | `resource_lantern_spark` | `resource_lantern_spark.png` | 512 × 512 | [ ] |
| [ ] | `illus_encounter_schatten` | `illus_encounter_schatten.png` | 1600 × 900 | [ ] |

### `resource_forest_berries`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden lantern lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show a small cluster of plump glowing blue and crimson forest berries with two dewy green leaves, resting together as a readable compact silhouette. Add tiny golden sparkles, gentle highlights, and a small mossy base. Square 1:1 composition, child-friendly, no text, no letters, no numbers, no UI frame, no border, no watermark.

### `resource_lantern_spark`

> 3D children's storybook resource icon matching the exact painterly texture, warm golden lantern lighting, deep twilight indigo-violet background, and soft firefly glow of `inspiration-hannah.png`. Show a tiny ornate brass fairy lantern with a rounded friendly shape and warm golden candlelight glowing inside. Add a small halo and a few floating firefly particles. The lantern should feel handmade, safe, and magical, with no sharp edges or scary details. Square 1:1 composition. No text, no letters, no numbers, no UI frame, no border, no watermark.

### `illus_encounter_schatten`

> Use the exact same young girl from `inspiration-hannah.png` and the exact same young unicorn from the approved unicorn turnaround sheet. 3D children's storybook illustration matching the reference's warm painterly twilight style, deep indigo-violet sky, warm golden rim-lighting, soft fireflies, purple wildflowers, and cinematic depth of field. Show the soft grey-blue Schatten der Eile swirling around the half-finished forest playground as a gentle mist with a subtle clock-like shape inside. Hannah stands in the foreground holding her golden light steadily, while the young unicorn stands beside her and adds a second warm glow. The unfinished playground remains visible behind the mist. The mood is a thoughtful challenge about rushing, not a battle: no weapons, no violence, no horror, no monster face. Wide composition with clear separation between Hannah's warm light and the cool mist. No text, no letters, no numbers, no UI, no border, no watermark.

## Integration checklist

- [ ] Generate the first P0 scene images.
- [ ] Generate the three Lichtwald resource icons.
- [ ] Copy generated files into `game/assets/image/missions/` or the appropriate asset directory.
- [ ] Add or update `imagePath` values in `game/content/active/assets.json`.
- [ ] Confirm the paths are included by `game/content/active/manifest.json`.
- [ ] Run StoryRun and RuleBridge tests.
- [ ] Run the Godot Web export.
- [ ] Open `/spiel/` and verify the images render in the story surface.
- [ ] Check the central image at desktop and mobile viewport sizes.
- [ ] Remove any visible placeholder IDs or art briefs before publishing.

## Source

Prompt style and character consistency are based on the manually supplied `hannahs_lichtwald_image_prompt_guide.md`.
