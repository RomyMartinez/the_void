"""Editable anatomy, hair and clothing pieces for the Caminante."""

from math import cos, exp, pi, sin
from random import Random

import bpy
from mathutils import Vector


def axis(x, y, z):
    return Vector((x, -z, y))


def interpolated(values, t):
    step = min(int(t), len(values) - 2)
    f = t - step
    a, b, c, d = (values[max(0, step - 1)], values[step], values[step + 1], values[min(step + 2, len(values) - 1)])
    return b + .5 * f * (c - a + f * (2*a - 5*b + 4*c - d + f * (3*b - a - 3*c + d)))


def loft(shell, name, parent, finish, rings, detail=None, sides=44, rows=58):
    def point(u, v):
        a = u * 2 * pi
        height, width, depth, center = (
            interpolated(column, (len(rings) - 1)*v) for column in zip(*rings)
        )
        x, z = width*sin(a), center-depth*cos(a)
        return detail(a, x, height, z) if detail else (x, height, z)

    return shell(name, parent, finish, point, sides, rows)


def oval(name, parent, finish, center, size):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = axis(*center)
    obj.scale = size[0], size[2], size[1]
    obj.data.materials.append(finish)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def path_point(points, t):
    a, b, c, d = points
    s = 1-t
    return a*s**3 + b*3*s*s*t + c*3*s*t*t + d*t**3


def strand(shell, name, parent, finish, points, width, height, reference, sides=12, steps=18):
    path = tuple(Vector(p) for p in points)
    normal = Vector(reference)

    def point(u, v):
        here = path_point(path,v)
        tangent = (path_point(path,min(1,v+.002)) - path_point(path,max(0,v-.002))).normalized()
        cross = normal.cross(tangent).normalized()
        top = tangent.cross(cross).normalized()
        taper = max(.035, sin(pi*v)**.39) * (1.13-.47*v)
        angle = u*2*pi
        groove = 1+.11*cos(angle*8 + v*5)
        return here + cross*(cos(angle)*width*taper) + top*(sin(angle)*height*taper*groove)

    shell(name,parent,finish,point,sides,steps)


def fold(a, x, y, z):
    gathering = (.0048*sin(a*9.0 + y*77) + .004*sin(y*56-a*4.0)) * (.60 + .40*sin(a)**2)
    return x + sin(a)*gathering, y, z-cos(a)*gathering


def build_head(shell, parent, paints):
    skin, warm, shade = (paints[name] for name in ("Skin", "SkinWarm", "SkinShade"))

    def anatomy(a, x, y, z):
        front = max(0, cos(a))**5
        cheeks = exp(-((abs(x)-.083)/.030)**2-((y-1.712)/.021)**2)
        socket = exp(-((abs(x)-.055)/.025)**2-((y-1.748)/.015)**2)
        brow = exp(-((abs(x)-.056)/.038)**2-((y-1.776)/.014)**2)
        bridge = exp(-(x/.023)**2-((y-1.733)/.041)**2)
        tip = exp(-(x/.018)**2-((y-1.708)/.013)**2)
        muzzle = exp(-(x/.065)**2-((y-1.671)/.019)**2)
        depth = -.018*cheeks+.017*socket-.014*brow-.028*bridge-.024*tip-.012*muzzle
        return x, y, z+front*depth

    loft(shell,"Cráneo y anatomía del rostro",parent,skin,(
        (1.512,.051,.049,.014),(1.558,.061,.061,.010),(1.596,.075,.072,.005),
        (1.621,.084,.080,-.014),(1.641,.103,.096,-.015),(1.672,.112,.108,-.006),
        (1.714,.124,.116,.004),(1.748,.127,.116,.008),(1.783,.130,.115,.011),
        (1.826,.123,.111,.020),(1.869,.109,.095,.018),(1.896,.073,.065,.013),
        (1.913,.001,.001,.009)),anatomy,80,104)
    for side in (-1,1):
        oval("Oreja",parent,skin,(side*.125,1.724,.008),(.026,.049,.027))
        oval("Concha de la oreja",parent,warm,(side*.145,1.723,.009),(.011,.031,.019))
        strand(shell,"Borde de la oreja",parent,skin,(
            (side*.129,1.687,.004),(side*.159,1.703,.033),
            (side*.158,1.765,.027),(side*.126,1.760,-.003)),.008,.007,(0,0,1))
        oval("Ala de la nariz",parent,skin,(side*.018,1.702,-.138),(.013,.009,.012))
        oval("Fosa nasal",parent,shade,(side*.015,1.697,-.146),(.006,.003,.003))
        oval("Ojo",parent,paints["Eye"],(side*.054,1.748,-.102),(.022,.0075,.009))
        oval("Iris",parent,paints["Iris"],(side*.053,1.748,-.110),(.008,.007,.003))
        oval("Pupila",parent,paints["Dark"],(side*.053,1.748,-.113),(.0038,.0048,.0018))
        for sign in (-1,1):
            strand(shell,"Párpado",parent,shade if sign>0 else skin,(
                (side*.030,1.748,-.103),(side*.043,1.749+sign*.010,-.114),
                (side*.063,1.750+sign*.009,-.110),(side*.079,1.749,-.097)),.0032,.0025,(0,0,-1))
        strand(shell,"Ceja",parent,paints["Hair"],(
            (side*.024,1.780,-.120),(side*.046,1.790,-.123),
            (side*.066,1.787,-.114),(side*.088,1.776,-.089)),.006,.003,(0,0,-1))
    strand(shell,"Labio inferior",parent,warm,(
        (-.036,1.661,-.111),(-.016,1.650,-.124),(.018,1.651,-.124),(.036,1.662,-.110)),
        .006,.004,(0,0,-1))
    strand(shell,"Línea de los labios",parent,shade,(
        (-.036,1.662,-.112),(-.014,1.658,-.126),(.014,1.661,-.126),(.036,1.662,-.112)),
        .0027,.0023,(0,0,-1))


def build_hair(shell, parent, paints):
    random = Random(18)

    def scalp(u,v,offset=0):
        a = u*2*pi
        cutoff = -.32+.65*max(0,cos(a))+.037*cos(a*2)+.044*sin(a*3)
        phi = cutoff+(pi/2-cutoff)*v
        radius = cos(phi)
        return ((.141+offset)*sin(a)*radius,
                1.789+(.147+offset)*sin(phi),
                .017-(.126+offset)*cos(a)*radius)

    shell("Nacimiento del cabello",parent,paints["Hair"],scalp,80,32)
    shades = ("Hair","Hair","HairBrown","HairBrown","HairLit")
    for row, count in enumerate((19,19,17,14,9)):
        v = .015+row*.157
        for index in range(count):
            u = index/count + row*.039
            a = 2*pi*u
            sweep = random.uniform(.063,.108)
            points = (scalp(u,v,-.008),scalp(u+sweep*.37,v+.065,.027),
                      scalp(u+sweep*.78,v+.097,.027),scalp(u+sweep,v+.062,.001))
            strand(shell,f"Mechón {row+1}.{index+1:02}",parent,paints[shades[(index*3+row)%len(shades)]],
                   points,random.uniform(.015,.022),random.uniform(.008,.013),(sin(a),.50+v,-cos(a)),14,18)
    for i in range(8):
        x = -.085+i*.023
        strand(shell,"Flequillo barrido",parent,paints["HairBrown" if i%3 else "HairLit"],(
            (x,1.897+.011*cos(i),-.067),(x+.018,1.909,-.112),
            (x+.036,1.875,-.127),(x+.042,1.824+.006*i,-.105)),.018,.009,(.2,.4,-1),14,18)


def build_hand(shell, parent, paints, side):
    skin = paints["Skin"]
    oval("Palma",parent,skin,(0,-.279,-.005),(.049,.069,.030))
    strand(shell,"Pulgar",parent,skin,(
        (-side*.034,-.245,-.013),(-side*.055,-.266,-.024),
        (-side*.064,-.289,-.043),(-side*.047,-.313,-.047)),.015,.014,(0,0,1))
    for finger in range(4):
        x = side*(finger-1.5)*.024
        length = (.064,.073,.070,.056)[finger]
        strand(shell,"Dedo articulado",parent,skin,(
            (x,-.306,.002),(x*1.12,-.327,.002),
            (x*1.07,-.32-length*.70,-.021),(x*.99,-.313-length,-.039)),
            .012-finger*.0007,.011,(0,0,1))


def build_body(shell, group, paints):
    body = group("Body")
    head = group("Head")
    head.parent = body
    build_head(shell,head,paints)
    build_hair(shell,head,paints)
    fabric, pants, leather = (paints[name] for name in ("Charcoal","Pants","Leather"))
    loft(shell,"Torso entallado",body,fabric,(
        (.82,.191,.134,0),(.88,.219,.157,0),(.97,.207,.160,0),(1.09,.20,.147,0),
        (1.24,.238,.174,0),(1.38,.255,.188,0),(1.46,.244,.156,0),(1.515,.137,.113,0)),fold)
    loft(shell,"Cinturón de cuero",body,leather,(
        (.918,.216,.166,0),(.928,.228,.186,0),(.982,.221,.194,0),(.997,.212,.172,0)))
    oval("Broche posterior",body,paints["Metal"],(.090,.957,.175),(.037,.028,.023))
    for side, suffix in ((-1,"L"),(1,"R")):
        thigh = group("Thigh_"+suffix, (.129*side,.91,.013))
        shin = group("Shin_"+suffix, (.129*side,.506,.013))
        arm = group("Arm_"+suffix, (.248*side,1.449,-.008))
        forearm = group("Forearm_"+suffix, (.248*side,1.202,-.008))
        loft(shell,"Muslo y pliegues",thigh,pants,(
            (-.46,.054,.062,0),(-.404,.076,.085,.004),(-.34,.093,.095,.004),
            (-.26,.104,.109,0),(-.14,.111,.119,0),(-.037,.113,.111,.006),(.057,.072,.086,.012)),fold)
        loft(shell,"Rodilla y pernera",shin,pants,(
            (-.34,.051,.059,.001),(-.25,.062,.069,.007),(-.16,.078,.084,.008),
            (-.075,.083,.089,.006),(-.015,.083,.085,.001),(.048,.066,.071,.002)),fold)
        loft(shell,"Bota de cuero",shin,leather,(
            (-.46,.084,.157,-.065),(-.429,.092,.164,-.066),(-.398,.087,.153,-.061),
            (-.354,.076,.105,-.032),(-.297,.068,.077,0),(-.220,.073,.082,.004),
            (-.161,.082,.089,.001),(-.137,.081,.087,0)),fold)
        loft(shell,"Suela y talón",shin,paints["Dark"],(
            (-.505,.071,.142,-.067),(-.490,.089,.163,-.072),(-.455,.091,.161,-.070),
            (-.445,.084,.151,-.067)))
        for y in (-.23,-.19):
            loft(shell,"Refuerzo de la bota",shin,paints["BootTrim"],(
                (y-.008,.078,.088,.002),(y,.083,.092,.002),(y+.009,.082,.089,.002)),rows=9)
        loft(shell,"Manga y hombro",arm,fabric,(
            (-.293,.061,.065,0),(-.243,.077,.080,0),(-.201,.084,.090,-.004),
            (-.131,.091,.098,-.004),(-.055,.107,.109,0),(.017,.109,.109,0),
            (.058,.078,.078,0),(.083,.034,.036,0)),fold)
        loft(shell,"Manga y codo",forearm,fabric,(
            (-.254,.050,.055,0),(-.214,.056,.063,0),(-.163,.071,.069,0),
            (-.092,.078,.081,0),(-.032,.078,.084,0),(.052,.069,.074,0)),fold)
        for y in (-.222,-.185):
            loft(shell,"Borde de puño",forearm,paints["Thread"],(
                (y-.010,.061,.066,0),(y,.070,.078,0),(y+.009,.063,.068,0)),rows=9)
        build_hand(shell,forearm,paints,side)
