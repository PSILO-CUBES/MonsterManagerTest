Before creating or editing monster sprites, read `art/STYLE_GUIDE.md` and follow it.

New full-screen menus extend `MenuScreen` (`scripts/ranch/menu_screen.gd`) and get a line in `_add_menus()` of `scripts/ranch/ranch.gd`.

Tests are in `tests/`. `bash tests/run.sh shop belt` runs some, no name runs all, `--shots` saves screenshots. They run on a copy, headless or off the screen. After adding a `class_name`, import the project once first.
