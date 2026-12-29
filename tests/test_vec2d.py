import math

import cymunk as cy
import pytest
from cymunk import Vec2d

def test_vec2d():
    v = cy.Vec2d(1, 2)
    assert(v is not None)
    assert(v.x == 1)
    assert(v.y == 2)
    assert(v[0] == 1)
    assert(v[1] == 2)

    v.x = 3
    v.y = 4
    assert(v.x == 3)
    assert(v.y == 4)
    assert(v[0] == 3)
    assert(v[1] == 4)

    v[0] = 5
    assert(v.x == 5)
    assert(v.y == 4)
    assert(v[0] == 5)
    assert(v[1] == 4)

    v[1] = 6
    assert(v.x == 5)
    assert(v.y == 6)
    assert(v[0] == 5)
    assert(v[1] == 6)
    
    assert v == (5,6)
    assert (5,6) == v
    assert v != (3,6)
    assert (3,6) != v


def test_vec2d_magic_math():
    import operator
    params = (
            (cy.Vec2d(2.1, 7), 3.2),
            (cy.Vec2d(2.3, 7), (3., 5.7)),
            (cy.Vec2d(-2.3, 7), cy.Vec2d(0.3, 5.7)),
        )
    ops = (
        operator.add, operator.sub, operator.mul,
        operator.floordiv, operator.truediv,
        operator.mod,
        )
    for left, right in params:
        tright = right if hasattr(right, '__getitem__') else (right, right)
        for op in ops:
            # test op(left, right)
            msg = "%s( %s , %s )" % (op.__name__, left, right)
            tres = (op(left.x, tright[0]), op(left.y, tright[1]))
            res = op(left, right)
            assert tuple(res) == pytest.approx(tres), msg
            # test op(right, left)
            msg = "%s( %s , %s )" % (op.__name__, right, left)
            tres = (op(tright[0], left.x), op(tright[1], left.y))
            res = op(right, left)
            assert tuple(res) == pytest.approx(tres), msg


def test_vec2d_magic_math_inplace():
    import operator
    params = (
            (cy.Vec2d(2.1, 7), 3.2),
            (cy.Vec2d(2.3, 7), (3., 5.7)),
            (cy.Vec2d(-2.3, 7), cy.Vec2d(0.3, 5.7))
        )
    ops = (
        operator.iadd, operator.isub, operator.imul,
        operator.ifloordiv, operator.itruediv,
        operator.imod
        )
    for left, right in params:
        tright = right if hasattr(right, '__getitem__') else (right, right)
        for op in ops:
            left = cy.Vec2d(left)
            tres = (op(left.x, tright[0]), op(left.y, tright[1]))
            op(left, right)
            msg = "%s( %s , %s )" % (op.__name__, left, right)
            assert tuple(left) == pytest.approx(tres), msg


def test_vec2d_magic_unary():
    import operator
    assert tuple(operator.neg(cy.Vec2d(-1,1))) == pytest.approx((1,-1))
    assert tuple(operator.pos(cy.Vec2d(-1,1))) == pytest.approx((-1,1))
    assert tuple(operator.abs(cy.Vec2d(-1,1))) == pytest.approx((1,1))


def test_vec2d_indexerror():
    v = cy.Vec2d(1, 2)
    with pytest.raises(IndexError):
        v[2] = 1


def test_vec2d_compare():
    v = cy.Vec2d(1, 2)
    for other in (cy.Vec2d(1, 2), (1, 2), [1, 2]):
        assert v == other and other == v
        assert not v != other and not other != v
    for other in (cy.Vec2d(1, 3), (1, 2, 3), 1, None, 'ab'):
        assert v != other and other != v
        assert not v == other and not other == v
    with pytest.raises(TypeError):
        v < cy.Vec2d(3, 4)


def test_vec2d_length_and_angle():
    v = cy.Vec2d(3, 4)
    assert v.length == 5
    v.length = 10
    assert tuple(v) == pytest.approx((6, 8))
    v.angle_degrees = 90
    assert tuple(v) == pytest.approx((0, 10), abs=1e-5)
    assert v.angle_degrees == pytest.approx(90)


def near(vector, x, y):
    return (vector.x, vector.y) == pytest.approx((x, y), abs=1e-5)


def test_vec2d_turn():
    v = Vec2d(10, 0)
    assert near(v.rotated(math.pi / 2), 0, 10)
    assert near(v.rotated_degrees(180), -10, 0)
    assert near(v, 10, 0)
    v.rotate_degrees(90)
    assert near(v, 0, 10)
    v.rotate(math.pi / 2)
    assert near(v, -10, 0)
    v.angle_degrees = 90
    assert near(v, 0, 10)


def test_vec2d_angle_between():
    right = Vec2d(1, 0)
    assert right.get_angle_degrees_between((0, 5)) == pytest.approx(90)
    assert right.get_angle_degrees_between((0, -5)) == pytest.approx(-90)
    assert right.get_angle_between(Vec2d(1, 1)) == pytest.approx(math.pi / 4)
    assert Vec2d(0, 0).angle == 0


def test_vec2d_normalized():
    v = Vec2d(3, 4)
    assert near(v.normalized(), .6, .8)
    assert near(v.perpendicular(), -4, 3)
    assert near(v.perpendicular_normal(), -.8, .6)
    assert v == (3, 4)
    assert v.normalize_return_length() == pytest.approx(5)
    assert near(v, .6, .8)
    zero = Vec2d(0, 0)
    assert zero.normalized() == zero.perpendicular_normal() == (0, 0)
    assert zero.normalize_return_length() == 0


def test_vec2d_products():
    v = Vec2d(3, 4)
    assert v.dot((2, 1)) == 10
    assert v.cross((2, 1)) == -5
    assert near(v.projection(Vec2d(10, 0)), 3, 0)
    assert v.get_distance((0, 0)) == 5
    assert v.get_dist_sqrd(Vec2d(3, 1)) == 9


def test_vec2d_rotate_by_a_vector():
    v, direction = Vec2d(3, 4), Vec2d(1, 0).rotated(.7)
    turned = v.cpvrotate(direction)
    expected = v.rotated(.7)
    assert near(turned, expected.x, expected.y)
    assert near(turned.cpvunrotate(direction), 3, 4)


def test_vec2d_ready_made():
    assert Vec2d.zero() == (0, 0)
    assert Vec2d.unit() == (0, 1)
    assert Vec2d.ones() == (1, 1)
