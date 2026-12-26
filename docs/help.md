---
title: Help
description: Common problems with Cymunk and how to solve them, and where to ask.
---

# Help

## Something went wrong

Click on what you see.

??? question "Things fall through the floor"
    - Did you add the **shape** to the space too, and not only the body?
    - Does your collision function `return True`? [Without it, things go
      through.](guides/collisions.md#four-moments)
    - Is the floor thick enough? The last number of `Segment` makes it thicker.
    - Take [several smaller steps](guides/space.md#take-small-steps) in each frame.

??? question "Nothing bounces"
    Set the `elasticity` on **both** shapes. It starts as 0, and
    [the two numbers are multiplied](guides/shapes.md#how-bouncy-is-it).

??? question "Nothing moves"
    Call `space.step(1 / 60)` in every frame, set the `gravity`, and add the body to the space.

??? question "`This is not possible in a callback of a collision or a query`"
    You can't add or remove things while Cymunk is busy.
    [Do it after the step.](guides/collisions.md#remove-something)

??? question "`Cannot add a static Body in Space`"
    A body made with `cymunk.Body()` never moves. Only add its shapes to the space, not the body.

??? question "`The polygon has a dent, or its vertices are in the wrong order`"
    Use [several shapes on the same body](guides/shapes.md#a-shape-with-a-dent) instead. If the
    polygon is smaller than about 1, list its corners in the direction of the hands of a clock.

??? question "`Argument 'anchor1' has incorrect type (expected tuple, got ...)`"
    Joints want their places as tuples, such as `(0, 0)`.

??? question "`'tuple' object has no attribute 'x'`"
    This method wants a `Vec2d`. Write `cymunk.Vec2d(10, 20)` instead of `(10, 20)`.

??? question "`No module named 'cymunk'`"
    The virtual environment isn't active. Look for `(.venv)` in your terminal, and run the second
    command of [step 2](install.md#step-2-make-a-room-for-cymunk) if it isn't there.

??? question "`No module named 'cymunk.cymunk'`"
    Your program is in the main folder of Cymunk's own code, or you started Python there. Python then
    finds the source code instead of the installed Cymunk. Keep your programs in another folder.

??? question "The build says Microsoft Visual C++ is required (Windows)"
    Install the C++ Build Tools from [step 1](install.md#step-1-get-the-tools). Make sure that
    **Desktop development with C++** is selected.

## Ask a question

- **Chat:** the [Kivy Discord](https://chat.kivy.org)
- **Bugs and ideas:** [GitHub issues](https://github.com/kivy/cymunk/issues)

When you ask for help, say which system and Python version you use, and include the whole error message.

## Help us

Fixes, examples and better explanations are all welcome. After you change the code, build it and run the
tests. Copy them to another folder first, so that they use the installed Cymunk:

```bash
python -m pip install . pytest
cp -r tests /tmp/cymunk-tests
cd /tmp/cymunk-tests
python -m pytest
```

**Do you want to change these pages?** This shows them on your own computer, and updates them while you
write:

```bash
python -m pip install -r docs/requirements.txt
mkdocs serve
```

The [reference](reference/index.md) is written from the docstrings in the code. The moving pictures in the
guides are made by `scripts/pictures.py`.
