# Village life: decisions and food

How Riverbend villagers decide what to do, and how the village grows, cooks and shares food. One real minute is one village hour, so a day lasts 24 minutes. Moods and expressions are in [their own guide](EXPRESSIONS.md).

## Playing with food

| To | Do |
| --- | --- |
| Gather | Press E at the peach stall, carrot bed, tomato bed, handcart, bakery or a mushroom. Each gives again after four village hours. |
| Cook | Press E at the stove. Pick two ingredients with a click or 1 to 6, then press E each time the spoon passes the glow. Three good stirs make a Splendid dish. |
| Give | Talk to a villager and press G. Everyone has a favourite. |
| Eat, or put on the table | Open the bag with B and choose the Dishes tab. |
| Join supper | Sit at a table with E at around 17:30. |

| Dish | Ingredients | Favourite of |
| --- | --- | --- |
| Peach pie | peach and flour | Rowan, Pip |
| Berry tart | berries and flour | Marigold, Juniper |
| Fruit bowl | peach and berries | Tilly, Wren |
| Carrot soup | carrot with mushroom or flour | Bruno, Pebble |
| Tomato stew | tomato with carrot or mushroom | Barley |
| Mushroom toast | mushroom and flour | Fennel, Atlas |

Cooking never fails. A poor stir makes a Homely dish. Food does not spoil, beds do not wilt and dishes give no bonuses.

## Supper

Bruno starts cooking at about 15:30. The dish depends on what the village has gathered: Pebble brings vegetables, Tilly fruit, Barley flour and Fennel mushrooms. From about 17:30 everyone walks to the two tables, takes a stool, eats and chats. Pip comes too. If the village is short of food there is still a simple supper. In rain they eat under their umbrellas.

A full stomach lasts about a day and three quarters, so supper is normally the only meal. Someone who misses it takes a bun or a peach only when really hungry.

## How a villager decides

Every object advertises what it offers: how long it takes, which needs it fills, who tends to like it and how many can use it at once. When a villager is free, each offer within 30 m is scored:

    how much it is needed × how well it suits them × weather or friendship − distance

The daily round of errands is one more option. It scores higher in the working day and lower after each errand in a row. Doing the same thing again soon scores less. A little chance is added, and the best option that can be reached wins.

- **Needs.** Energy, hunger, comfort, fun, company and quiet. They run down at different speeds for different traits.
- **Traits.** Three each, such as Cozy, Timid or Bookish. A match raises the score by half.
- **Places.** Seats and spots are claimed before walking there. If the object is moved or removed the villager thinks again.
- **Evening and night.** Supper and going home come before any choice.

In a debug build, F3 opens a card for the villager nearest Rabbit. It shows needs, traits, the current plan and the five best options with their scores. Released builds do not include it.

Needs and the village larder are saved with friendships. The bag and its dishes are saved with the island. Beds are full again after loading.

## Look

The stove, table, stools, jam, bread and daisies follow the [kitchen study](../references/concepts/interiors/kitchen.png). The outdoor awning follows the market stalls. Using that kitchen outdoors, the tomato bed, the six dishes, the ingredients and the cooking card are **proposals**: no reference shows them. [Review](../references/reviews/food.html).

Targets checked against the study:

1. The range is cream and wider than tall, with a dark hob above and five round brass knobs in one row.
2. A brass rail crosses the oven door, with a striped cloth hung to the right of centre and a leaf emblem below.
3. The cupboard is sage green with a thick honey-coloured top level with the hob.
4. Three copper pans of different sizes and bundles of herbs hang from one brass rail.
5. The kettle is orange-brown copper with one soft highlight, not pink or gold.
6. The table top is round, on a heavy timber foot. The cloth is coral and cream gingham, set as a diamond with a corner over the front edge.
7. Stools have thick round seats with visible grain and four splayed legs, and stand about two thirds as high as the table.
8. Daisies in a cream jug, a jam jar with a gingham lid and a cut round loaf sit in the middle of the table.
9. Food is oversized. A tomato is about the size of a paw and each dish can be named at normal camera distance.
10. At supper each guest faces the table with feet clear of the ground and a bowl in front.

## Changing it

| To change | Edit |
| --- | --- |
| What an object offers, traits, how fast needs fall by trait | [offers.gd](../game/riverbend/offers.gd) |
| Scoring and how fast needs fall | [brain.gd](../game/riverbend/brain.gd) |
| Recipes, favourites, supper hours, who gathers what | [food.gd](../game/riverbend/food.gd) |
| The cooking card | [kitchen.gd](../game/riverbend/kitchen.gd) |
| Where the kitchen starts out | `KITCHEN` in [district.gd](../game/riverbend/district.gd) |
| The models | [art/village_food.py](../art/village_food.py), then rebuild the village |

After a change run `tests/decisions.gd`, `tests/village_day.gd` and `tests/food.gd`. The last one plays a village day, so allow 40000 frames. `tests/food_shots.gd` takes the pictures and needs a window.

## Not built yet

Memories of gifts and missed meals, life goals, money and shops, wilting or seasonal crops, and effects from dishes.
