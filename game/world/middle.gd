class_name Middle
extends RefCounted
## The hollow where the ways across the island meet. What stands there is drawn by world/dress/middle.gd.

const PLACE := "middle"
## The flat stones for sitting on, in a ring round the trodden middle, and the shrubs: tile, what it is, how big.
const STONES := [[5, 7], [5, 9], [6, 10], [8, 10], [9, 9], [7, 6]]
const BUSHES := [[2, 5, "shrub_white", 1.5], [1, 9, "shrub_pink", 1.4], [3, 11, "shrub_pink", 1.35], [11, 11, "shrub_white", 1.35], [14, 11, "shrub_white", 1.4],
	[10, 2, "shrub_pink", 1.4], [12, 4, "shrub_white", 1.3], [2, 14, "shrub_white", 1.2], [12, 14, "shrub_pink", 1.2], [7, 1, "coast_rosemary", 1.35]]
## Trees on the rim: tile, what it is, how big.
const TREES := [[1, 2, "broadleaf", 1.15], [14, 1, "broadleaf", 1.25], [0, 6, "tree_fern", 1.05], [11, 1, "tree_fern", 1.0], [15, 4, "tree_fern", 1.1]]
## Where nobody walks, in this place's own rows, and what a touch says it is ("" for nothing).
const SOLID := [[4, 2, "great_fig"], [5, 2, "great_fig"], [6, 2, "great_fig"], [4, 3, "great_fig"], [5, 3, "great_fig"], [6, 3, "great_fig"], [4, 4, "great_fig"], [5, 4, "great_fig"], [6, 4, "great_fig"],
	[7, 8, "campfire"], [8, 6, "signpost"], [5, 7, "stone_seat"], [5, 9, "stone_seat"], [6, 10, "stone_seat"], [8, 10, "stone_seat"], [9, 9, "stone_seat"], [7, 6, "stone_seat"],
	[14, 7, ""], [14, 6, ""], [14, 8, ""], [14, 5, ""], [15, 5, ""], [13, 6, ""], [15, 6, ""], [15, 7, ""], [15, 8, ""], [12, 6, "mound"],
	[1, 7, "mound"], [9, 1, "mound"],
	[2, 5, "bush"], [1, 9, "bush"], [3, 11, "bush"], [11, 11, "bush"], [14, 11, "bush"], [10, 2, "bush"], [12, 4, "bush"], [2, 14, "bush"], [12, 14, "bush"], [7, 1, "bush"],
	[1, 2, "broadleaf"], [14, 1, "broadleaf"], [0, 6, "tree_fern"], [11, 1, "tree_fern"], [15, 4, "tree_fern"],
	[3, 7, "rock"], [3, 13, "mound"],
	[2, 13, ""], [1, 6, ""], [3, 2, ""], [12, 1, ""], [11, 0, ""], [0, 2, ""]]  # Room for a hat, and for elbows.
