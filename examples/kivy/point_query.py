"""Highlight the ball under the mouse or finger with a point query."""
from random import uniform

import cymunk
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse, Line
from kivy.metrics import dp
from kivy.uix.widget import Widget

RADIUS = dp(25)


class Game(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -dp(900)
        self.balls = {}
        self.pointer = 0, 0
        # A slope that ends in a wall
        points = [(dp(110), dp(280)), (dp(410), dp(246)), (dp(410), dp(343))]
        for a, b in zip(points, points[1:]):
            self.space.add_static(
                cymunk.Segment(self.space.static_body, a, b, dp(1)))
        with self.canvas:
            Line(points=[n for point in points for n in point], width=dp(1))
        with self.canvas.after:
            self.ring_color = Color(1, 0, 0, 0)
            self.ring = Line(width=dp(1.5))
        Window.bind(mouse_pos=self.on_mouse_pos)
        Clock.schedule_interval(self.add_ball, 1.5)
        Clock.schedule_interval(self.update, 1 / 60)

    def on_mouse_pos(self, window, pos):
        self.pointer = pos

    def on_touch_down(self, touch):
        self.pointer = touch.pos

    on_touch_move = on_touch_down

    def add_ball(self, dt):
        body = cymunk.Body(10, cymunk.moment_for_circle(10, 0, RADIUS))
        body.position = uniform(dp(135), dp(350)), dp(500)
        shape = cymunk.Circle(body, RADIUS)
        self.space.add(body, shape)
        with self.canvas:
            color = Color(0.4, 0.6, 1)
            ball = Ellipse(size=(RADIUS * 2, RADIUS * 2))
        self.balls[shape] = color, ball

    def remove_ball(self, shape):
        self.space.remove(shape, shape.body)
        for instruction in self.balls.pop(shape):
            self.canvas.remove(instruction)

    def update(self, dt):
        self.space.step(1 / 60)
        for shape, (_, ball) in list(self.balls.items()):
            x, y = shape.body.position
            ball.pos = x - RADIUS, y - RADIUS
            if y < -RADIUS:
                self.remove_ball(shape)

        shape = self.space.point_query_first(cymunk.Vec2d(self.pointer))
        self.ring_color.a = shape in self.balls
        if shape in self.balls:
            self.ring.circle = (*shape.body.position, RADIUS + dp(4))


class PointQueryApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    PointQueryApp().run()
