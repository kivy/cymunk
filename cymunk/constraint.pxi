'''Joints: they hold two bodies together, like a rope, a hinge or a spring.'''

cdef void _call_constraint_presolve_func(cpConstraint *constraint,
    cpSpace *space) noexcept:
    py_space = <object><void *>space.data
    py_constraint = <Constraint><void *>constraint.data
    py_constraint._handlers['pre_solve'](py_constraint, py_space)

cdef void _call_constraint_postsolve_func(cpConstraint *constraint, 
    cpSpace *space) noexcept:
    py_space = <object><void *>space.data
    py_constraint = <Constraint><void *>constraint.data
    py_constraint._handlers['post_solve'](py_constraint, py_space)


cdef class Constraint:
    '''What all joints have in common. Don't make one of these. Use one of the
    joints built on it, such as `PinJoint`.

    A joint does nothing until you add it to the space:

    .. code-block:: python

        joint = PinJoint(a, b, (0, 0), (0, 0))
        space.add(joint)

    To hold something to the world, use `space.static_body` as one of the
    bodies. Give places as tuples, because most joints don't take a `Vec2d`
    or a list.
    '''

    # Not __init__, which the joints override without calling this one
    def __cinit__(self):
        self._constraint = NULL
        self._handlers = {}
        self.automanaged = 1

    def __dealloc__(self):
        if self.automanaged:
            cpConstraintFree(self._constraint)

    @property
    def max_force(self):
        '''number: how strong the joint is. It starts without a limit. With a
        limit, the joint gives way when something pulls harder.'''
        return self._constraint.maxForce

    @max_force.setter
    def max_force(self, f):
        self._constraint.maxForce = f
    
    @property
    def error_bias(self):
        '''number: how much of a mistake is left after one second, if the
        bodies were pulled out of place. A smaller number corrects it
        faster. It starts as 0.0018, which corrects a tenth of it 60 times
        a second.'''
        return self._constraint.errorBias

    @error_bias.setter
    def error_bias(self, error_bias):
        self._constraint.errorBias = error_bias
            
    @property
    def max_bias(self):
        '''number: the fastest that the joint can pull the bodies back into
        place. It starts without a limit.'''
        return self._constraint.maxBias

    @max_bias.setter
    def max_bias(self, max_bias):
        self._constraint.maxBias = max_bias
            
    @property
    def impulse(self):
        '''number: how hard the joint had to work in the last step. Use it to
        break a joint: remove it from the space when this gets too big.'''
        cdef float _res
        _res = cpConstraintGetImpulse(self._constraint)
        return _res
        
    @property
    def a(self):
        '''Body: the first of the two bodies.'''
        return self._a

    @property
    def b(self):
        '''Body: the second of the two bodies.'''
        return self._b

    @property
    def pre_solve(self):
        '''function: runs in every step, before the joint does its work, as
        `function(joint, space)`. None if there isn't one.'''
        return self._handlers.get('pre_solve')

    @pre_solve.setter
    def pre_solve(self, func):
        self._set_py_presolve_handler(func)
        if func is None:
            self._constraint.preSolve = NULL
        else:
            self._constraint.preSolve = _call_constraint_presolve_func

    @property
    def post_solve(self):
        '''function: runs in every step, after the joint did its work, as
        `function(joint, space)`. None if there isn't one.'''
        return self._handlers.get('post_solve')

    @post_solve.setter
    def post_solve(self, func):
        self._set_py_postsolve_handler(func)
        if func is None:
            self._constraint.postSolve = NULL
        else:
            self._constraint.postSolve = _call_constraint_postsolve_func

    def activate_bodies(self):
        '''Wake up both bodies. Do this after you change a joint, because
        sleeping bodies don't notice it.'''
        self._a.activate()
        self._b.activate()
    
    def _set_bodies(self, a, b):
        self._a = a
        self._b = b

    def _set_py_presolve_handler(self, presolve_func):
        self._handlers['pre_solve'] = presolve_func

    def _set_py_postsolve_handler(self, postsolve_func):
        self._handlers['post_solve'] = postsolve_func


cdef class GrooveJoint(Constraint):
    '''One body has a groove, like a rail, and a point of the other body
    slides along it. Use it for sliding doors.

    Args:
        a (Body): the body with the groove.
        b (Body): the body that slides.
        groove_a (tuple): where the groove starts, seen from the middle of
            `a`.
        groove_b (tuple): where the groove ends, seen from the middle of
            `a`.
        anchor2 (tuple): the point that slides, seen from the middle of
            `b`.
    '''

    def __init__(self, Body a, Body b, tuple groove_a, tuple groove_b, tuple anchor2):
        self._constraint = cpGrooveJointNew(a._body, b._body, cpv(groove_a[0], 
            groove_a[1]), cpv(groove_b[0], groove_b[1]), cpv(anchor2[0], anchor2[1]))
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._groovejoint = <cpGrooveJoint *>self._constraint

    @property
    def groove_a(self):
        '''dict: where the groove starts, as `{'x': 0.0, 'y': 0.0}`. Set it to
        a tuple. Don't turn the groove by changing its ends, because the
        body doesn't slide along it afterwards. Make a new joint instead.'''
        return self._groovejoint.grv_a

    @groove_a.setter
    def groove_a(self, tuple new_groove_a):
        self._groovejoint.grv_a = cpv(new_groove_a[0], new_groove_a[1])

    @property
    def groove_b(self):
        '''dict: where the groove ends, as `{'x': 0.0, 'y': 0.0}`. See
        `groove_a` before you change it.'''
        return self._groovejoint.grv_b

    @groove_b.setter
    def groove_b(self, tuple new_groove_b):
        self._groovejoint.grv_b = cpv(new_groove_b[0], new_groove_b[1])

    @property
    def anchor2(self):
        '''dict: the point of the second body that slides, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._groovejoint.anchr2

    @anchor2.setter
    def anchor2(self, tuple new_anchor):
        self._groovejoint.anchr2 = cpv(new_anchor[0], new_anchor[1])


cdef class PinJoint(Constraint):
    '''A stick between two bodies. They always stay as far apart as they were
    when you made the joint, so put them in the right places first.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        anchor1 (tuple): where the stick is fixed, seen from the middle of
            `a`.
        anchor2 (tuple): where the stick is fixed, seen from the middle of
            `b`.
    '''

    def __init__(self, Body a, Body b, tuple anchor1, tuple anchor2):
        self._constraint = cpPinJointNew(a._body, b._body, cpv(anchor1[0], 
            anchor1[1]), cpv(anchor2[0], anchor2[1]))
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._pinjoint = <cpPinJoint *>self._constraint

    @property
    def anchor1(self):
        '''dict: where the stick is fixed on the first body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple. The stick stays as long
        as it was.'''
        return self._pinjoint.anchr1

    @anchor1.setter
    def anchor1(self, tuple new_anchor):
        self._pinjoint.anchr1 = cpv(new_anchor[0], new_anchor[1])

    @property
    def anchor2(self):
        '''dict: where the stick is fixed on the second body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple. The stick stays as long
        as it was.'''
        return self._pinjoint.anchr2

    @anchor2.setter
    def anchor2(self, tuple new_anchor):
        self._pinjoint.anchr2 = cpv(new_anchor[0], new_anchor[1])


cdef class DampedSpring(Constraint):
    '''A spring between two bodies. It pulls them together when they are too
    far apart, and pushes them away when they are too close.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        anchor1 (tuple): where the spring is fixed, seen from the middle of
            `a`.
        anchor2 (tuple): where the spring is fixed, seen from the middle of
            `b`.
        rest_length (number): how long the spring wants to be.
        stiffness (number): how strong it is.
        damping (number): how fast it stops bouncing. With 0 it never
            stops.
    '''

    def __init__(self, Body a, Body b, tuple anchor1, 
        tuple anchor2, float rest_length, float stiffness, float damping):
        self._constraint = cpDampedSpringNew(a._body, b._body, cpv(anchor1[0], 
            anchor1[1]), cpv(anchor2[0], anchor2[1]), rest_length, stiffness,
            damping)
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._dampedspring = <cpDampedSpring *>self._constraint

    @property
    def anchor1(self):
        '''dict: where the spring is fixed on the first body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._dampedspring.anchr1

    @anchor1.setter
    def anchor1(self, tuple new_anchor):
        self._dampedspring.anchr1 = cpv(new_anchor[0], new_anchor[1])

    @property
    def anchor2(self):
        '''dict: where the spring is fixed on the second body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._dampedspring.anchr2

    @anchor2.setter
    def anchor2(self, tuple new_anchor):
        self._dampedspring.anchr2 = cpv(new_anchor[0], new_anchor[1])

    @property
    def rest_length(self):
        '''number: how long the spring wants to be.'''
        return self._dampedspring.restLength

    @rest_length.setter
    def rest_length(self, float new_rest_length):
        self._dampedspring.restLength = new_rest_length

    @property
    def stiffness(self):
        '''number: how strong the spring is.'''
        return self._dampedspring.stiffness

    @stiffness.setter
    def stiffness(self, float new_stiffness):
        self._dampedspring.stiffness = new_stiffness

    @property
    def damping(self):
        '''number: how fast the spring stops bouncing. With 0 it never stops.'''
        return self._dampedspring.damping

    @damping.setter
    def damping(self, float new_damping):
        self._dampedspring.damping = new_damping

cdef class DampedRotarySpring(Constraint):
    '''A spring that turns two bodies, like the one that closes a screen door.
    It doesn't hold them in the same place. For that, add a `PivotJoint`
    too.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        rest_angle (number): the angle it wants, in radians: the angle of
            `a` minus that of `b`.
        stiffness (number): how strong it is.
        damping (number): how fast it stops swinging. With 0 it never
            stops.
    '''

    def __init__(self, Body a, Body b, float rest_angle, float stiffness, 
        float damping):
        self._constraint = cpDampedRotarySpringNew(a._body, b._body, 
            rest_angle, stiffness,
            damping)
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._dampedspring = <cpDampedRotarySpring *>self._constraint

    @property
    def rest_angle(self):
        '''number: the angle that the spring wants, in radians: the angle of
        `a` minus that of `b`.'''
        return self._dampedspring.restAngle

    @rest_angle.setter
    def rest_angle(self, float new_rest_angle):
        self._dampedspring.restAngle = new_rest_angle

    @property
    def stiffness(self):
        '''number: how strong the spring is.'''
        return self._dampedspring.stiffness

    @stiffness.setter
    def stiffness(self, float new_stiffness):
        self._dampedspring.stiffness = new_stiffness

    @property
    def damping(self):
        '''number: how fast the spring stops swinging. With 0 it never stops.'''
        return self._dampedspring.damping

    @damping.setter
    def damping(self, float new_damping):
        self._dampedspring.damping = new_damping


cdef class RotaryLimitJoint(Constraint):
    '''Limits how far two bodies can turn against each other, like an elbow.
    It doesn't hold them in the same place. For that, add a `PivotJoint`
    too.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        min (number): the smallest angle, in radians: the angle of `b`
            minus that of `a`.
        max (number): the biggest angle.
    '''

    def __init__(self, Body a, Body b, float min, float max):
        self._constraint = cpRotaryLimitJointNew(a._body, b._body, min, max)
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._rotaryLimitJoint = <cpRotaryLimitJoint *>self._constraint

    @property
    def min(self):
        '''number: the smallest angle, in radians: the angle of `b` minus that
        of `a`.'''
        return self._rotaryLimitJoint.min

    @min.setter
    def min(self, float new_min):
        self._rotaryLimitJoint.min = new_min

    @property
    def max(self):
        '''number: the biggest angle, in radians: the angle of `b` minus that
        of `a`.'''
        return self._rotaryLimitJoint.max

    @max.setter
    def max(self, float new_max):
        self._rotaryLimitJoint.max = new_max


cdef class SlideJoint(Constraint):
    '''Keeps two bodies between a smallest and a biggest distance. With 0 as
    the smallest one, it works like a rope.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        anchor1 (tuple): where the rope is fixed, seen from the middle of
            `a`.
        anchor2 (tuple): where the rope is fixed, seen from the middle of
            `b`.
        _min (number): the smallest distance.
        _max (number): the biggest distance.
    '''

    def __init__(self, Body a, Body b, tuple anchor1, 
        tuple anchor2, float _min, float _max):
        self._constraint = cpSlideJointNew(a._body, b._body, cpv(anchor1[0], 
            anchor1[1]), cpv(anchor2[0], anchor2[1]), _min, _max)
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._slidejoint = <cpSlideJoint *>self._constraint

    @property
    def anchor1(self):
        '''dict: where the rope is fixed on the first body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._slidejoint.anchr1

    @anchor1.setter
    def anchor1(self, tuple new_anchor):
        self._slidejoint.anchr1 = cpv(new_anchor[0], new_anchor[1])

    @property
    def anchor2(self):
        '''dict: where the rope is fixed on the second body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._slidejoint.anchr2

    @anchor2.setter
    def anchor2(self, tuple new_anchor):
        self._slidejoint.anchr2 = cpv(new_anchor[0], new_anchor[1])

    @property
    def min(self):
        '''number: the smallest distance.'''
        return self._slidejoint.min

    @min.setter
    def min(self, float new_min):
        self._slidejoint.min = new_min

    @property
    def max(self):
        '''number: the biggest distance.'''
        return self._slidejoint.max

    @max.setter
    def max(self, float new_max):
        self._slidejoint.max = new_max


cdef class PivotJoint(Constraint):
    '''A hinge: two bodies share one point, and can turn around it. Use it for
    wheels, doors and chains.

    You can make it in two ways:

    - `PivotJoint(a, b, pivot)`: the point is a place in the world. Put the
      bodies in the right places first.
    - `PivotJoint(a, b, anchor1, anchor2)`: the point is given twice, seen
      from the middle of each body. The joint pulls both points together.

    Here you can use tuples and `Vec2d` objects.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        args (Vec2d or tuple): one point in the world, or one point on each
            body.
    '''

    def __init__(self, Body a, Body b, *args):
        cdef cpVect pivot
        cdef list anchors
        cdef int i
        
        anchors = []
        if len(args) == 1:
            if isinstance(args[0], Vec2d):
                pivot = args[0].v
            elif isinstance(args[0], tuple):
                pivot = cpv(args[0][0], args[0][1])
            else:
                raise Exception('Argument must be Vec2d or tuple')
            self._constraint = cpPivotJointNew(a._body, b._body, pivot)

        elif len(args) == 2:
            for i in range(2):
                if isinstance(args[i], Vec2d):
                    anchors.append(cpv(args[i].x, args[i].y))
                elif isinstance(args[i], tuple):
                    anchors.append(cpv(args[i][0], args[i][1]))
                else:
                    raise Exception('Argument must be Vec2d or tuple')
            self._constraint = cpPivotJointNew2(a._body, b._body, anchors[0], anchors[1])
        else:
            raise Exception("You must specify either one pivot point or two anchor points")
            
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._pivotjoint = <cpPivotJoint *>self._constraint
    
    @property
    def anchor1(self):
        '''dict: the point, seen from the middle of the first body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._pivotjoint.anchr1

    @anchor1.setter
    def anchor1(self, tuple new_anchor):
        self._pivotjoint.anchr1 = cpv(new_anchor[0], new_anchor[1])

    @property
    def anchor2(self):
        '''dict: the point, seen from the middle of the second body, as
        `{'x': 0.0, 'y': 0.0}`. Set it to a tuple.'''
        return self._pivotjoint.anchr2

    @anchor2.setter
    def anchor2(self, tuple new_anchor):
        self._pivotjoint.anchr2 = cpv(new_anchor[0], new_anchor[1])


cdef class GearJoint(Constraint):
    '''Two bodies turn together, like the gears of a clock. It doesn't hold
    them in the same place.

    Args:
        a (Body): the first body.
        b (Body): the second body.
        phase (number): how far `b` is ahead of `a`, in radians, if the
            ratio is 1. Usually 0.
        ratio (number): how often `a` turns while `b` turns once.
    '''

    def __init__(self, Body a, Body b, float phase, float ratio):
        self._constraint = cpGearJointNew(a._body, b._body, phase, ratio)
        self._set_bodies(a,b)
        self._constraint.data = <cpDataPointer><void *>self
        self._gearjoint = <cpGearJoint *>self._constraint

    @property
    def phase(self):
        '''number: how far `b` is ahead of `a`, in radians, if the ratio is 1.'''
        return self._gearjoint.phase

    @phase.setter
    def phase(self, float value):
        self._gearjoint.phase = value

    @property
    def ratio(self):
        '''number: how often `a` turns while `b` turns once.'''
        return self._gearjoint.ratio

    @ratio.setter
    def ratio(self, float value):
        self._gearjoint.ratio = value
