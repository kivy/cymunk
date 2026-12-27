# Examples

Cymunk only does the physics, so it works with any library that can draw. Each
folder here is for one of them.

| Folder | Needs | Examples |
|---|---|---|
| `kivy` | `pip install kivy` | `bouncing_balls.py`: the simplest one, start here<br>`circle_box.py`: many circles, in a box that follows the window size<br>`coins.py`: a small game, kick the ball and collect the coins<br>`point_query.py`: find the shape under the pointer<br>`spiderweb.py`: joints, and dragging with several fingers |
| `kivent` | [KivEnt](https://github.com/kivy/kivent), with its `core` and `cymunk` modules | `bouncing_balls.py`: up to 2000 balls, moved and drawn in compiled code |
| `pygame` | `pip install pygame-ce` | `arrows.py`: arrows that stick to what they hit<br>`balls_and_lines.py`: draw walls with the mouse<br>`box2d_pyramid.py`: a stack of 325 boxes<br>`using_sprites.py`: draw images instead of shapes |

`demo_cirle.py` doesn't draw anything. It prints the position of a falling
circle.

Install Cymunk, then run an example with Python:

    python examples/kivy/bouncing_balls.py
