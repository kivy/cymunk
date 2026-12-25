"""Tap to drop bouncing balls.

The smallest way to use Cymunk with Kivy: step the space on every frame, then
copy the position of each body to what is drawn on the canvas.
"""
import cymunk
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse
from kivy.uix.widget import Widget

RADIUS = 25


class Game(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -900
        w, h = Window.size
        # A floor and two side walls, just outside the window
        for a, b in (((0, -50), (w, -50)), ((-50, 0), (-50, h * 9)),
                     ((w + 50, 0), (w + 50, h * 9))):
            wall = cymunk.Segment(self.space.static_body, a, b, 50)
            wall.elasticity = 0.8
            self.space.add_static(wall)
        self.balls = []
        Clock.schedule_interval(self.update, 1 / 60)

    def on_touch_down(self, touch):
        body = cymunk.Body(
            1, cymunk.moment_for_circle(1, 0, RADIUS))
        body.position = touch.pos
        circle = cymunk.Circle(body, RADIUS)
        circle.elasticity = 0.8
        self.space.add(body, circle)
        with self.canvas:
            Color(1, 0.6, 0.2)
            ball = Ellipse(size=(RADIUS * 2, RADIUS * 2))
        self.balls.append((body, ball))
        return True

    def update(self, dt):
        self.space.step(1 / 60)
        for body, ball in self.balls:
            ball.pos = body.position.x - RADIUS, body.position.y - RADIUS


class BallApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    BallApp().run()
