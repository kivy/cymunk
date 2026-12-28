---
title: Install Cymunk
description: Install Cymunk with pip on Windows, macOS or Linux, and check that it works.
---

# Install

It takes three steps and a few minutes, and you only do it once.

You need **Python 3.11 to 3.15** on Windows, macOS or Linux.

`pip install cymunk` doesn't work yet. For now, you get Cymunk from GitHub, and your computer builds it.

!!! tip "Don't want to build it yourself?"
    There are ready-made [test builds](#test-builds). They need no compiler and no Git.

## Step 1: Get the tools

Get [Python](https://www.python.org/downloads/) and [Git](https://git-scm.com/downloads), and a
*compiler*. A compiler turns Cymunk's code into something your computer can run.

=== "Windows"

    1. Install Python and Git from the links above. In the Python installer, tick
       **Add python.exe to PATH** if it asks.
    2. Install the
       [Microsoft C++ Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
       and select **Desktop development with C++**.

=== "macOS"

    1. Install Python from the link above.
    2. Open the Terminal app and run this. It installs the compiler and Git:

        ```bash
        xcode-select --install
        ```

=== "Linux (Ubuntu or Debian)"

    ```bash
    sudo apt update
    sudo apt install git build-essential python3-dev python3-venv
    ```

## Step 2: Make a room for Cymunk

A *virtual environment* is a private room for the packages of one project, so they can't get in the way
of your other projects. Open a terminal in the folder of your project.

=== "Windows"

    ```powershell
    python -m venv .venv
    .venv\Scripts\activate
    ```

=== "macOS and Linux"

    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    ```

Your terminal now shows `(.venv)` at the start of the line. When you open a new terminal later, run the
second command again.

## Step 3: Install Cymunk

```bash
python -m pip install "git+https://github.com/kivy/cymunk"
```

??? tip "Do you use uv?"
    [uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't need it, but if you have
    it, use this instead of steps 2 and 3:

    ```bash
    uv init my-game
    cd my-game
    uv add "cymunk @ git+https://github.com/kivy/cymunk"
    ```

    Run your programs with `uv run python your_file.py`.

## Test builds

These are ready-made packages of Cymunk, so you don't need step 1. Do step 2, and then this instead of
step 3:

```bash
python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
```

`--index-url` tells pip to look only on that page. To get a newer test build later, run the command
again, with `--upgrade` after `install`.

??? tip "Do you use uv?"
    Use this instead of steps 2 and 3:

    ```bash
    uv init my-game
    cd my-game
    uv add --index test-builds=https://kengoon.github.io/cymunk/simple/ cymunk
    ```

    To get newer test builds later, run `uv sync --upgrade`. This also updates the other packages of your
    project.

??? warning "Do you want to keep or share your project?"
    Only the newest three test builds stay online. uv writes the exact version into the file `uv.lock`.
    When it is gone, your project still works on your computer, but a new install, for example by a
    friend, stops with `404 Not Found`.

    **To repair it,** take the newest test build, and try your project again afterwards, because the code
    is newer:

    ```bash
    uv sync --upgrade
    ```

    **To be safe,** keep a copy. This needs pip, and puts it in the folder `keep`:

    ```bash
    python -m pip download --no-deps -d keep --index-url https://kengoon.github.io/cymunk/simple/ cymunk
    ```

    The copy only fits the same system and the same Python version. To install it later:

    ```bash
    python -m pip install --no-index --find-links keep cymunk
    ```

!!! warning "Unofficial, and only for testing"
    They come from a contributor's page, not from the Kivy team. They are made from the newest code, so
    something can be broken. Old ones are deleted, and the page goes away when Cymunk has official
    packages.

## Does it work?

```bash
python -c "import cymunk; print(cymunk.Vec2d(1, 2))"
```

You should see `<cymunk.Vec2d x=1.000000 y=2.000000>`. If not, look at the [help page](help.md).

**Next:** [Drop a ball](tutorial/first.md).
