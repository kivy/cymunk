"""Tap to kick the ball, and collect all the coins."""
from random import randint

import cymunk
from cymunk import Vec2d
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse, Line
from kivy.uix.label import Label
from kivy.uix.widget import Widget

BALL, COIN = 1, 2


class Game(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -600
        self.space.add_collision_handler(BALL, COIN, begin=self.touch_coin)
        w, h = Window.size
        for a, b in (((0, 0), (w, 0)), ((0, h), (w, h)),
                     ((0, 0), (0, h)), ((w, 0), (w, h)),
                     ((w * 0.1, h * 0.4), (w * 0.4, h * 0.3)),
                     ((w * 0.6, h * 0.5), (w * 0.9, h * 0.6))):
            self.add_wall(a, b)

        self.coins = {}
        for _ in range(10):
            self.add_coin(randint(50, int(w) - 50), randint(50, int(h) - 50))
        self.add_ball(w / 2, h / 2)
        self.label = Label(center=(w / 2, h - 40), font_size=30)
        self.add_widget(self.label)
        Clock.schedule_interval(self.update, 1 / 60)

    def add_wall(self, a, b):
        wall = cymunk.Segment(self.space.static_body, a, b, 5)
        wall.elasticity = 0.6
        wall.friction = 0.5
        self.space.add_static(wall)
        with self.canvas:
            Color(0.5, 0.5, 0.6)
            Line(points=(*a, *b), width=5)

    def add_coin(self, x, y):
        coin = cymunk.Circle(self.space.static_body, 15, (x, y))
        coin.collision_type = COIN
        coin.sensor = True
        self.space.add_static(coin)
        with self.canvas:
            Color(1, 0.8, 0.1)
            self.coins[coin] = Ellipse(pos=(x - 15, y - 15), size=(30, 30))

    def add_ball(self, x, y):
        self.body = cymunk.Body(1, cymunk.moment_for_circle(1, 0, 20))
        self.body.position = x, y
        shape = cymunk.Circle(self.body, 20)
        shape.collision_type = BALL
        shape.elasticity = 0.8
        shape.friction = 0.5
        self.space.add(self.body, shape)
        with self.canvas:
            Color(0.2, 0.6, 1)
            self.picture = Ellipse(size=(40, 40))

    def on_touch_down(self, touch):
        way = Vec2d(touch.pos) - self.body.position
        self.body.apply_impulse(way * 2)
        return True

    def touch_coin(self, space, arbiter):
        ball, coin = arbiter.shapes
        space.add_post_step_callback(self.remove_coin, coin)
        return True

    def remove_coin(self, space, coin):
        space.remove_static(coin)
        self.canvas.remove(self.coins.pop(coin))

    def update(self, dt):
        self.space.step(1 / 60)
        x, y = self.body.position
        self.picture.pos = x - 20, y - 20
        self.label.text = f'{len(self.coins)} coins left'
        if not self.coins:
            self.label.text = 'You win!'


class CoinsApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    CoinsApp().run()
