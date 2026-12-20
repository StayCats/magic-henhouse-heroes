class_name RecipeData
extends Resource
# 2 合 1 饲料配方（MVP 6 个）

@export var recipe_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var input_a: String = "grain"
@export var input_b: String = "grain"
@export var effect: String = ""
@export var color: Color = Color(1, 1, 1)
@export var requires_tech: String = "alchemy_pot"
