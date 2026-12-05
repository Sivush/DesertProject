# 1stTry — структура проекта

```
scenes/          сцены Godot
  1stScene.tscn  главная сцена (песок, камера, ковёр, UI)
  Item.tscn      шаблон шара

scripts/         игровая логика
  main.gd        ходы, клики, дрейф, победа/проигрыш
  item.gd        копание / уровни погребения
  shelf.gd       слоты на ковре, тройки
  carpet_visual.gd  арт ковра + точки посадки
  tile_factory.gd   сборка шара (шейдер, цвет, песок)
  wind.gd        ветер
  effects.gd     искры / песчаная волна

shaders/         шейдеры (ковёр, стекло шара)
sand/            шейдеры и материалы песка

assets/
  carpet/        рабочая текстура ковра
  carpet/archive/  старые варианты арта
  ref/           референсы (orbs sheet)
  items/         прочие спрайты
```

Главная сцена задаётся uid в `project.godot` (`1stScene.tscn`).
