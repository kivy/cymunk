import cymunk

# 1. The world, where everything falls down
space = cymunk.Space()
space.gravity = 0, -900

# 2. A floor that never moves
floor = cymunk.Segment(space.static_body, (-500, 0), (500, 0), 5)
floor.elasticity = 0.8
space.add_static(floor)

# 3. A ball
body = cymunk.Body(1, cymunk.moment_for_circle(1, 0, 25))
body.position = 0, 300
ball = cymunk.Circle(body, 25)
ball.elasticity = 0.8
space.add(body, ball)

# 4. Let time go by
for step in range(121):
    if step % 20 == 0:
        print(f'{step / 60:.2f} s: height {body.position.y:.0f}')
    space.step(1 / 60)
