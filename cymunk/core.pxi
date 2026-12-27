'''The small tools of Cymunk: vectors, boxes, what the space tells you about a
collision, and functions that work out how hard it is to spin something.'''

import math
import operator

#: Version of Cymunk
__version__ = '0.1'

X, Y = 0, 1

# init the library, whatever we will do.
cpInitChipmunk()

def moment_for_circle(mass, inner_radius, outer_radius, offset=(0, 0)):
    '''Work out the moment of a circle: how hard it is to spin.

    Args:
        mass (number): how heavy it is.
        inner_radius (number): 0 for a full circle. For a ring, the size of
            the hole.
        outer_radius (number): from the middle to the edge.
        offset (tuple): how far the circle is from the middle of the body.

    Returns:
        number: the moment, for `Body(mass, moment)`.
    '''
    return cpMomentForCircle(mass, inner_radius, outer_radius, cpv(offset[0], offset[1]))


def moment_for_segment(mass, a, b):
    '''Work out the moment of a line: how hard it is to spin.

    Args:
        mass (number): how heavy it is.
        a (Vec2d): where the line starts. A tuple doesn't work here.
        b (Vec2d): where the line ends.

    Returns:
        number: the moment, for `Body(mass, moment)`.
    '''
    return cpMomentForSegment(mass, cpv(a.x, a.y), cpv(b.x, b.y))


def moment_for_poly(mass, vertices,  offset=(0, 0)):
    '''Work out the moment of a polygon: how hard it is to spin.

    Args:
        mass (number): how heavy it is.
        vertices (list): its corners, such as `[(0, 0), (0, 10), (10, 0)]`.
        offset (tuple): how far the polygon is from the middle of the body.

    Returns:
        number: the moment, for `Body(mass, moment)`.
    '''
    vertcount = len(vertices)
    cdef cpVect * cverts
    cverts = <cpVect *>malloc(sizeof(cpVect) * vertcount)
    for (i, vertex) in enumerate(vertices):
        cverts[i] = cpv(vertex[0], vertex[1])
    return cpMomentForPoly(mass, vertcount, cverts, cpv(offset[0], offset[1]))


def moment_for_box(mass, width, height):
    '''Work out the moment of a box: how hard it is to spin.

    Args:
        mass (number): how heavy it is.
        width (number): from left to right.
        height (number): from bottom to top.

    Returns:
        number: the moment, for `Body(mass, moment)`.
    '''
    return cpMomentForBox(mass, width, height)

def enable_segment_to_segment_collisions():
    '''Let lines bump into other lines. Without this, a `Segment` goes
    straight through another `Segment`. Call it once, before you make a
    space.'''
    cpEnableSegmentToSegmentCollisions()

def reset_shapeid_counter():
    '''Start counting shapes from 0 again.

    Every new shape gets a number, and the numbers decide which collision
    is handled first. Call this before you fill a new space, if the same
    start always has to give exactly the same result. Don't call it while a
    space still has shapes: two shapes with the same number get mixed up.'''
    cpResetShapeIdCounter()


def is_clockwise(points): 
    '''Check in which order the corners of a polygon go around.

    Args:
        points (list): the corners, such as `[(0, 0), (0, 10), (10, 0)]`.

    Returns:
        bool: True if they go around like the hands of a clock.
    '''
    a = 0
    i, j = 0, 0
    for i in range(len(points)):
        j = i + 1
        if j == len(points): j = 0
        a += points[i][X]*points[j][Y] - points[i][Y]*points[j][X]
    return a <= 0 #or is it the other way around?


cdef class Vec2d:
    '''Two numbers that belong together, x and y: a place, a speed or a
    direction.

    Make one with `Vec2d(3, 4)` or `Vec2d((3, 4))`. You can add, subtract,
    multiply and divide it, with another `Vec2d`, a tuple or a number:

    .. code-block:: python

        a = Vec2d(3, 4)
        a + (1, 1)      # Vec2d(4, 5)
        a * 2           # Vec2d(6, 8)
        x, y = a        # x is 3, and y is 4

    A variable such as `body.position` gives you a copy. To move the body,
    set the whole position: `body.position = 10, 20`. Changing
    `body.position.x` does nothing.
    '''

    def __cinit__(self, x, y=None):
        if y is None:
            self.v = cpv(x[0], x[1])
        else:
            self.v = cpv(x, y)

    @property
    def x(self):
        '''number: from left to right.'''
        return self.v.x

    @x.setter
    def x(self, value):
        self.v.x = value

    @property
    def v(self):
        '''dict: both numbers, as `{'x': 3.0, 'y': 4.0}`. In Cython it is the
        `cpVect` of Chipmunk.'''
        return self.v

    @property
    def y(self):
        '''number: from bottom to top.'''
        return self.v.y

    @y.setter
    def y(self, value):
        self.v.y = value

    def __getitem__(self, index):
        if index == 0:
            return self.v.x
        elif index == 1:
            return self.v.y
        raise IndexError('Invalid index %r, must be 0 or 1' % index)

    def __setitem__(self, index, value):
        if index == 0:
            self.v.x = value
        elif index == 1:
            self.v.y = value
        else:
            raise IndexError('Invalid index %r, must be 0 or 1' % index)

    def __len__(self):
        return 2

    def __repr__(self):
        return '<cymunk.Vec2d x=%f y=%f>' % (self.v.x, self.v.y)

    # Comparison
    def __eq__(self, other):
        if hasattr(other, "__getitem__") and len(other) == 2:
            return self.x == other[0] and self.y == other[1]
        return False

    def __ne__(self, other):
        return not self == other

    def __bool__(self):
        return self.x != 0.0 or self.y != 0.0

    # Generic operator handlers
    def _o2(self, other, f):
        "Any two-operator operation where the left operand is a Vec2d"
        if isinstance(other, Vec2d):
            return Vec2d(f(self.x, other.x),
                         f(self.y, other.y))
        elif (hasattr(other, "__getitem__")):
            return Vec2d(f(self.x, other[0]),
                         f(self.y, other[1]))
        else:
            return Vec2d(f(self.x, other),
                         f(self.y, other))

    def _r_o2(self, other, f):
        "Any two-operator operation where the right operand is a Vec2d"
        if isinstance(other, Vec2d):
            return Vec2d(f(other.x, self.x),
                         f(other.y, self.y))
        elif (hasattr(other, "__getitem__")):
            return Vec2d(f(other[0], self.x),
                         f(other[1], self.y))
        else:
            return Vec2d(f(other, self.x),
                         f(other, self.y))

    def _io(self, other, f):
        "inplace operator"
        if (hasattr(other, "__getitem__")):
            self.x = f(self.x, other[0])
            self.y = f(self.y, other[1])
        else:
            self.x = f(self.x, other)
            self.y = f(self.y, other)
        return self

    # Addition
    def __add__(self, other):
        return self._o2(other, operator.add)

    def __radd__(self, other):
        return self._r_o2(other, operator.add)

    def __iadd__(self, other):
        if isinstance(other, Vec2d):
            self.x += other.x
            self.y += other.y
        elif hasattr(other, "__getitem__"):
            self.x += other[0]
            self.y += other[1]
        else:
            self.x += other
            self.y += other
        return self

    # Subtraction
    def __sub__(self, other):
        return self._o2(other, operator.sub)

    def __rsub__(self, other):
        return self._r_o2(other, operator.sub)

    def __isub__(self, other):
        if isinstance(other, Vec2d):
            self.x -= other.x
            self.y -= other.y
        elif (hasattr(other, "__getitem__")):
            self.x -= other[0]
            self.y -= other[1]
        else:
            self.x -= other
            self.y -= other
        return self

    # Multiplication
    def __mul__(self, other):
        return self._o2(other, operator.mul)

    def __rmul__(self, other):
        return self._r_o2(other, operator.mul)

    def __imul__(self, other):
        if isinstance(other, Vec2d):
            self.x *= other.x
            self.y *= other.y
        elif (hasattr(other, "__getitem__")):
            self.x *= other[0]
            self.y *= other[1]
        else:
            self.x *= other
            self.y *= other
        return self

    # Division
    def __floordiv__(self, other):
        return self._o2(other, operator.floordiv)

    def __rfloordiv__(self, other):
        return self._r_o2(other, operator.floordiv)

    def __ifloordiv__(self, other):
        return self._io(other, operator.floordiv)

    def __truediv__(self, other):
        return self._o2(other, operator.truediv)

    def __rtruediv__(self, other):
        return self._r_o2(other, operator.truediv)

    def __itruediv__(self, other):
        return self._io(other, operator.truediv)

    # Modulo
    def __mod__(self, other):
        return self._o2(other, operator.mod)

    def __rmod__(self, other):
        return self._r_o2(other, operator.mod)
        
    def __imod__(self, other):
        return self._io(other, operator.mod)

    # Exponentation
    #def __pow__(self, other):
    #    return self._o2(other, operator.pow)
    #def __rpow__(self, other):
    #    return self._r_o2(other, operator.pow)

    # Unary operations
    def __neg__(self):
        return Vec2d(operator.neg(self.x), operator.neg(self.y))

    def __pos__(self):
        return Vec2d(operator.pos(self.x), operator.pos(self.y))

    def __abs__(self):
        return Vec2d(abs(self.x), abs(self.y))

    def __invert__(self):
        return Vec2d(-self.x, -self.y)

    # vectory functions
    def get_length_sqrd(self):
        '''Get the length times itself. This is faster than `length`, and
        enough to find out which of two vectors is longer.

        Returns:
            number: x times x, plus y times y.
        '''
        return self.x**2 + self.y**2

    def get_length(self):
        '''Get the length. It is the same as the variable `length`.

        Returns:
            number: how long the vector is.
        '''
        return math.sqrt(self.x**2 + self.y**2)

    @property
    def length(self):
        '''number: how long the vector is. Set it to make the vector longer or
        shorter, in the same direction. That raises a `ZeroDivisionError`
        if the length is 0, because then there is no direction.'''
        return self.get_length()

    @length.setter
    def length(self, value):
        length = self.get_length()
        self.x *= value/length
        self.y *= value/length

    def rotate(self, angle_radians):
        '''Turn this vector.

        Args:
            angle_radians (number): how far, in radians. More than 0 turns
                it to the left.
        '''
        cdef float x
        cdef float y
        cos = math.cos(angle_radians)
        sin = math.sin(angle_radians)
        x = self.v.x*cos - self.v.y*sin
        y = self.v.x*sin + self.v.y*cos
        self.v.x = x
        self.v.y = y

    def rotated(self, angle_radians):
        '''Get a turned copy. This vector stays the same.

        Args:
            angle_radians (number): how far, in radians. More than 0 turns
                it to the left.

        Returns:
            Vec2d: the turned copy.
        '''
        cdef float x
        cdef float y
        cos = math.cos(angle_radians)
        sin = math.sin(angle_radians)
        x = self.v.x*cos - self.v.y*sin
        y = self.v.x*sin + self.v.y*cos
        return Vec2d(x, y)

    def rotate_degrees(self, angle_degrees):
        '''Turn this vector.

        Args:
            angle_degrees (number): how far, in degrees. More than 0 turns
                it to the left.
        '''
        self.rotate(math.radians(angle_degrees))

    def rotated_degrees(self, angle_degrees):
        '''Get a turned copy. This vector stays the same.

        Args:
            angle_degrees (number): how far, in degrees. More than 0 turns
                it to the left.

        Returns:
            Vec2d: the turned copy.
        '''
        return self.rotated(math.radians(angle_degrees))

    def get_angle(self):
        '''Get the direction. It is the same as the variable `angle`.

        Returns:
            number: the angle in radians. 0 points to the right.
        '''
        if (self.get_length_sqrd() == 0):
            return 0
        return math.atan2(self.y, self.x)

    @property
    def angle(self):
        '''number: the direction, in radians. 0 points to the right, and pi /
        2 points up. Set it to turn the vector.'''
        return self.get_angle()

    @angle.setter
    def angle(self, angle):
        self.x = self.length
        self.y = 0
        self.rotate(angle)

    def get_angle_degrees(self):
        '''Get the direction. It is the same as the variable `angle_degrees`.

        Returns:
            number: the angle in degrees. 0 points to the right.
        '''
        return math.degrees(self.get_angle())

    @property
    def angle_degrees(self):
        '''number: the direction, in degrees. 0 points to the right, and 90
        points up. Set it to turn the vector.'''
        return self.get_angle_degrees()

    @angle_degrees.setter
    def angle_degrees(self, angle_degrees):
        self.angle = math.radians(angle_degrees)

    def get_angle_between(self, other):
        '''Find out how far to turn to point in the direction of another
        vector.

        Args:
            other (Vec2d or tuple): the other vector.

        Returns:
            number: the angle in radians. More than 0 is to the left.
        '''
        cross = self.x*other[1] - self.y*other[0]
        dot = self.x*other[0] + self.y*other[1]
        return math.atan2(cross, dot)

    def get_angle_degrees_between(self, other):
        '''Find out how far to turn to point in the direction of another
        vector.

        Args:
            other (Vec2d or tuple): the other vector.

        Returns:
            number: the angle in degrees. More than 0 is to the left.
        '''
        return math.degrees(self.get_angle_between(other))

    def normalized(self):
        '''Get a copy with the same direction and a length of 1. Multiply it
        by a speed, and something moves that fast in this direction.

        Returns:
            Vec2d: the copy. If the length is 0, it stays 0.
        '''
        length = self.length
        if length != 0:
            return self/length
        return Vec2d(self)

    def normalize_return_length(self):
        '''Make this vector 1 long, in the same direction.

        Returns:
            number: how long it was before.
        '''
        length = self.length
        if length != 0:
            self.x /= length
            self.y /= length
        return length

    def perpendicular(self):
        '''Get a copy that is turned to the left by 90 degrees.

        Returns:
            Vec2d: the copy, with the same length.
        '''
        return Vec2d(-self.y, self.x)

    def perpendicular_normal(self):
        '''Get a copy that is turned to the left by 90 degrees, with a length
        of 1.

        Returns:
            Vec2d: the copy. If the length is 0, it stays 0.
        '''
        length = self.length
        if length != 0:
            return Vec2d(-self.y/length, self.x/length)
        return Vec2d(self)

    def dot(self, other):
        '''Get the dot product. It is more than 0 if both vectors point in
        about the same direction, 0 if there are 90 degrees between them,
        and less than 0 if they point away from each other.

        Args:
            other (Vec2d or tuple): the other vector.

        Returns:
            number: x times the other x, plus y times the other y.
        '''
        return float(self.x*other[0] + self.y*other[1])

    def get_distance(self, other):
        '''Get how far it is to another point.

        Args:
            other (Vec2d or tuple): the other point.

        Returns:
            number: the distance.
        '''
        return math.sqrt((self.x - other[0])**2 + (self.y - other[1])**2)

    def get_dist_sqrd(self, other):
        '''Get the distance times itself. This is faster than `get_distance`,
        and enough to find out which of two points is closer.

        Args:
            other (Vec2d or tuple): the other point.

        Returns:
            number: the distance times the distance.
        '''
        return (self.x - other[0])**2 + (self.y - other[1])**2

    def projection(self, other):
        '''Get the part of this vector that points in the direction of another
        one, like its shadow on that line.

        Args:
            other (Vec2d): the other vector. A tuple doesn't work here.

        Returns:
            Vec2d: the shadow.
        '''
        other_length_sqrd = other[0]*other[0] + other[1]*other[1]
        projected_length_times_other_length = self.dot(other)
        return other*(projected_length_times_other_length/other_length_sqrd)

    def cross(self, other):
        '''Get the cross product. It is more than 0 if the other vector is to
        the left of this one, and less than 0 if it is to the right.

        Args:
            other (Vec2d or tuple): the other vector.

        Returns:
            number: x times the other y, minus y times the other x.
        '''
        return self.x*other[1] - self.y*other[0]

    @staticmethod
    def zero():
        '''Get a vector without a length.

        Returns:
            Vec2d: `Vec2d(0, 0)`.
        '''
        return Vec2d(0, 0)

    @staticmethod
    def unit():
        '''Get a vector that points up and is 1 long.

        Returns:
            Vec2d: `Vec2d(0, 1)`.
        '''
        return Vec2d(0, 1)

    @staticmethod
    def ones():
        '''Get a vector where both numbers are 1.

        Returns:
            Vec2d: `Vec2d(1, 1)`.
        '''
        return Vec2d(1, 1)


    # Extra functions, mainly for chipmunk
    def cpvrotate(self, other):
        '''Turn a copy by the angle of another vector. With
        `body.rotation_vector` this turns something as far as the body is
        turned, and it is faster than an angle.

        Args:
            other (Vec2d): the direction to turn by. It should be 1 long.

        Returns:
            Vec2d: the turned copy.
        '''
        return Vec2d(self.x*other.x - self.y*other.y, self.x*other.y + self.y*other.x)
    def cpvunrotate(self, other):
        '''Turn a copy back. It undoes `cpvrotate`.

        Args:
            other (Vec2d): the direction that it was turned by.

        Returns:
            Vec2d: the turned copy.
        '''
        return Vec2d(self.x*other.x + self.y*other.y, self.y*other.x - self.x*other.y)

cdef class Contact:
    '''One point where two shapes touch. You get these from `Arbiter.contacts`
    and from `Space.contacts`.'''

    cdef Vec2d _point
    cdef Vec2d _normal
    cdef float _dist

    def __cinit__(self, point, normal, dist):
        self._point = point
        self._normal = normal
        self._dist = dist

    def __repr__(self):
        return 'Contact(%r, %r, %r)' % (
            self.position, self.normal, self.distance)

    @property
    def position(self):
        '''Vec2d: where they touch, in the world.'''
        return self._point

    @property
    def normal(self):
        '''Vec2d: the direction from the first shape to the second one, with a
        length of 1.'''
        return self._normal

    @property
    def distance(self):
        '''number: how far apart the shapes are. It is less than 0 if they
        overlap: -2 means that they are 2 inside each other.'''
        return self._dist


cdef class BB:
    '''A box that is never turned, to ask the space what is inside it. BB
    stands for bounding box.

    .. code-block:: python

        space.bb_query(BB(0, 0, 100, 50))

    Args:
        l (number): its left side.
        b (number): its bottom.
        r (number): its right side.
        t (number): its top.
    '''

    def __cinit__(self, float l, float b, float r, float t):
        self._bb = cpBBNew(l, b, r, t)

    def __repr__(self):
        return 'BB(%s, %s, %s, %s)' % (self._bb.l, self._bb.b, self._bb.r, self._bb.t)

    # def __eq__(self, other):
    #     return self.l == other.l and self.b == other.b and \
    #         self.r == other.r and self.t == other.l

    #def __ne__(self, other):
    #    return not self.__eq__(other)

    #def intersects(self, other):
    #    return cpBBIntersects(self._bb, other._bb)

    #def contains(self, other):
    #    return cpBBContainsBB(self._bb, other._bb)

    #def contains_vect(self, v):
    #    return cpBBContainsVect(self._bb, cpv(v.x, v.y))

    #def merge(self, other):
    #    return BB(cpBBMerge(self._bb, other._bb))

    #def expand(self, v):
    #    return BB(cpBBExpand(self._bb, cpv(v.x, v.y)))

    @property
    def _bb(self):
        return self._bb

    @property
    def l(self):
        '''number: the left side.'''
        return self._bb.l

    @property
    def b(self):
        '''number: the bottom.'''
        return self._bb.b

    @property
    def r(self):
        '''number: the right side.'''
        return self._bb.r

    @property
    def t(self):
        '''number: the top.'''
        return self._bb.t

    #def clamp_vect(self, v):
    #    return cpBBClampVect(self._bb, cpv(v.x, v.y))

    #def wrap_vect(self, v):
    #    return cpBBWrapVect(self._bb, cpv(v.x, v.y))


cdef class Arbiter:
    '''What is known about two shapes that touch. The functions that you give
    to `Space.add_collision_handler` get one.

    Only use it inside that function. Afterwards the space throws it away,
    and looking at it can crash your program. If you need something later,
    copy it.'''

    cdef cpArbiter* _arbiter
    cdef Space _space
    cdef list _contacts

    def __cinit__(self, space):
        self._arbiter = NULL
        self._space = space
        self._contacts = None

    @property
    def contacts(self):
        '''list: the points where the shapes touch, as `Contact` objects.'''
        cdef int i
        cdef cpContactPointSet point_set
        cdef cpVect point, normal
        if self._contacts is None:
            point_set = cpArbiterGetContactPointSet(self._arbiter)
            self._contacts = []
            for i in range(point_set.count):
                point = cpArbiterGetPoint(self._arbiter, i)
                normal = cpArbiterGetNormal(self._arbiter, i)
                self._contacts.append(Contact(
                    Vec2d(point.x, point.y),
                    Vec2d(normal.x, normal.y),
                    cpArbiterGetDepth(self._arbiter, i)))
        return self._contacts

    @property
    def shapes(self):
        '''tuple: the two shapes. They are in the order of the collision types
        that you gave to `Space.add_collision_handler`.'''
        cdef cpShape* shapeA_p = NULL
        cdef cpShape* shapeB_p = NULL
        cpArbiterGetShapes(self._arbiter, &shapeA_p, &shapeB_p)
        a = self._space._get_shape(shapeA_p)
        b = self._space._get_shape(shapeB_p)
        return a, b

 
    @property
    def elasticity(self):
        '''number: how bouncy this collision is. It starts as the elasticity
        of one shape times that of the other. Set it in `pre_solve` to
        change it for this step.'''
        return self._arbiter.e

    @elasticity.setter
    def elasticity(self, value):
        self._arbiter.e = value

    @property
    def friction(self):
        '''number: how much the shapes grip. It starts as the friction of one
        shape times that of the other. Set it in `pre_solve` to change it
        for this step.'''
        return self._arbiter.u

    @friction.setter
    def friction(self, value):
        self._arbiter.u = value

    @property
    def velocity(self):
        '''dict: how the surfaces slide past each other because of
        `Shape.surface_velocity`, as `{'x': 0.0, 'y': 0.0}`. It is not the
        speed of the bodies.'''
        return self._arbiter.surface_vr

    @property
    def total_impulse(self):
        '''dict: how hard they hit, without friction, as
        `{'x': 0.0, 'y': 7.5}`. Only look at it in `post_solve`, because
        before that it isn't known.'''
        return cpArbiterTotalImpulse(self._arbiter)

    @property
    def total_impulse_with_friction(self):
        '''dict: how hard they hit, with friction, as `{'x': 0.0, 'y': 7.5}`.
        Only look at it in `post_solve`.'''
        return cpArbiterTotalImpulseWithFriction(self._arbiter)

    #property stamp:
    #    '''
    #    Time stamp of the arbiter. (from the space)
    #    '''
    #    def __get__(self):
    #        return self._arbiter.stamp

    @property
    def is_first_contact(self):
        '''bool: True in the step in which the shapes start to touch. This
        tells a new hit from two things that lie on each other.'''
        return cpArbiterIsFirstContact(self._arbiter)
    
    @property
    def total_ke(self):
        '''number: how much energy the collision took away. Only look at it in
        `post_solve`.'''
        return cpArbiterTotalKE(self._arbiter)

