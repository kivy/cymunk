
import math
import operator

#: Version of Cymunk
__version__ = '0.1'

X, Y = 0, 1

# init the library, whatever we will do.
cpInitChipmunk()

def moment_for_circle(mass, inner_radius, outer_radius, offset=(0, 0)):
    '''
    Calculate the moment of inertia for a circle
    '''
    return cpMomentForCircle(mass, inner_radius, outer_radius, cpv(offset[0], offset[1]))


def moment_for_segment(mass, a, b):
    '''
    Calculate the moment of inertia for a segment
    '''
    return cpMomentForSegment(mass, cpv(a.x, a.y), cpv(b.x, b.y))


def moment_for_poly(mass, vertices,  offset=(0, 0)):
    vertcount = len(vertices)
    cdef cpVect * cverts
    cverts = <cpVect *>malloc(sizeof(cpVect) * vertcount)
    for (i, vertex) in enumerate(vertices):
        cverts[i] = cpv(vertex[0], vertex[1])
    return cpMomentForPoly(mass, vertcount, cverts, cpv(offset[0], offset[1]))


def moment_for_box(mass, width, height):
    '''
    Calculate the moment of inertia for a box
    '''
    return cpMomentForBox(mass, width, height)

def enable_segment_to_segment_collisions():
    '''
    Enable segment to segment collisions
    '''
    cpEnableSegmentToSegmentCollisions()

def reset_shapeid_counter():
    '''
    Reset the internal shape counter

    cymunk keeps a counter so that every new shape is given a unique hash value
    to be used in the spatial hash. Because this affects the order in which the
    collisions are found and handled, you should reset the shape counter every
    time you populate a space with new shapes. If you don't, there might be
    (very) slight differences in the simulation.
    '''
    cpResetShapeIdCounter()


def is_clockwise(points): 
    """
    Check if the points given forms a clockwise polygon
    
    :return: True if the points forms a clockwise polygon
    """
    a = 0
    i, j = 0, 0
    for i in range(len(points)):
        j = i + 1
        if j == len(points): j = 0
        a += points[i][X]*points[j][Y] - points[i][Y]*points[j][X]
    return a <= 0 #or is it the other way around?


cdef class Vec2d:

    def __cinit__(self, x, y=None):
        if y is None:
            self.v = cpv(x[0], x[1])
        else:
            self.v = cpv(x, y)

    @property
    def x(self):
        return self.v.x

    @x.setter
    def x(self, value):
        self.v.x = value

    @property
    def v(self):
        return self.v

    @property
    def y(self):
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
        """Get the squared length of the vector.
        It is more efficent to use this method instead of first call
        get_length() or access .length and then do a sqrt().

        :return: The squared length
        """
        return self.x**2 + self.y**2

    def get_length(self):
        """Get the length of the vector.

        :return: The length
        """
        return math.sqrt(self.x**2 + self.y**2)

    @property
    def length(self):
        """Gets or sets the magnitude of the vector"""
        return self.get_length()

    @length.setter
    def length(self, value):
        length = self.get_length()
        self.x *= value/length
        self.y *= value/length

    def rotate(self, angle_radians):
        """Rotate the vector by angle_radians radians."""
        cdef float x
        cdef float y
        cos = math.cos(angle_radians)
        sin = math.sin(angle_radians)
        x = self.v.x*cos - self.v.y*sin
        y = self.v.x*sin + self.v.y*cos
        self.v.x = x
        self.v.y = y

    def rotated(self, angle_radians):
        """Create and return a new vector by rotating this vector by
        angle_radians radians.

        :return: Rotated vector
        """
        cdef float x
        cdef float y
        cos = math.cos(angle_radians)
        sin = math.sin(angle_radians)
        x = self.v.x*cos - self.v.y*sin
        y = self.v.x*sin + self.v.y*cos
        return Vec2d(x, y)

    def rotate_degrees(self, angle_degrees):
        """Rotate the vector by angle_degrees degrees."""
        self.rotate(math.radians(angle_degrees))

    def rotated_degrees(self, angle_degrees):
        """Create and return a new vector by rotating this vector by
        angle_degrees degrees.

        :return: Rotade vector
        """
        return self.rotated(math.radians(angle_degrees))

    def get_angle(self):
        if (self.get_length_sqrd() == 0):
            return 0
        return math.atan2(self.y, self.x)

    @property
    def angle(self):
        """Gets or sets the angle (in radians) of a vector"""
        return self.get_angle()

    @angle.setter
    def angle(self, angle):
        self.x = self.length
        self.y = 0
        self.rotate(angle)

    def get_angle_degrees(self):
        return math.degrees(self.get_angle())

    @property
    def angle_degrees(self):
        """Gets or sets the angle (in degrees) of a vector"""
        return self.get_angle_degrees()

    @angle_degrees.setter
    def angle_degrees(self, angle_degrees):
        self.angle = math.radians(angle_degrees)

    def get_angle_between(self, other):
        """Get the angle between the vector and the other in radians

        :return: The angle
        """
        cross = self.x*other[1] - self.y*other[0]
        dot = self.x*other[0] + self.y*other[1]
        return math.atan2(cross, dot)

    def get_angle_degrees_between(self, other):
        """Get the angle between the vector and the other in degrees

        :return: The angle (in degrees)
        """
        return math.degrees(self.get_angle_between(other))

    def normalized(self):
        """Get a normalized copy of the vector
        Note: This function will return 0 if the length of the vector is 0.

        :return: A normalized vector
        """
        length = self.length
        if length != 0:
            return self/length
        return Vec2d(self)

    def normalize_return_length(self):
        """Normalize the vector and return its length before the normalization

        :return: The length before the normalization
        """
        length = self.length
        if length != 0:
            self.x /= length
            self.y /= length
        return length

    def perpendicular(self):
        return Vec2d(-self.y, self.x)

    def perpendicular_normal(self):
        length = self.length
        if length != 0:
            return Vec2d(-self.y/length, self.x/length)
        return Vec2d(self)

    def dot(self, other):
        """The dot product between the vector and other vector
            v1.dot(v2) -> v1.x*v2.x + v1.y*v2.y

        :return: The dot product
        """
        return float(self.x*other[0] + self.y*other[1])

    def get_distance(self, other):
        """The distance between the vector and other vector

        :return: The distance
        """
        return math.sqrt((self.x - other[0])**2 + (self.y - other[1])**2)

    def get_dist_sqrd(self, other):
        """The squared distance between the vector and other vector
        It is more efficent to use this method than to call get_distance()
        first and then do a sqrt() on the result.

        :return: The squared distance
        """
        return (self.x - other[0])**2 + (self.y - other[1])**2

    def projection(self, other):
        other_length_sqrd = other[0]*other[0] + other[1]*other[1]
        projected_length_times_other_length = self.dot(other)
        return other*(projected_length_times_other_length/other_length_sqrd)

    def cross(self, other):
        """The cross product between the vector and other vector
            v1.cross(v2) -> v1.x*v2.y - v2.y*v1.x

        :return: The cross product
        """
        return self.x*other[1] - self.y*other[0]

    @staticmethod
    def zero():
        """A vector of zero length"""
        return Vec2d(0, 0)

    @staticmethod
    def unit():
        """A unit vector pointing up"""
        return Vec2d(0, 1)

    @staticmethod
    def ones():
        """A vector where both x and y is 1"""
        return Vec2d(1, 1)


    # Extra functions, mainly for chipmunk
    def cpvrotate(self, other):
        """Uses complex multiplication to rotate this vector by the other. """
        return Vec2d(self.x*other.x - self.y*other.y, self.x*other.y + self.y*other.x)
    def cpvunrotate(self, other):
        """The inverse of cpvrotate"""
        return Vec2d(self.x*other.x + self.y*other.y, self.y*other.x - self.x*other.y)

cdef class Contact:
    '''
    Contact informations
    '''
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
        '''
        Contact position
        '''
        return self._point

    @property
    def normal(self):
        '''
        Contact normal
        '''
        return self._normal

    @property
    def distance(self):
        '''
        Contact distance
        '''
        return self._dist


cdef class BB:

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
        return self._bb.l

    @property
    def b(self):
        return self._bb.b

    @property
    def r(self):
        return self._bb.r

    @property
    def t(self):
        return self._bb.t

    #def clamp_vect(self, v):
    #    return cpBBClampVect(self._bb, cpv(v.x, v.y))

    #def wrap_vect(self, v):
    #    return cpBBWrapVect(self._bb, cpv(v.x, v.y))


cdef class Arbiter:
    '''
    Arbiters are collision pairs between shapes that are used with the collision
    callbacks.

    .. warning::

        Because arbiters are handled by the space you should never hold onto a
        reference to an arbiter as you don't know when it will be destroyed! Use
        them within the callback where they are given to you and then forget
        about them or copy out the information you need from them.
    '''

    cdef cpArbiter* _arbiter
    cdef Space _space
    cdef list _contacts

    def __cinit__(self, space):
        self._arbiter = NULL
        self._space = space
        self._contacts = None

    @property
    def contacts(self):
        '''
        Information on the contact points between the objects. Return [`Contact`]
        '''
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
        '''
        Shapes associated to the contact, in the same order as the collision
        callback
        '''
        cdef cpShape* shapeA_p = NULL
        cdef cpShape* shapeB_p = NULL
        cpArbiterGetShapes(self._arbiter, &shapeA_p, &shapeB_p)
        a = self._space._get_shape(shapeA_p)
        b = self._space._get_shape(shapeB_p)
        return a, b

 
    @property
    def elasticity(self):
        '''
        Elasticity
        '''
        return self._arbiter.e

    @elasticity.setter
    def elasticity(self, value):
        self._arbiter.e = value

    @property
    def friction(self):
        '''
        Friction
        '''
        return self._arbiter.u

    @friction.setter
    def friction(self, value):
        self._arbiter.u = value

    @property
    def velocity(self):
        '''
        Velocity
        '''
        return self._arbiter.surface_vr

    @property
    def total_impulse(self):
        '''
        Returns the impulse that was applied this step to resolve the collision
        '''
        return cpArbiterTotalImpulse(self._arbiter)

    @property
    def total_impulse_with_friction(self):
        '''
        Returns the impulse with friction that was applied this step to resolve the collision
        '''
        return cpArbiterTotalImpulseWithFriction(self._arbiter)

    #property stamp:
    #    '''
    #    Time stamp of the arbiter. (from the space)
    #    '''
    #    def __get__(self):
    #        return self._arbiter.stamp

    @property
    def is_first_contact(self):
        '''
        Returns true if this is the first step that an arbiter existed. You can
        use this from preSolve and postSolve to know if a collision between two
        shapes is new without needing to flag a boolean in your begin callback.
        '''
        return cpArbiterIsFirstContact(self._arbiter)
    
    @property
    def total_ke(self):
        """The amount of energy lost in a collision including static, but 
        not dynamic friction.
        
        This property should only be called from a post-solve, post-step"""
        return cpArbiterTotalKE(self._arbiter)

