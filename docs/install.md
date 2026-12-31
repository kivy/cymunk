---
title: Install Cymunk
description: Install Cymunk with pip or uv on Windows, macOS or Linux, and check that it works.
---

# Install

=== "pip"

    ```bash
    python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
    ```

=== "uv"

    ```bash
    uv add --index test-builds=https://kengoon.github.io/cymunk/simple/ cymunk
    ```

That's all, if you already have Python and a project. You don't need a compiler or Git.

**New to this?** Follow the three steps below. They take a few minutes.

You need **Python 3.11 to 3.15** on macOS or Linux, or **Python 3.11 to 3.14** on Windows.

!!! warning "These are test builds"
    Cymunk isn't on PyPI yet, the place where `pip` normally looks. Until then, you get ready-made
    packages of the newest code from a contributor's page. They are not official, and something can be
    broken. The page goes away when Cymunk has official packages.

## Step 1: Get Python

Get it from [python.org](https://www.python.org/downloads/) and install it. On Windows, tick
**Add python.exe to PATH** if the installer asks. On Ubuntu or Debian, also run
`sudo apt install python3-venv`.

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
python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
```

`--index-url` tells pip to look on the page with the test builds. To get a newer one later, run the
command again, with `--upgrade` after `install`.

??? tip "Do you use uv?"
    [uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't need it, but if you have
    it, use this instead of steps 2 and 3:

    ```bash
    uv init my-game
    cd my-game
    uv add --index test-builds=https://kengoon.github.io/cymunk/simple/ cymunk
    ```

    Run your programs with `uv run python your_file.py`. To get newer test builds later, run
    `uv sync --upgrade`. This also updates the other packages of your project.

    **Does uv say that there is no wheel for macOS?** The Mac packages of a new test build sometimes come
    some hours later. Add this to the end of your `pyproject.toml`, and run `uv add` again. uv then takes
    the newest build that has them:

    ```toml
    [tool.uv]
    required-environments = ["sys_platform == 'darwin'"]
    ```

??? warning "Do you want to keep or share your project?"
    Only the newest three test builds of each platform stay online. uv writes the exact version into the file `uv.lock`.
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

## Does it work?

```bash
python -c "import cymunk; print(cymunk.Vec2d(1, 2))"
```

You should see `<cymunk.Vec2d x=1.000000 y=2.000000>`. If not, look at the [help page](help.md).

**Next:** [Drop a ball](tutorial/first.md).

## Build it yourself

Do this if you want to change Cymunk, or if there is no test build for your computer. You need Python,
[Git](https://git-scm.com/downloads) and a *compiler*. A compiler turns Cymunk's code into something your
computer can run.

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

Then do [step 2](#step-2-make-a-room-for-cymunk), and this instead of step 3:

```bash
python -m pip install "git+https://github.com/kivy/cymunk"
```

With uv, use this instead of steps 2 and 3:

```bash
uv init my-game
cd my-game
uv add "cymunk @ git+https://github.com/kivy/cymunk"
```
