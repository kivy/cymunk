import gc
import subprocess
import sys
import weakref

import cymunk as cy
import pytest

ZERO = (0, 0)
JOINTS = {
    'GrooveJoint': (ZERO, (5, 0), ZERO),
    'PinJoint': (ZERO, ZERO),
    'PivotJoint': (ZERO, ZERO),
    'SlideJoint': (ZERO, ZERO, 1, 20),
    'DampedSpring': (ZERO, ZERO, 10, 5, 1),
    'DampedRotarySpring': (0, 5, 1),
    'RotaryLimitJoint': (-1, 1),
    'GearJoint': (0, 1),
}


def make_joint(name):
    a, b = cy.Body(1, 1), cy.Body(1, 1)
    b.position = 10, 0

    # A Python class, because the built-in ones can't be weakly referenced
    class Joint(getattr(cy, name)):
        pass
    return a, b, Joint(a, b, *JOINTS[name])


@pytest.mark.parametrize('name', sorted(JOINTS))
def test_joint_is_freed(name):
    a, b, joint = make_joint(name)
    space = cy.Space()
    space.add(a, b, joint)
    ref = weakref.ref(joint)
    del joint
    space.step(1 / 60.)
    gc.collect()
    assert ref() is not None    # the space still uses it

    space.remove(ref())
    gc.collect()
    assert ref() is None
    space.step(1 / 60.)


def test_joint_callbacks():
    calls = []
    space = cy.Space()
    for name in ('PinJoint', 'PivotJoint'):
        a, b, joint = make_joint(name)
        joint.pre_solve = lambda joint, space, name=name: calls.append(
            ('pre', name, joint, space))
        joint.post_solve = lambda joint, space, name=name: calls.append(
            ('post', name, joint, space))
        space.add(a, b, joint)
    space.step(1 / 60.)
    pin, pivot = space.constraints
    assert calls == [
        ('pre', 'PinJoint', pin, space), ('pre', 'PivotJoint', pivot, space),
        ('post', 'PinJoint', pin, space), ('post', 'PivotJoint', pivot, space)]


@pytest.mark.skipif(sys.platform in ('android', 'ios'),
                    reason="phones can't start another Python")
def test_exit_with_joints():
    code = '''
import cymunk as cy
a, b = cy.Body(1, 1), cy.Body(1, 1)
b.position = 10, 0
joint = cy.PinJoint(a, b, (0, 0), (0, 0))
space = cy.Space()
space.add(a, b, joint)
space.step(1 / 60.)
'''
    result = subprocess.run(
        [sys.executable, '-c', code], capture_output=True, text=True)
    assert (result.returncode, result.stderr) == (0, '')


def test_joint_callbacks_can_be_read():
    a, b, joint = make_joint('PinJoint')
    assert joint.pre_solve is None and joint.post_solve is None

    def callback(joint, space):
        pass
    joint.pre_solve = callback
    assert joint.pre_solve is callback and joint.post_solve is None


def test_infinite_mass():
    # Not the same object as the string that body.pxi compares it with
    infinite = ''.join(['I', 'N', 'F'])
    body = cy.Body(infinite, infinite)
    assert body.mass == body.moment == float('inf')
    assert not body.is_static


def test_groove_can_be_turned():
    space = cy.Space()
    space.gravity = 0, -100
    body = cy.Body(1, 100)
    space.add(body)
    joint = cy.GrooveJoint(space.static_body, body, (-50, 0), (50, 0), ZERO)
    space.add(joint)
    joint.groove_a = 0, 50
    joint.groove_b = 0, -50
    for _ in range(240):
        space.step(1 / 120)
    assert tuple(body.position) == pytest.approx((0, -50), abs=.5)
