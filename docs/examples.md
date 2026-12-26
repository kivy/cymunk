---
title: Examples
description: All examples of Cymunk, for Kivy, KivEnt and pygame, and how to run them.
---

# Examples

![Nine Cymunk examples running side by side, made with Kivy, KivEnt and pygame](images/examples.gif){ .game }

Get them with Git, and run the one you like:

```bash
git clone https://github.com/kivy/cymunk.git
cd cymunk
python examples/kivy/bouncing_balls.py
```

=== "Kivy"

    Install it with `python -m pip install kivy`.

    | Example | What it shows |
    |---|---|
    | [`bouncing_balls.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/bouncing_balls.py) | The simplest one. [The lesson](tutorial/balls.md) explains it. |
    | [`coins.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/coins.py) | A small game. [The lesson](tutorial/coins.md) explains it. |
    | [`circle_box.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/circle_box.py) | Many circles, in a box that follows the window size |
    | [`point_query.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/point_query.py) | Find the shape under the pointer |
    | [`spiderweb.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/spiderweb.py) | Springs, and dragging with several fingers |

=== "KivEnt"

    Install [KivEnt](https://github.com/kivy/kivent#install), with its `core` and `cymunk` modules.

    | Example | What it shows |
    |---|---|
    | [`bouncing_balls.py`](https://github.com/kivy/cymunk/blob/master/examples/kivent/bouncing_balls.py) | Up to 2000 balls |

=== "pygame"

    Install it with `python -m pip install pygame-ce`.

    | Example | What it shows |
    |---|---|
    | [`arrows.py`](https://github.com/kivy/cymunk/blob/master/examples/pygame/arrows.py) | Arrows that stick to what they hit |
    | [`balls_and_lines.py`](https://github.com/kivy/cymunk/blob/master/examples/pygame/balls_and_lines.py) | Draw walls with the mouse |
    | [`box2d_pyramid.py`](https://github.com/kivy/cymunk/blob/master/examples/pygame/box2d_pyramid.py) | A stack of 325 boxes |
    | [`using_sprites.py`](https://github.com/kivy/cymunk/blob/master/examples/pygame/using_sprites.py) | Draw images instead of shapes |
