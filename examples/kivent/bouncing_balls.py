"""Tap or drag to pour bouncing balls.

The same idea as the Kivy example, but KivEnt moves and draws the balls in
compiled code, so there can be many more of them. It needs KivEnt's core and
cymunk modules.
"""
from os.path import abspath, dirname, join
from random import randint, uniform

import cymunk
import kivent_core
import kivent_cymunk
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.core.window import Window
from kivy.lang import Builder
from kivy.metrics import dp
from kivy.properties import NumericProperty
from kivy.uix.widget import Widget

ASSETS = join(dirname(dirname(abspath(__file__))), 'assets')
SHADER = join(ASSETS, 'positioncolorrotateshader.glsl')
RADIUS = dp(6)
MAX_BALLS = 2000

texture_manager.load_image(join(ASSETS, 'circle.png'))

Builder.load_string('''
#:import SHADER __main__.SHADER

<Game>:
    gameworld: gameworld
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 5000}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general']
        ColorSystem:
            gameworld: gameworld
            zones: ['general']
        RotateColorRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: SHADER
        CymunkPhysics:
            id: physics
            gameworld: gameworld
            zones: ['general']
            gravity: 0, -900
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    Label:
        text: 'balls: %d' % root.count
        size: self.texture_size
        pos: dp(10), root.height - self.height - dp(10)
''')


class Game(Widget):
    count = NumericProperty(0)

    def on_kv_post(self, base_widget):
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'color', 'rotate_color_renderer',
             'cymunk_physics'],
            callback=self.init_game)

    def init_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['rotate_color_renderer'])
        self.gameworld.state = 'main'
        self.add_walls()

    def add_walls(self):
        # Walls that aren't drawn can be added to the Cymunk space directly
        space = self.ids.physics.space
        w, h = Window.size
        for a, b in (((0, -50), (w, -50)), ((-50, 0), (-50, h * 9)),
                     ((w + 50, 0), (w + 50, h * 9))):
            wall = cymunk.Segment(space.static_body, a, b, 50)
            wall.elasticity = 0.8
            space.add_static(wall)

    def add_ball(self, position):
        shape = {
            'shape_type': 'circle', 'elasticity': 0.6, 'friction': 0.5,
            'collision_type': 1, 'shape_info': {
                'inner_radius': 0, 'outer_radius': RADIUS, 'mass': 1,
                'offset': (0, 0)}}
        self.gameworld.init_entity({
            'position': position,
            'rotate': 0,
            'color': (randint(80, 255), randint(80, 255), 60, 255),
            'rotate_color_renderer': {
                'texture': 'circle', 'size': (RADIUS * 2, RADIUS * 2)},
            'cymunk_physics': {
                'main_shape': 'circle', 'mass': 1, 'position': position,
                'velocity': (0, 0), 'angle': 0, 'angular_velocity': 0,
                'col_shapes': [shape]},
        }, ['position', 'rotate', 'color', 'rotate_color_renderer',
            'cymunk_physics'])
        self.count += 1

    def on_touch_down(self, touch):
        for _ in range(min(20, MAX_BALLS - self.count)):
            self.add_ball((touch.x + uniform(-1, 1) * dp(40),
                           touch.y + uniform(-1, 1) * dp(40)))
        return True

    on_touch_move = on_touch_down


class BouncingBallsApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    BouncingBallsApp().run()
