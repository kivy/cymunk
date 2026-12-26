'''Cymunk is a 2D physics library. It works out how things fall, bounce,
slide, roll and swing.

- `Space` is the world.
- `Body` is a thing that can move.
- `Circle`, `Segment`, `BoxShape` and `Poly` are the outlines of bodies.
- `PinJoint`, `PivotJoint`, `DampedSpring` and the other joints hold two
  bodies together.
- `Vec2d` is a place, a speed or a direction.

Use any units you like. In games, one unit is usually one pixel, and y
points up. Time is in seconds, and angles are in radians.'''

include "constraint.pxi"
include "core.pxi"
include "body.pxi"
include "shape.pxi"
include "space.pxi"

from types import ModuleType


# Pymunk API capability hook
# to emulate vec2d module
class Vec2dModule(ModuleType):
    '''The type of `cymunk.vec2d`, so that `from cymunk import vec2d` works as
    in Pymunk. Use `cymunk.Vec2d`.'''

    pass

vec2d = Vec2dModule('cymunk.vec2d')
vec2d.Vec2d = Vec2d


# Pymunk API capability hook
# to emulate constraint module
class ConstraintsModule(ModuleType):
    '''The type of `cymunk.constraint`, so that
    `from cymunk import constraint` works as in Pymunk. The joints are also
    in `cymunk` itself.'''

    pass

constraint = ConstraintsModule('cymunk.constraint')
constraint.Constraint = Constraint
constraint.PivotJoint = PivotJoint
constraint.PinJoint = PinJoint
constraint.GrooveJoint = GrooveJoint
constraint.SlideJoint = SlideJoint
constraint.DampedSpring = DampedSpring
constraint.DampedRotarySpring = DampedRotarySpring
constraint.RotaryLimitJoint = RotaryLimitJoint
constraint.GearJoint = GearJoint
