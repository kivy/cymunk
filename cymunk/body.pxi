'''Bodies: the things that move.'''

# Chipmunk ends the whole program when it gets something wrong. These functions
# find it first, and raise an error instead.
cdef double check_positive(str name, value) except? -1:
    cdef double number = float(value)
    if not number > 0:
        raise ValueError(f'{name} must be more than 0, not {value}')
    return number


cdef int check_unlocked(cpSpace *space) except -1:
    if cpSpaceIsLocked(space):
        raise RuntimeError(
            'This is not possible in a callback of a collision or a query. '
            'Do it after space.step(), for example with '
            'space.add_post_step_callback()')
    return 0


# A sleeping body doesn't move, whatever its speed is. So everything that is
# meant to move a body has to wake it up. An awake body only starts to count
# from 0 again. cpBodyActivate would do that, too, but it also visits all that
# the body touches, and that is gone if the space is gone. A static body never
# sleeps, and its idleTime is what makes it static, so that has to stay.
cdef inline void wake_up(cpBody *body) noexcept:
    if cpBodyIsSleeping(body):
        cpBodyActivate(body)
    elif not cpBodyIsStatic(body):
        body.node.idleTime = 0


cdef class Body:
    '''One thing that can move. It has a mass, a place, an angle and a speed,
    but no outline: give it one or more shapes, or it goes through
    everything.

    .. code-block:: python

        body = Body(1, moment_for_circle(1, 0, 25))
        body.position = 0, 300
        space.add(body, Circle(body, 25))

    There are three kinds:

    - `Body(mass, moment)` falls, bounces and can be pushed.
    - `Body()` never moves by itself. Floors and walls use one, and every
      space already has one: `space.static_body`. Don't add it to the
      space, only its shapes.
    - `Body('INF', 'INF')` is too heavy to push, and doesn't slow down when
      it hits something. Don't add it to the space either, or gravity pulls
      on it. Set its position yourself, for example for a lift.

    To move something, push it with `apply_impulse` or `apply_force`, or
    set its `velocity`. If you set the `position` of a moving body in every
    step, it jumps into things instead of bumping into them.

    Args:
        mass (number): how heavy it is. It must be more than 0.
        moment (number): how hard it is to spin. Work it out with
            `moment_for_circle`, `moment_for_box`, `moment_for_poly` or
            `moment_for_segment`.
    '''

    def __cinit__(self, mass=None, moment=None):
        self._data = None
        self._constraints = []
        if mass is None and moment is None:
            self._body = cpBodyNewStatic()
        elif mass == 'INF' and moment == 'INF':
            self._body = cpBodyNew(INFINITY, INFINITY)
        else:
            self._body = cpBodyNew(check_positive('mass', mass),
                                   check_positive('moment', moment))
        self.automanaged = 1
        #self._position_callback = None
        #self._velocity_callback = None

    def __dealloc__(self):
        if self.automanaged:
            cpBodyFree(self._body)

    @property
    def mass(self):
        '''number: how heavy it is. It must be more than 0.'''
        return self._body.m

    @mass.setter
    def mass(self, mass):
        cpBodySetMass(self._body, check_positive('mass', mass))

    @property
    def moment(self):
        '''number: how hard it is to spin. It must be more than 0. A very big
        number stops a body from tipping over.'''
        return self._body.i

    @moment.setter
    def moment(self, moment):
        cpBodySetMoment(self._body, check_positive('moment', moment))

    @property
    def speed(self):
        '''number: how fast it moves, without the direction.'''
        return cpvlength(self._body.v)

    @property
    def angle(self):
        '''number: how far it is turned, in radians. Kivy uses degrees: use
        `math.degrees(body.angle)`.'''
        return self._body.a

    @angle.setter
    def angle(self, angle):
        cpBodySetAngle(self._body, angle)

    @property
    def rotation_vector(self):
        '''Vec2d: where its right side points to, with a length of 1. It says
        the same as `angle`, and is faster to use.'''
        rot = self._body.rot
        return Vec2d(rot.x, rot.y)

    @property
    def torque(self):
        '''number: the force that spins it. More than 0 spins it to the left.
        It stays on until you change it, or call `reset_forces`.'''
        return self._body.t

    @torque.setter
    def torque(self, t):
        wake_up(self._body)
        self._body.t = t

    @property
    def position(self):
        '''Vec2d: where its middle is, in the world. After you move a body
        that isn't in the space, such as a wall, call
        `space.reindex_static()`.'''
        p = self._body.p
        return Vec2d(p.x, p.y)

    @position.setter
    def position(self, pos):
        wake_up(self._body)
        self._body.p = cpv(pos[0], pos[1])

    @property
    def velocity(self):
        '''Vec2d: how fast it moves, in units per second.'''
        v = self._body.v
        return Vec2d(v.x, v.y)

    @velocity.setter
    def velocity(self, vel):
        wake_up(self._body)
        self._body.v = cpv(vel[0], vel[1])

    @property
    def velocity_limit(self):
        '''number: the fastest it can go. It starts without a limit.'''
        return self._body.v_limit

    @velocity_limit.setter
    def velocity_limit(self, vel):
        self._body.v_limit = vel

    @property
    def angular_velocity(self):
        '''number: how fast it spins, in radians per second. More than 0 is to
        the left.'''
        return self._body.w

    @angular_velocity.setter
    def angular_velocity(self, w):
        wake_up(self._body)
        self._body.w = w

    @property
    def angular_velocity_limit(self):
        '''number: the fastest it can spin. It starts without a limit.'''
        return self._body.w_limit

    @angular_velocity_limit.setter
    def angular_velocity_limit(self, w):
        self._body.w_limit = w

    @property
    def force(self):
        '''dict: the force that pushes it, as `{'x': 0.0, 'y': 0.0}`. It stays
        on until you change it, or call `reset_forces`. You can only set it
        to a `Vec2d`, not to a tuple. Gravity isn't part of it.'''
        return self._body.f

    @force.setter
    def force(self, f):
        wake_up(self._body)
        self._body.f = cpv(f.x, f.y)

    @property
    def data(self):
        '''object: anything you want to remember with this body, such as the
        monster it belongs to. Cymunk doesn't use it. KivEnt keeps the
        `entity_id` here.'''
        return self._data

    @data.setter
    def data(self, data):
        self._data = data

    @property
    def is_sleeping(self):
        '''bool: True if it sleeps. A body that lies still can fall asleep, so
        the space has less to do. See `Space.sleep_time_threshold`.'''
        return cpBodyIsSleeping(self._body)

    @property
    def is_rogue(self):
        '''bool: True if it isn't in a space.'''
        return cpBodyIsRogue(self._body)

    @property
    def is_static(self):
        '''bool: True if it was made with `Body()`, so it never moves by
        itself.'''
        return cpBodyIsStatic(self._body)

    def apply_impulse(self, j, r=(0, 0)):
        '''Kick it once, for example to jump.

        Args:
            j (tuple): how hard and in which direction. A kick of 10 makes
                a body with a mass of 2 faster by 5.
            r (tuple): where to kick it, seen from its middle. Anywhere but
                the middle also makes it spin. The directions are those of
                the world, also if the body is turned.
        '''
        cpBodyApplyImpulse(self._body, cpv(j[0], j[1]), cpv(r[0], r[1]))

    def reset_forces(self):
        '''Take away all forces, and the `torque`.'''
        cpBodyResetForces(self._body)

    def apply_force(self, f, r=(0, 0)):
        '''Push it, like the engine of a rocket. The force stays on in every
        step, until you call `reset_forces`. For a push that changes, call
        `reset_forces` first.

        Args:
            f (tuple): how hard and in which direction.
            r (tuple): where to push it, seen from its middle. Anywhere but
                the middle also makes it spin.
        '''
        cpBodyApplyForce(self._body, cpv(f[0], f[1]), cpv(r[0], r[1]))

    def activate(self):
        '''Wake it up, if it sleeps. You rarely need this: a body also wakes
        up when you move it, push it or change its speed.'''
        cpBodyActivate(self._body)

    def sleep(self):
        '''Let it fall asleep right now. It wakes up when something touches
        it, or when you move it, push it or change its speed. It has to be in
        a space, and this isn't possible in a callback.'''
        if cpBodyIsRogue(self._body):
            raise ValueError('Only a body that is in a space can sleep')
        check_unlocked(cpBodyGetSpace(self._body))
        if cpBodyIsSleeping(self._body):
            return
        cpBodySleep(self._body)

    def local_to_world(self, v):
        '''Find out where a point of the body is in the world.

        Args:
            v (Vec2d): the point, seen from the middle of the body. A tuple
                doesn't work here.

        Returns:
            dict: the place in the world, as `{'x': 51.0, 'y': 2.0}`.
        '''
        return cpBodyLocal2World(self._body, cpv(v.x, v.y))

    def world_to_local(self, v):
        '''Find out where a point of the world is on the body.

        Args:
            v (Vec2d or tuple): the place in the world.

        Returns:
            dict: the point, seen from the middle of the body, as
            `{'x': -49.0, 'y': 2.0}`.
        '''
        return cpBodyWorld2Local(self._body, cpv(v[0], v[1]))

    #def apply_damped_spring(self, b, anchor1, anchor2, rlen, k, dmp, dt):
    #    cpApplyDampedSpring(self._body, b._body, anchor1, anchor2, rlen, k, dmp, dt)

    #def sleep_with_group(self, body):
    #    cpBodySleepWithGroup(self._body, body._body)

    #def _set_velocity_func(self, func):
    #    def _impl(_, gravity, damping, dt):
    #        return func(self, gravity, damping, dt)

    #    self._velocity_callback = cpBodyVelocityFunc(_impl)
    #    self._bodycontents.velocity_func = self._velocity_callback
    #velocity_func = property(fset=_set_velocity_func)
    #
    # def _set_position_func(self, func):
    #
    # def _set_position_func(self, func):
    #

    #@staticmethod
    #@classmethod
    #def update_velocity(body, gravity, damping, dt):
    #    cpBodyUpdateVelocity(body._body, cpv(gravity.x, gravity.y), damping, dt)

    #@staticmethod
    #@classmethod
    #def update_position(body, dt):
    #    cpBodyUpdatePosition(body._body, dt)

