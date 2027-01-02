# Project Star X

Drive through quiet towns, search abandoned buildings, and turn a camper van into a home in a cozy post-apocalyptic survival sandbox. Project Star X is the working title of a personal, AI-assisted game development project.

[Latest update · A walk with Chocolate](#a-walk-with-chocolate)

## Milestone 001 — Roadbound Prototype 01

The original browser proof of concept demonstrates driving, on-foot movement, scavenging, furniture crafting, interior placement and local saves using HTML, CSS, JavaScript and Canvas. Placeholder graphics are intentional. Gameplay validation is pending.

![inside_van](inside_van_v1.png)
![outside_van](outside_van_v1.png)


- [Download the original HTML prototype](prototypes/v0.1.0/index.html) and open it in a browser.
- [Development log](development-logs/001-browser-prototype.md)

This public portfolio records actual development progress rather than a fixed future roadmap.

## Godot prototype snapshot — December 19, 2026

The [Godot prototype snapshot](prototypes/godot-snapshot-2026-12-19/) captures the playable development build as it stood on that date. Open its `project.godot` in Godot 4.4.1; the snapshot's README describes the controls and features. The working development repository is maintained separately.

Screenshots from the first Godot prototype

![snapshot_v2.1](snapshot_v2.1.png)
![snapshot_v2.2](snapshot_v2.2.png)
![snapshot_v2.3](snapshot_v2.3.png)
![snapshot_v2.4](snapshot_v2.4.png)
![snapshot_v2.5](snapshot_v2.5.png)

## Development update — 3D integration (December 22, 2026)

The current development build moves Project Star X into a 3D presentation built with Godot 4.8 Standard and the Compatibility renderer. This is an early blockout: the world, buildings, camper, and characters are still being refined.

- Explore two travel areas and buildings in first person, scavenge supplies, and face an outdoor zombie or choose Peaceful mode.
- Drive the camper with acceleration, reversing, and steering from an exterior third-person camera.
- Enter the camper in first person, use the cab seats and storage, and arrange furniture in an overhead decorating view. Its windows show a simplified view of the surrounding area.
- The 3D presentation uses the existing 2D gameplay simulation and saves. The previous 2D presentation is retired for now, while older saves and furniture layouts remain supported.
- Two-story buildings have taller exteriors; food boxes, blueprints, crafting, storage, audio, and separate creative saves have also been expanded.
- The current build passed 33 headless Godot tests and a graphical 3D integration test. Visual polish and playtesting are ongoing.

**Availability:** This update describes the separately maintained development build. The public Godot snapshot above is from December 19 and does not include the 3D integration.

![3D-v1-01](3D-v1-01.png)
![3D-v1-02](3D-v1-02.png)
![3D-v1-03](3D-v1-03.png)
![3D-v1-04](3D-v1-04.png)

## Development update — A home on the road (December 23, 2026)

The starter camper now has aged wood floors, sage panels, curtains and a furnished cab. From the driver's seat, you can watch the road through the windshield and see zombies wander past the side window. Switch to the overhead view to rearrange the furniture.

There are now eight places to explore across two areas. Roadside has two houses and Star Freight. In Pine Crossing, you can search the aisles of Pine Mart, climb to the side gallery at Old Depot, or visit Brick House, Cedar Lodge and Buttercup Bungalow. The bungalow is the first single-story home. Each location remembers what you've collected.

**Playable versions:** This update covers the private Godot 4.8 development build. The public downloads above are earlier snapshots. The latest public Godot snapshot is from December 19.

![Buttercup Bungalow](images/pine_bungalow.png)

![Cedar Lodge](images/pine_cottage_road.png)

![Pine Mart](images/pine_mart.png)

![Old Depot interior](images/pine_warehouse_in.png)

![Living room sofa](images/sofa_view0.png)

## Fishing with Arthur on Coastal Highway II

*December 25, 2026 · Godot 4.8 development build*

- **Unlimited fuel** — Start Everlight’s generator to unlock the first gas station with unlimited refills.
- **First NPC** — Meet Arthur Bennett, a fisherman with stories about the coast.
- **Fishing** — Get a free rod from Arthur and fish beside him or on your own.
- **Coins** — Start with 500 Coins and earn more by selling your catch.
- **Trading** — Arthur buys seafood and supplies and sells bait, meals, gear and camper furniture.

| Meet Arthur | Fishing | Trading |
|:---:|:---:|:---:|
| ![Arthur and Chocolate](images/coastal-highway/arthur.png) | ![Casting from the dock](images/coastal-highway/fishing.png) | ![Arthur’s shop](images/coastal-highway/trade.png) |

## The road to Sunset Beach

*December 28, 2026 · Godot 4.8 development build*

This is my first Project Star X update using **GPT Pro**. I spent this pass on the stretch of highway where the forest opens onto Sunset Beach. I wanted the road to feel inviting from the camper and still have something to see when you pull over and walk.

![A cream camper rounds a bend in the charcoal highway beneath tall coastal evergreens](images/sunset-beach/western-drive.jpg)

**From the trees to the tide line.** Sitka spruce and western hemlock rise above ferns, shrubs and grasses. Under the canopy, moss and fallen needles give way to sandy soil as you approach the water.

| Under the canopy | At the beach |
|:---:|:---:|
| ![Ferns and broad leaves crowd a shaded forest path](images/sunset-beach/forest-floor.jpg) | ![Grass tufts on the sand beside waves and offshore rocks](images/sunset-beach/shore.jpg) |

**The same bend on foot.** I tried two asphalt finishes and chose a cool charcoal for this stretch. The yellow and white paint wears unevenly, letting individual stones show through.

| Before the road pass | Current build |
|:---:|:---:|
| ![Earlier smooth road surface with a dashed centre line](images/sunset-beach/road-before.jpg) | ![The same view with charcoal pavement and worn double yellow lines](images/sunset-beach/road-after.jpg) |

[See the aggregate and worn paint up close](images/sunset-beach/worn-paint.jpg)

On an Apple M2 at 1080p, the charcoal finish averaged **90.7 FPS** across eight warmed drives on this route. The lighter finish averaged 86.7 FPS. Individual runs varied, so I’m treating the two finishes as comparable in performance.

These screenshots show the development build. The [public Godot download](prototypes/godot-snapshot-2026-12-19/) is still the December 19 snapshot.

## Surfing the last light at Sunset Beach

*December 30, 2026 · Sunset Beach V2.9.3 · Godot 4.8 development build*

We used to watch the sunset from beside the camper. Now we can watch it through a wave.

![A surfer rides beneath a sunlit curl of water, with gold spilling down the wave face](images/sunset-beach/v2.9.3/golden-barrel.png)

**[Watch the ride with sound](https://github.com/EverettZh/project-star-x/raw/refs/heads/main/images/sunset-beach/v2.9.3/sunset-surf.mp4)** · 18 seconds · 1080p MP4 · 47 MB

The camera follows the paddle out and the drop into the barrel. At 0:10, the view cuts to sunset.

### The first build · A view from the camper

In the first build, a little yellow camper sat on a wide stretch of sand. From the driver’s seat you could see straight out to the horizon. We kept that view as the forest filled in and rock shelves took shape along the bay.

| The original camper | The first shoreline |
|:---:|:---:|
| ![Yellow camper on the sand facing the ocean](images/sunset-beach/v2.9.3/first-camper.png) | ![A wide beach stretching from the cabin to the headland](images/sunset-beach/v2.9.3/first-shore.png) |

### Phase 5.4 · A sunset worth stopping for

The turning point came when we lowered the sun over the water. From the parking rise, you could follow a broken trail of gold across the bay. Walk down to the tide line and the same light caught the tops of the waves, turning the foam pink against the violet headlands.

![A low peach sun reflected across the bay beyond the camper and flowering grasses](images/sunset-beach/v2.9.3/sunset-rise.png)

### V2.9.3 · Catching the last set

These days, you can leave the camper at the water’s edge and paddle out past the small breakers. Kai will teach you how to catch a wave. Once you’re ready for a bigger ride, watch for two smaller swells. The next one lifts the board high enough to see the whole sunset over the crest.

| Paddling out | On the crest |
|:---:|:---:|
| ![Paddling toward the approaching swell](images/sunset-beach/v2.9.3/paddling.png) | ![A surfer silhouetted against the sunset on the crest](images/sunset-beach/v2.9.3/crest.png) |

Turn down the face and the horizon disappears. The camera slips under the curl with you. In daylight, the roof of the barrel glows turquoise. At sunset, a thin band of amber travels along the falling lip, just above your head.

![The view from the orange board inside a turquoise barrel](images/sunset-beach/v2.9.3/inside-barrel.png)

Look below the board as you come out of the barrel. That same trail of gold from the parking rise is right under your feet.

![Golden light beneath the board as the wave breaks at sunset](images/sunset-beach/v2.9.3/sunset-ride.png)

These images and the video show the development build. The [public Godot download](prototypes/godot-snapshot-2026-12-19/) remains the December 19 snapshot.

## The traveller steps out of the camper

*December 31, 2026 · V3.2.1 to V3.3.2 · Godot 4.8 development build*

### V3.2.1 · On foot at Sunset Beach

The last time we visited this stretch of sand, we were looking out from a surfboard. This time we’re walking back along the shore. In third person you can pick out the traveller’s orange jacket and backpack even as the sun dips behind the headland.

![The traveller walks along the edge of the surf as the setting sun leaves a gold reflection on the sand](images/sunset-beach/v3.2.1/evening-walk.png)

### V3.3.2 · A familiar face

Watch the traveller’s feet when you let go of the controls. His stride shortens as he slows down and settles over his boots. Turn the camera around and you can catch the smaller changes, too. A lock of hair curls back just above the frames of his glasses, and one corner of his mouth lifts a little before the other when he smiles.

| On the dunes | Back at the camper |
|:---:|:---:|
| ![A daylight portrait of the traveller with dark hair and thin glasses, with the forest behind him](images/sunset-beach/v3.3.2/daylight.jpg) | ![Warm sunset light falls across the traveller’s face beside the open camper door](images/sunset-beach/v3.3.2/by-the-camper.jpg) |

## A walk with Chocolate

*January 2, 2027 · V3.4.7 to V3.4.8 · Godot 4.8 development build*

### V3.4.7 · Two sets of tracks

Start running along the water and Chocolate breaks into a gallop to catch up. Stop and turn around. For a few seconds she’s still panting, even after her paws have come to a stop.

![Chocolate the husky gallops along the sand with a breaking wave behind her](images/sunset-beach/v3.4.7/shoreline-run.jpg)

**[Watch Chocolate on Sunset Beach](https://github.com/EverettZh/project-star-x/raw/refs/heads/main/images/sunset-beach/v3.4.7/chocolate.mp4)** · 20 seconds · Silent MP4 · 10 MB

At 0:05 you can see her catch her breath. Just after 0:12 the camera switches from following her along the shore to seeing her through the traveller’s eyes.

| Catching her breath | Watching the waves |
|:---:|:---:|
| ![Chocolate looks up, tongue out, with paw prints trailing behind her](images/sunset-beach/v3.4.7/catching-her-breath.jpg) | ![Chocolate in profile, her white muzzle outlined against the sunlit water](images/sunset-beach/v3.4.7/watching-the-waves.jpg) |

Press **H** to ask Chocolate to sit. Give her a quiet moment and she’ll stretch out her front paws and lower her chin to the sand. You can still pet her with **K**. In first person you’ll see her close her eyes and lean into your hand. In third person the traveller kneels beside her so she can stay right where she is.

| First person | Third person |
|:---:|:---:|
| ![Chocolate closes her eyes as the traveller strokes the fur between her ears](images/sunset-beach/v3.4.7/ear-rub.jpg) | ![The traveller kneels to pet Chocolate while she lies on the beach](images/sunset-beach/v3.4.7/resting.jpg) |

Press **H** again when you’re ready to walk. She’ll get up and follow you.

### V3.4.8 · Taking the same route twice

A drive through the trees, a sprint down the slope, a pause to pet Chocolate. We can now repeat that trip with the same controls and camera angles in each build. It helps us find the moments when movement feels uneven, even on a trip that runs smoothly overall.

These screenshots and the film show the development build. The [public Godot download](prototypes/godot-snapshot-2026-12-19/) is still the December 19 snapshot.
