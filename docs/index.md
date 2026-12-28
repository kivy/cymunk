---
description: A 2D physics library for Python. Things fall, bounce, slide, roll and swing, in Kivy, KivEnt or pygame.
hide: [navigation, toc]
---

# Cymunk { style="display: none" }

<div class="hero" markdown>
<p class="name">Cymunk</p>

**Things fall, bounce, roll and swing. In Python.**

[Drop your first ball](tutorial/first.md){ .md-button .md-button--primary }
[Install](install.md){ .md-button style="color: #fff; border-color: #fff" }
</div>

## Install it

=== "pip"

    ```bash
    python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
    ```

=== "uv"

    ```bash
    uv add --index test-builds=https://kengoon.github.io/cymunk/simple/ cymunk
    ```

This is a ready-made [test build](install.md), so you don't need a compiler or Git.
New to this? The [install page](install.md) explains every step.

![Nine Cymunk examples running side by side, made with Kivy, KivEnt and pygame](images/examples.gif){ .game }

Cymunk is a 2D physics library. You say what is in the world, and Cymunk works out how it moves. You draw
it with whatever you like, such as [Kivy](https://kivy.org),
[KivEnt](https://github.com/kivy/kivent) or [pygame](https://github.com/pygame-community/pygame-ce).

## What can it do?

| | |
|---|---|
| :material-arrow-down-bold: **Gravity** | [Things fall](guides/space.md) |
| :material-soccer: **Bumping** | [They bounce, slide and roll](guides/shapes.md) |
| :material-link-variant: **Joints** | [Ropes, springs, hinges and gears](guides/joints.md) |
| :material-bell-ring: **Touching** | [Your code runs when things touch](guides/collisions.md) |
| :material-magnify: **Finding** | [What is under the finger?](guides/finding.md) |
| :material-cellphone: **Phones** | [Android, and iOS as an experiment](phones.md) |

The hard work is done by [Chipmunk](https://github.com/slembcke/Chipmunk2D), a fast physics engine written
in C, which is included. Cymunk is free, also for games that you sell.
