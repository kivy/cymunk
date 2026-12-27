"""Make the moving pictures of the guides. Cymunk moves the things in them.

    python -m pip install . pillow
    python scripts/pictures.py            # all of them
    python scripts/pictures.py rope       # only one

They are written to docs/images/guides.
"""
import math
import sys
from pathlib import Path

import cymunk
from cymunk import Vec2d
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'docs/images/guides'
W, H = 380, 220
BIG = 2     # draw it bigger and shrink it, so that the edges are smooth
BLUE, PINK, GOLD = '#0ea5e9', '#d946ef', '#facc15'
SCENES = {}


def scene(f):
    SCENES[f.__name__] = f
    return f


class World:

    def __init__(self, gravity=-500):
        self.space, self.shapes, self.joints = cymunk.Space(), [], []
        self.space.gravity = 0, gravity
        self.before = lambda time: None

    def wall(self, a, b, elasticity=0.5, friction=0.8):
        shape = cymunk.Segment(self.space.static_body, a, b, 4)
        shape.elasticity, shape.friction = elasticity, friction
        self.space.add_static(shape)
        self.shapes.append((shape, '#8b949e'))
        return shape

    def ball(self, x, y, color=BLUE, radius=16, elasticity=0.5, friction=0.8):
        body = cymunk.Body(1, cymunk.moment_for_circle(1, 0, radius))
        return self.put(body, cymunk.Circle(body, radius), x, y, color, elasticity, friction)

    def box(self, x, y, color=BLUE, w=34, h=34, elasticity=0, friction=0.8, angle=0):
        body = cymunk.Body(1, cymunk.moment_for_box(1, w, h))
        body.angle = angle
        return self.put(body, cymunk.BoxShape(body, w, h), x, y, color, elasticity, friction)

    def put(self, body, shape, x, y, color, elasticity, friction):
        body.position = x, y
        shape.elasticity, shape.friction = elasticity, friction
        self.space.add(body, shape)
        self.shapes.append((shape, color))
        return body

    def pin(self, x, y):
        """A body that never moves, with a small dot"""
        body = cymunk.Body()
        body.position = x, y
        self.shapes.append((cymunk.Circle(body, 4), '#ffffff'))
        return body

    def join(self, joint, draw=None):
        self.space.add(joint)
        self.joints.append((joint, draw))
        return joint


def world(body, point):
    x, y = body.local_to_world(Vec2d(*point)).values()
    return x, y


def draw(w):
    image = Image.new('RGB', (W * BIG, H * BIG), '#14181a')
    pen = ImageDraw.Draw(image)

    def at(p):
        return p[0] * BIG, (H - p[1]) * BIG

    def dot(p, r, color):
        x, y = at(p)
        pen.ellipse((x - r * BIG, y - r * BIG, x + r * BIG, y + r * BIG), fill=color)

    for shape, color in w.shapes:
        body = shape.body
        if isinstance(shape, cymunk.Segment):
            a, b = world(body, shape.a), world(body, shape.b)
            pen.line((*at(a), *at(b)), fill=color, width=int(shape.radius * 2 * BIG))
            dot(a, shape.radius, color), dot(b, shape.radius, color)
        elif isinstance(shape, cymunk.Circle):
            middle = world(body, shape.offset)
            dot(middle, shape.radius, color)
            if shape.radius > 6:
                edge = Vec2d(*middle) + body.rotation_vector * shape.radius
                pen.line((*at(middle), *at(edge)), fill='#14181a', width=2 * BIG)
        else:
            pen.polygon([at(v) for v in shape.get_vertices()], fill=color)
    for joint, how in w.joints:
        if how is None:
            continue
        a = world(joint.a, joint.anchor1.values())
        b = world(joint.b, joint.anchor2.values())
        points = [a, b]
        if how == 'spring':
            way = Vec2d(b[0] - a[0], b[1] - a[1])
            side = way.perpendicular_normal() * 7
            points = [a] + [tuple(Vec2d(*a) + way * ((i + .5) / 12) + side * (-1) ** i) for i in range(12)] + [b]
        pen.line([at(p) for p in points], fill='#ffffff', width=2 * BIG, joint='curve')
        dot(a, 3, '#ffffff'), dot(b, 3, '#ffffff')
    return image.resize((W, H), Image.LANCZOS)


def record(name, seconds=4, fps=20):
    w = World()
    seconds = SCENES[name](w) or seconds
    frames = []
    for frame in range(int(seconds * fps)):
        frames.append(draw(w).quantize(48, dither=Image.Dither.NONE))
        for step in range(12):
            w.before(frame / fps + step / fps / 12)
            w.space.step(1 / fps / 12)
    OUT.mkdir(parents=True, exist_ok=True)
    frames[0].save(OUT / f'{name}.gif', save_all=True, append_images=frames[1:],
                   duration=1000 // fps, loop=0, optimize=True)
    print(f'{name}.gif', (OUT / f'{name}.gif').stat().st_size // 1024, 'KB')


@scene
def elasticity(w):
    w.wall((0, 10), (W, 10), 1)
    for i, bounce in enumerate((0, 0.5, 0.9)):
        w.ball(80 + i * 110, 190, (BLUE, PINK, GOLD)[i], 18, bounce)


@scene
def friction(w):
    w.wall((0, 150), (W, 40), friction=1)
    for i, grip in enumerate((0.8, 0.2, 0)):
        x = 50 + i * 60
        w.box(x, 150 - x * 110 / W + 24, (BLUE, PINK, GOLD)[i], friction=grip, angle=-math.atan(110 / W))
    return 3


@scene
def kick(w):
    """The same kick, in the middle and at the top"""
    w.space.gravity = 0, 0
    a, b = w.box(60, 60), w.box(60, 160, PINK)
    a.apply_impulse((80, 0))
    b.apply_impulse((80, 0), (0, 12))


@scene
def stick(w):
    a = w.pin(190, 190)
    w.join(cymunk.PinJoint(a, w.ball(320, 170), (0, 0), (0, 0)), 'line')


@scene
def rope(w):
    a = w.pin(190, 200)
    w.join(cymunk.SlideJoint(a, w.ball(290, 210), (0, 0), (0, 0), 0, 150), 'line')


@scene
def hinge(w):
    before = w.pin(190, 180)
    for i in range(4):
        link = w.box(209 + i * 38, 180, (BLUE, PINK)[i % 2], 38, 12)
        w.shapes[-1][0].group = 1
        w.join(cymunk.PivotJoint(before, link, (190 + i * 38, 180)))
        before = link


@scene
def spring(w):
    a = w.pin(190, 205)
    w.join(cymunk.DampedSpring(a, w.box(190, 150, PINK), (0, 0), (0, 17), 60, 60, 0.6), 'spring')


@scene
def rail(w):
    w.wall((40, 160), (340, 90))
    w.shapes[-1][0].sensor = True
    body = w.ball(60, 155, GOLD, 14)
    w.join(cymunk.GrooveJoint(w.space.static_body, body, (40, 160), (340, 90), (0, 0)))
    return 3


@scene
def door(w):
    """A door that closes by itself"""
    w.space.gravity = 0, 0
    a = w.pin(120, 110)
    body = w.box(185, 110, BLUE, 130, 14)
    w.join(cymunk.PivotJoint(a, body, (120, 110)))
    w.join(cymunk.DampedRotarySpring(a, body, 0, 20000, 2500))
    body.angular_velocity = 9


@scene
def elbow(w):
    """It can only bend a little"""
    a = w.pin(130, 120)
    body = w.box(190, 120, PINK, 120, 14)
    w.join(cymunk.PivotJoint(a, body, (130, 120)))
    w.join(cymunk.RotaryLimitJoint(a, body, -0.6, 0.6))
    return 3


@scene
def gears(w):
    """The small one turns twice as often"""
    w.space.gravity = 0, 0
    small, big = w.ball(110, 110, GOLD, 35), w.ball(250, 110, BLUE, 70)
    w.join(cymunk.PivotJoint(w.space.static_body, small, (110, 110)))
    w.join(cymunk.PivotJoint(w.space.static_body, big, (250, 110)))
    w.join(cymunk.GearJoint(small, big, 0, 2))
    w.before = lambda time: setattr(big, 'angular_velocity', math.pi / 2)


if __name__ == '__main__':
    for name in sys.argv[1:] or SCENES:
        record(name)
