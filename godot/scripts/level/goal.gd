@tool
class_name SkateGoal
extends Resource
## Ein Ziel auf der Level-Checkliste.
## Typen: score (Punkte ≥ value), skate (G-R-I-N-D), items (5 Sammelobjekte), tape (goldenes Kugellager),
## combo (Combo ≥ value), gap (Gap „tag“), grind (Grind auf Objekt „tag“), grindtime (tag, value Sekunden),
## manual (value Sekunden), spin (Grad ≥ value), air (Höhe ≥ value px), lip (Lip Trick auf Rampe „tag“)

@export var id := "goal"
@export_enum("score", "skate", "items", "tape", "combo", "gap", "grind", "grindtime", "manual", "spin", "air", "lip", "line", "clean", "race", "smash", "bull", "bell", "bumper") var type := "score"
@export var value := 0.0
@export var tag := ""
@export var text := "Neues Ziel"
@export var cash := 250
