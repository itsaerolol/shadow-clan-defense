"""All tunable knobs of the scene. The loop edits this file between iterations."""
T = dict(
    # palette
    grass_a='#26733f', grass_b='#44a05a',
    cobble_a='#928e82', cobble_b='#b9b4a4', cobble_gap='#8e8a7b', cobble_scale=1.7,
    rock_a='#475b8e', rock_b='#7390c2', rock_tall=1.0,
    leaf_a='#5f9a1a', leaf_b='#98c42a', leaf2_a='#2c6e1c', leaf2_b='#4f9a22',
    cyan_emit=4.0,
    # path
    path_cp=[(-40, 76), (-14, 68), (8, 60), (16, 48), (4, 40), (-12, 36), (-18, 28), (-8, 19), (8, 16), (24, 18), (32, 28), (29, 40)],
    tuft='#25603a', tufts=40,
    path_w=7.0,
    chevrons=[104, 190],
    # layout
    hero=(6, 25), hero_acc='#27d3c1',
    cliffs=11, cliff_h=[1.3,1.2,1.1,1.0,0.9,0.9,1.0,1.1,1.2,1.3,1.4],
    rocks=[((-26, 44), 5), ((30, 20), 6), ((38, 56), 8), ((-34, 58), 7), ((10, 70), 8), ((-6, 38), 3.5), ((16, 10), 3), ((-30, -2), 4)],
    island=(38, 44, 10, 3.2),
    trees=[((-38, 34, 0), 1.25, 1, 0, 0.0), ((38, 46, 3.4), 0.95, 2, 1, -0.3), ((-18, 74, 0), 1.0, 3, 1, 0.2), ((30, 78, 0), 1.1, 4, 0, 0.0), ((-44, 56, 0), 1.0, 5, 0, 0.1), ((33, 42, 0), 0.8, 6, 1, 0.1)],
    canopy_blobs=9,
    fences=[((-10, 50), (4, 48)), ((16, 40), (30, 38))],
    fall_loc=(-52, 96, 14),
    stream=[(-56, 70), (-44, 52), (-40, 36), (-46, 18), (-42, 2)],
    # units: key, path s, side offset, weapon, pose
    units=[
        ('fire', (-4, 35), (-12, 37), 'fire', dict(armL=-1.2, armR=-1.2, elbowL=-0.4, elbowR=-0.4)),
        ('wind', (20, 34), (30, 30), 'staff', dict(armR=-0.7, elbowR=-0.7)),
        ('earth', (14, 45), (6, 41), 'hammer', dict(armR=-0.6, elbowR=-0.5)),
        ('water', (-8, 48), (-2, 42), 'blade', dict(armR=-0.8, elbowR=-0.9)),
        ('shade', (24, 50), (16, 54), 'twin', dict(armL=-0.6, armR=-0.6, elbowL=-0.8, elbowR=-0.8)),
    ],
    range_unit=(-4, 35), range_r=13.0,
    oni_pts=[(-24, 37), (16, 47), (4, 41), (-12, 36), (-19, 27), (26, 24), (32, 31)],
    burst_pt=(4, 41),
    # camera
    fov=70, pitch=40, cam_yaw=0, cam_dist=20, cam_target=(0, 4.5, 2.0),
    # lighting
    sun=5.6, sun_col='#fff7ea', sun_angle=1.5, sun_el=42, sun_az=-35,
    sky_hor='#a8d6ff', sky_top='#1f6ff0', sky_str=0.55,
    view='Standard', look='None', exposure=0.0,
)
