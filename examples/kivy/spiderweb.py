"""Grab the crossings of an elastic web, with one or more fingers.

The web is made of small bodies joined by damped springs.
"""
import cymunk
from cymunk import Vec2d
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Mesh, Point
from kivy.metrics import dp
from kivy.uix.widget import Widget

SPOKES = 20
CROSSINGS = 101
STEPS = 10
# Only shapes in this layer can be grabbed
WEB_LAYER = 0b10


class Web(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -dp(900)
        self.space.damping = 0.999
        self.springs = []
        self.anchors = []
        self.build_web(Vec2d(Window.center), min(Window.size))

        with self.canvas:
            Color(0.8, 0.8, 0.8)
            self.mesh = Mesh(
                mode='lines', indices=list(range(len(self.springs) * 2)))
            Color(1, 0, 1)
            Point(points=[n for body in self.anchors for n in body.position],
                  pointsize=dp(3))
        Clock.schedule_interval(self.update, 1 / 60)

    def build_web(self, center, size):
        middle = self.add_crossing(center)
        crossings = []
        distance = 0.3
        for i in range(CROSSINGS):
            # Move outwards in a spiral, sagging between every fourth spoke
            distance = (distance + 1 / 18) ** 1.005
            sag = (0.8, 0, -0.2, 0)[i % 4] * distance ** 2.8 / 100
            offset = Vec2d(size / 24 * (distance + sag), 0)
            offset.rotate_degrees(i * 360 / SPOKES)
            crossings.append(self.add_crossing(center + offset))

        for body in crossings[:SPOKES]:
            self.add_spring(middle, body)
        for i, body in enumerate(crossings):
            for other in crossings[i + 1:i + 2] + crossings[i + SPOKES:][:1]:
                self.add_spring(body, other)

        for body in crossings[-17::4]:
            anchor = cymunk.Body()
            anchor.position = body.position
            self.anchors.append(anchor)
            self.space.add(cymunk.DampedSpring(
                anchor, body, (0, 0), (0, 0), 0, 20000, 100))

    def add_crossing(self, position):
        body = cymunk.Body(1, 1)
        body.position = position
        shape = cymunk.Circle(body, dp(15))
        shape.layers = WEB_LAYER
        shape.group = 1     # shapes in the same group don't collide
        self.space.add(body, shape)
        return body

    def add_spring(self, a, b):
        length = a.position.get_distance(b.position) * 0.9
        spring = cymunk.DampedSpring(
            a, b, (0, 0), (0, 0), length, 5000, 100)
        spring.max_bias = dp(1000)
        self.springs.append(spring)
        self.space.add(spring)

    def on_touch_down(self, touch):
        shape = self.space.nearest_point_query_nearest(
            Vec2d(touch.pos), dp(20), layers=WEB_LAYER)
        if shape is None:
            return False
        finger = cymunk.Body()
        finger.position = touch.pos
        spring = cymunk.DampedSpring(
            finger, shape.body, (0, 0), (0, 0), 0, 10000, 100)
        self.space.add(spring)
        touch.ud['web'] = finger, spring
        touch.grab(self)
        return True

    def on_touch_move(self, touch):
        if touch.grab_current is self:
            finger, _ = touch.ud['web']
            finger.position = touch.pos

    def on_touch_up(self, touch):
        if touch.grab_current is self:
            _, spring = touch.ud['web']
            self.space.remove(spring)
            touch.ungrab(self)

    def update(self, dt):
        for _ in range(STEPS):
            self.space.step(1 / 60 / STEPS)
        vertices = []
        for spring in self.springs:
            for x, y in (spring.a.position, spring.b.position):
                vertices += x, y, 0, 0
        self.mesh.vertices = vertices


class SpiderwebApp(App):
    def build(self):
        return Web()


if __name__ == '__main__':
    SpiderwebApp().run()
