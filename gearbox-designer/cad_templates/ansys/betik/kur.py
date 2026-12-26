# kur.py - sets up the housing inside ANSYS Mechanical, sent there by proje.wbjn, which puts HOME, the folder
# of the package, in front of this text. Lengths in mm, forces in N, moments in N mm.
import codecs, math, os, re, shutil, time, traceback

LOG = os.path.join(HOME, "calisma", "proje.txt")
START = time.time()
GIVEN = ("load", "place", "force", "zone", "material")      # the rows of the app that go into ANSYS, never its results
SIZES = (9, 8, 10, 7, 12)       # mm, of an element of the housing from CATIA: the first one the mesher can do is taken


def say(text):
    """A line of the log. What ANSYS says about its licence names the server, so that stays out."""
    if re.search(r"licen[sc]e|@", text, re.IGNORECASE):
        text = u"ANSYS reported a problem with its licence."
    with codecs.open(LOG, "a", "utf-8") as log:         # closed at once: proje.wbjn writes to it as well
        log.write(u"%5.0f s  %s\r\n" % (time.time() - START, text))


def lines(name):
    text = codecs.open(os.path.join(HOME, "veri", name), "r", "utf-8-sig").read()
    return [line.strip() for line in text.splitlines() if line.strip()]


def app(name):
    """The GIVEN rows of a file of the app: {(kind, load set, seat or zone): (numbers, name)}. The file holds the
    results of the app as well, for the comparison. They are left out here, so ANSYS cannot see them."""
    rows = {}
    for line in lines(name)[1:]:
        front, name = line.split(u',"', 1)
        cells = front.split(u",")
        if cells[0] in GIVEN:
            rows[cells[0], int(cells[1]), int(cells[2])] = ([float(c) for c in cells[3:] if c], name.rstrip(u'"'))
    return rows


def pick(kind, ids):
    """A selection of faces, bodies or nodes by their numbers."""
    chosen = ExtAPI.SelectionManager.CreateSelectionInfo(kind)
    chosen.Ids = ids
    return chosen


def inside(x, y, line):
    """Whether the point (x, y) lies within the closed line."""
    hit = False
    for (x1, y1), (x2, y2) in zip(line, line[1:] + line[:1]):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
            hit = not hit
    return hit


def millimetres(unit):
    return {"mm": 1.0, "millimeter": 1.0, "m": 1000.0, "meter": 1000.0, "cm": 10.0, "in": 25.4}.get(str(unit).lower(), 1000.0)


# ---------------------------------------------------------------- the housing from the STEP file

def keep_housing(model):
    """Leaves out every body that is no part of the housing and gives the others their alloy."""
    parts = lines("parca.txt")
    kept = []
    for body in model.Geometry.GetChildren(DataModelObjectCategory.Body, True):
        if any(p in body.Name or p in body.Parent.Name for p in parts):
            body.Material = APP["material", 0, 0][1]
            kept.append(body)
        else:
            body.Suppressed = True
    say(u"bodies of the housing: %s" % u", ".join(b.Name for b in kept))
    return kept


def make_mesh(model):
    """Quadratic tetrahedra."""
    mesh = model.Mesh
    mesh.ElementOrder = ElementOrder.Quadratic
    mesh.DefeatureTolerance = Quantity("0 [mm]")
    for name in ("UseAdaptiveSizing", "CaptureCurvature", "CaptureProximity"):    # they would overrule SIZES
        try:
            setattr(mesh, name, False)
        except Exception:
            pass
    for size in SIZES:
        mesh.ClearGeneratedData()
        mesh.ElementSize = Quantity("%g [mm]" % size)
        mesh.GenerateMesh()
        say(u"mesh with %g mm: %d nodes, %d elements, %s" % (size, mesh.Nodes, mesh.Elements, mesh.ObjectState))
        if str(mesh.ObjectState) == "Solved":
            return
    raise Exception("no mesh")


def faces_of(bodies, kind):
    """The faces of one kind: (number, their points in mm, the direction out of the metal at the first point)."""
    k = millimetres(ExtAPI.DataModel.GeoData.Unit)
    found = []
    for body in bodies:
        for face in body.GetGeoBody().Faces:
            if str(face.SurfaceType) == kind:
                p = [k * v for v in face.Points]
                found.append((face.Id, [p[i:i + 3] for i in range(0, len(p), 3)], list(face.Normals)[:3]))
    return found


def nodes_on(faces, wanted):
    """The mesh nodes on these faces whose place (x, y, z) in mm is wanted."""
    mesh = ExtAPI.DataModel.MeshDataByName(ExtAPI.DataModel.MeshDataNames[0])
    k = millimetres(mesh.Unit)
    found = set()
    for number in faces:
        for node in mesh.MeshRegionById(number).Nodes:
            if wanted(k * node.X, k * node.Y, k * node.Z):
                found.add(node.Id)
    return sorted(found)


def seat_nodes(cylinders, place):
    """The nodes of one seat: on the bore round its axis with the diameter closest to it, over its width. Then the
    diameter of this bore and its faces."""
    x, y, z, D, B = place
    low, high = z - B / 2 - 0.1, z + B / 2 + 0.1
    fits = []
    for number, points, normal in cylinders:
        r = [math.hypot(p[0] - x, p[1] - y) for p in points]
        inward = (points[0][0] - x) * normal[0] + (points[0][1] - y) * normal[1] < 0
        overlap = min(high, max(p[2] for p in points)) - max(low, min(p[2] for p in points))
        if inward and max(r) - min(r) < 0.02 * D and overlap > 0.3 * B:
            fits.append((abs(r[0] - D / 2), r[0], number))
    if not fits:
        raise Exception("the housing has no bore for the seat at x %g, y %g, z %g" % (x, y, z))
    radius = min(fits)[1]
    faces = [f[2] for f in fits if abs(f[1] - radius) < 0.1]
    return nodes_on(faces, lambda px, py, pz: low <= pz <= high), 2 * radius, faces


def rim_nodes(planes):
    """The nodes the app holds as well: in the plane z = 0 between the two lines of kenar.txt."""
    ring = {1: [], 2: []}
    for line in lines("kenar.txt"):
        which, x, y = line.split()
        ring[int(which)].append((float(x), float(y)))
    faces = [f[0] for f in planes if max(abs(p[2]) for p in f[1]) < 0.01]
    return nodes_on(faces, lambda x, y, z: inside(x, y, ring[2]) and not inside(x, y, ring[1]))


# ---------------------------------------------------------------- loads, supports, results

def named(model, name, chosen):
    group = model.AddNamedSelection()
    group.Name = name
    group.Location = chosen
    return group


def table(field, values, unit):
    """One value at the end of each load step."""
    field.Inputs[0].DiscreteValues = [Quantity("%d [sec]" % t) for t in range(len(values) + 1)]
    field.Output.DiscreteValues = [Quantity("%.9g [%s]" % (v, unit)) for v in [0.0] + values]


def set_up(model, analysis, groups, from_step):
    settings = analysis.AnalysisSettings
    settings.NumberOfSteps = LOADS
    for k in range(1, LOADS + 1):
        settings.CurrentStepNumber = k
        settings.AutomaticTimeStepping = AutomaticTimeStepping.Off
        settings.NumberOfSubSteps = 1
    settings.SolverType = SolverType.Iterative
    settings.SolverUnits = SolverUnitsControlType.Manual
    settings.SolverUnitSystem = WBUnitSystemType.ConsistentNMM

    held = analysis.AddNodalDisplacement()
    held.Location = groups["HELD"]
    for field in (held.XComponent, held.YComponent, held.ZComponent):
        field.Output.DiscreteValues = [Quantity("0 [mm]")]

    for i in range(1, SEATS + 1):
        place, name = APP["place", 0, i]
        point = model.AddRemotePoint()
        point.Name = u"%d. %s" % (i, name)
        point.Location = groups["SEAT_%d" % i]
        point.XCoordinate, point.YCoordinate, point.ZCoordinate = [Quantity("%.9g [mm]" % v) for v in place[:3]]
        point.Behavior = LoadBehavior.Deformable
        point.PilotNodeAPDLName = "PILOT_%d" % i
        forces = [APP["force", k, i][0] for k in range(1, LOADS + 1)]
        if any(any(f[:3]) for f in forces):             # Mechanical takes a force of nothing for incomplete
            load = analysis.AddRemoteForce()
            load.Name = u"%d. %s" % (i, name)
            load.Location = point
            load.DefineBy = LoadDefineBy.Components
            for c, field in enumerate((load.XComponent, load.YComponent, load.ZComponent)):
                table(field, [f[c] for f in forces], "N")
        if any(f[3] for f in forces):
            load = analysis.AddMoment()
            load.Name = u"%d. %s" % (i, name)
            load.Location = point
            load.DefineBy = LoadDefineBy.Components
            table(load.ZComponent, [f[3] for f in forces], "N mm")

    solution = analysis.Solution
    reader = solution.AddCommandSnippet()
    reader.Name = "sonuc_oku"
    text = codecs.open(os.path.join(HOME, "betik", "sonuc_oku.inp"), "r", "utf-8").read()
    given = [u"N_LOAD=%d" % LOADS, u"N_SEAT=%d" % SEATS, u"N_ZONE=%d" % len(ZONES), u"FROM_CAD=%d" % from_step]
    given.append(u"*DIM,ZONE_NO,ARRAY,N_ZONE")
    given += [u"ZONE_NO(%d)=%d" % (i + 1, z) for i, z in enumerate(ZONES)]
    given.append(u"*DIM,PILOT,ARRAY,N_SEAT")
    given += [u"PILOT(%d)=PILOT_%d" % (i, i) for i in range(1, SEATS + 1)]
    points = [line.split() for line in lines("nokta.txt")] if from_step else []
    given += [u"N_POINT=%d" % len(points), u"NEAR=5"]
    if points:
        given.append(u"*DIM,PT,ARRAY,4,N_POINT")
        given += [u"PT(1,%d)=%s" % (i + 1, u",".join(p)) for i, p in enumerate(points)]
    reader.Input = u"\n".join(given) + u"\n" + text

    for k in range(1, LOADS + 1):
        name = APP["load", k, 0][1]
        for title, result in ((u"u", solution.AddTotalDeformation()), (u"von Mises", solution.AddEquivalentStress())):
            result.DisplayTime = Quantity("%d [sec]" % k)
            result.Name = u"%s, %s" % (title, name)


def solve(analysis):
    """Solves with the cores that ansys_bul.bat counted, in one process, so that the memory is needed only once.
    The user's own settings of Mechanical come back afterwards."""
    chosen = [c for c in ExtAPI.Application.SolveConfigurations if c.Default]
    if not chosen:
        analysis.Solve(True)
        return
    how = chosen[0].SolveProcessSettings
    before = how.MaxNumberOfCores, how.DistributeSolution
    try:
        how.DistributeSolution = False
        how.MaxNumberOfCores = int(os.environ.get("CORES") or 4)
        analysis.Solve(True)
    finally:
        how.MaxNumberOfCores, how.DistributeSolution = before


# ---------------------------------------------------------------- the heat, on the housing from the STEP file

def heat_data():
    """The rows of isi_step.txt: {word: [numbers of each of its rows]}"""
    rows = {}
    for line in lines("isi_step.txt"):
        cells = line.split()
        rows.setdefault(cells[0], []).append([float(c) for c in cells[1:]])
    return rows


def wet(x, y, z, data):
    """Whether a point lies inside the housing, where the oil is: within the middle of its walls."""
    low, high = data["shell"][0]
    radius, back, front = data["nose"][0]
    return low < z < high and inside(abs(x), y, data["line"]) or math.hypot(x, y) < radius and back < z < front


def sides(bodies, left_out, data):
    """The faces the oil wets and the faces in the air, with the area of each group in mm2. A face counts for the side
    on which more than half of it lies, judged 0.5 mm in front of its small triangles."""
    k = millimetres(ExtAPI.DataModel.GeoData.Unit)
    groups, areas, torn = ([], []), [0.0, 0.0], 0.0
    for body in bodies:
        for face in body.GetGeoBody().Faces:
            if face.Id in left_out:
                continue
            p, n, t = [k * v for v in face.Points], list(face.Normals), list(face.Indices)
            share = [0.0, 0.0]
            for a, b, c in zip(t[0::3], t[1::3], t[2::3]):
                A, B, C = [p[3 * i:3 * i + 3] for i in (a, b, c)]
                u, v = [B[j] - A[j] for j in range(3)], [C[j] - A[j] for j in range(3)]
                size = math.sqrt(sum((u[j] * v[j - 2] - u[j - 2] * v[j]) ** 2 for j in range(3))) / 2
                at = [(A[j] + B[j] + C[j]) / 3 + 0.5 * (n[3 * a + j] + n[3 * b + j] + n[3 * c + j]) / 3 for j in range(3)]
                share[0 if wet(at[0], at[1], at[2], data) else 1] += size
            side = 0 if share[0] > share[1] else 1
            groups[side].append(face.Id)
            areas[side] += sum(share)
            torn += min(share)
    return groups, areas, torn


def joined(model):
    """The faces where two parts of the housing touch: no oil and no air there."""
    found = set()
    for contact in model.Connections.GetChildren(DataModelObjectCategory.ContactRegion, True):
        if not contact.Suppressed:
            found.update(list(contact.SourceLocation.Ids) + list(contact.TargetLocation.Ids))
    return found


def one_step(analysis, kind):
    settings = analysis.AnalysisSettings
    settings.NumberOfSteps = 1
    settings.SolverType = kind
    settings.SolverUnits = SolverUnitsControlType.Manual
    settings.SolverUnitSystem = WBUnitSystemType.ConsistentNMM


def constant(field, value, unit):
    field.Output.DiscreteValues = [Quantity("%.9g [%s]" % (value, unit))]


def reader_of(analysis, name, parts, scale):
    """A function that gives the result of a node, in mm or degrees Celsius."""
    data = analysis.GetResultsData()
    data.CurrentResultSet = 1
    result = data.GetResult(name)
    result.SelectComponents(parts)
    say(u"%s in %s" % (name, result.GetComponentInfo(parts[0]).Unit))
    factor = scale(result.GetComponentInfo(parts[0]).Unit)
    return lambda node: [factor * v for v in result.GetNodeValues(node)]


def solved_for(A, b):
    """x of the equations A x = b, by elimination."""
    n = len(b)
    rows = [list(A[i]) + [b[i]] for i in range(n)]
    for i in range(n):
        p = max(range(i, n), key=lambda j: abs(rows[j][i]))
        rows[i], rows[p] = rows[p], rows[i]
        for j in range(n):
            if j != i:
                f = rows[j][i] / rows[i][i]
                rows[j] = [a - f * c for a, c in zip(rows[j], rows[i])]
    return [rows[i][n] / rows[i][i] for i in range(n)]


def motion(place, points, moved):
    """How a seat moves and turns as a whole, x y z, and how much its diameter grows."""
    A, b = [[0.0] * 6 for _ in range(6)], [0.0] * 6
    ways = []
    for p, u in zip(points, moved):
        x, y, z = [p[j] - place[j] for j in range(3)]
        ways.append(((1, 0, 0, 0, z, -y), (0, 1, 0, -z, 0, x), (0, 0, 1, y, -x, 0)))
        for way, value in zip(ways[-1], u):
            for i in range(6):
                b[i] += way[i] * value
                for j in range(6):
                    A[i][j] += way[i] * way[j]
    q = solved_for(A, b)
    grown = 0.0
    for p, u, way in zip(points, moved, ways):
        x, y = p[0] - place[0], p[1] - place[1]
        left = [u[j] - sum(way[j][i] * q[i] for i in range(6)) for j in (0, 1)]
        grown += 2 * (x * left[0] + y * left[1]) / math.hypot(x, y) / len(points)
    return q + [grown]


def near(places, reach, nodes):
    """The node closest to each of the places, if one lies within reach."""
    boxes = {}
    for i, p in enumerate(places):
        box = [int(math.floor(v / reach)) for v in p]
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                for c in (-1, 0, 1):
                    boxes.setdefault((box[0] + a, box[1] + b, box[2] + c), []).append(i)
    best = {}
    for number, x, y, z in nodes:
        for i in boxes.get((int(math.floor(x / reach)), int(math.floor(y / reach)), int(math.floor(z / reach))), ()):
            p = places[i]
            far = math.sqrt((x - p[0]) ** 2 + (y - p[1]) ** 2 + (z - p[2]) ** 2)
            if far <= reach and far < best.get(i, (reach + 1, 0))[0]:
                best[i] = far, number
    return best


def heat(model, bodies, cylinders):
    """The temperatures of the housing and what they do to it. Heat, temperatures and heat transfer are those of the app,
    the shape, the mesh and the faces are found here. Writes sonuc/isil_workbench.csv."""
    data = heat_data()
    analysis = model.AddSteadyStateThermalAnalysis()
    one_step(analysis, SolverType.Iterative)
    seats, taken = {}, joined(model)
    say(u"faces between the parts: %d" % len(taken))
    for number, x, y, z, D, B, Q in data["seat"]:
        nodes, _, faces = seat_nodes(cylinders, (x, y, z, D, B))
        name = u"%d. %s" % (number, APP_HEAT["place", 0, int(number)][1]) if number else name     # 0: the same, other side
        if Q:                             # a sleeve has no heat of its own, but another seat may lie on its faces
            load = analysis.AddHeatFlow()
            load.Name = name
            load.Location = pick(SelectionTypeEnum.GeometryEntities, faces)
            constant(load.Magnitude, Q, "W")
        taken.update(faces)
        if number:
            seats[int(number)] = (x, y, z), nodes
    groups, areas, torn = sides(bodies, taken, data)
    say(u"faces: %d in oil, %.0f cm2; %d in air, %.0f cm2; %.0f cm2 of them lie on the other side" % (
        len(groups[0]), areas[0] / 100, len(groups[1]), areas[1] / 100, torn / 100))
    for faces, (h, T), name in zip(groups, (data["oil"][0], data["air"][0]), ("oil", "air")):
        film = analysis.AddConvection()
        film.Name = name
        film.Location = pick(SelectionTypeEnum.GeometryEntities, faces)
        constant(film.FilmCoefficient, h, "W m^-2 C^-1")
        constant(film.AmbientTemperature, T, "C")
    analysis.Solution.AddTemperature()
    solve(analysis)
    say(u"temperatures: %s" % analysis.Solution.ObjectState)

    # the expansion, with these temperatures as its load
    grown = model.AddStaticStructuralAnalysis()
    one_step(grown, SolverType.Direct)
    grown.EnvironmentTemperature = Quantity("%.9g [C]" % data["metal"][0][2])
    grown.ImportLoad(analysis)
    mesh = ExtAPI.DataModel.MeshDataByName(ExtAPI.DataModel.MeshDataNames[0])
    k = millimetres(mesh.Unit)
    skin = {}
    for body in bodies:
        for face in body.GetGeoBody().Faces:
            for node in mesh.MeshRegionById(face.Id).Nodes:
                skin[node.Id] = (k * node.X, k * node.Y, k * node.Z)
    found = near(data["hold"], 15, [(n,) + p for n, p in skin.items()])
    for i, axes in enumerate(("XYZ", "XY", "X")):
        point = grown.AddNodalDisplacement()
        point.Name = "held %s" % axes
        point.Location = named(model, "HOLD_%d" % (i + 1), pick(SelectionTypeEnum.MeshNodes, [found[i][1]]))
        for axis in axes:
            constant(getattr(point, axis + "Component"), 0, "mm")
    places = near(data["read"], 5, [(n,) + p for n, p in skin.items()])
    readable = named(model, "READ", pick(SelectionTypeEnum.MeshNodes, sorted(set(n for _, n in places.values()))))
    grown.Solution.AddTotalDeformation()
    stress = grown.Solution.AddEquivalentStress()
    stress.Location = readable
    stress.Name = "von Mises, away from sharp corners"
    say(u"the stress is read at %d of %d places" % (len(places), len(data["read"])))
    if incomplete(model):
        say(u"incomplete: %s" % u", ".join(incomplete(model)))
    solve(grown)
    say(u"expansion: %s" % grown.Solution.ObjectState)

    warm = reader_of(analysis, "TEMP", ["TEMP"], lambda unit: 1.0)
    move = reader_of(grown, "U", ["X", "Y", "Z"], millimetres)
    volume = total = 0.0
    for i in mesh.ElementIds:
        element = mesh.ElementById(i)
        nodes = list(element.NodeIds)
        if len(nodes) == 10:                            # the integral of the temperature over the element
            T = [warm(n)[0] for n in nodes]
            volume += element.Volume
            total += element.Volume * (sum(T[4:]) / 5 - sum(T[:4]) / 20)
    each = [warm(i)[0] for i in mesh.NodeIds]
    rows = [u"kind,load,item,1,2,3,4,5,6", u"model,0,0,%s,%d,%d,1" % (RELEASE, mesh.NodeCount, mesh.ElementCount),
            u"heat,1,0,%.9g,%.9g,%.9g" % (total / volume, max(each), min(each))]
    for i, (place, nodes) in sorted(seats.items()):
        rows.append(u"warm,1,%d,%.9g" % (i, sum(warm(n)[0] for n in nodes) / len(nodes)))
        q = motion(place, [skin[n] for n in nodes], [move(n) for n in nodes])
        rows.append(u"seat,1,%d,%s" % (i, u",".join(u"%.9g" % v for v in q[:6])))
        rows.append(u"grow,1,%d,%.9g" % (i, q[6]))
    rows += [u"hot,1,0,%.9g" % (stress.Maximum.Value * {"MPa": 1.0, "Pa": 1e-6}[str(stress.Maximum.Unit)]), u"end,0,0"]
    with codecs.open(os.path.join(HOME, "sonuc", "isil_workbench.csv"), "w", "utf-8") as out:
        out.write(u"\r\n".join(rows) + u"\r\n")


def incomplete(branch):
    """The objects below this one that Mechanical still finds incomplete."""
    found = []
    for thing in getattr(branch, "Children", []):
        if str(getattr(thing, "ObjectState", "")) == "UnderDefined":
            found.append(thing.Name)
        found += incomplete(thing)
    return found


try:
    APP = app("uygulama.csv")
    LOADS = len([1 for key in APP if key[0] == "load"])
    SEATS = len([1 for key in APP if key[0] == "place"])
    ZONES = sorted(key[2] for key in APP if key[0] == "zone")
    model = ExtAPI.DataModel.Project.Model
    analysis = model.Analyses[0]
    ExtAPI.Application.ActiveUnitSystem = MechanicalUnitSystem.StandardNMM
    from_step = os.path.exists(os.path.join(HOME, "geometri", "govde.stp"))
    groups = {}
    if from_step:
        housing = keep_housing(model)
        make_mesh(model)
        cylinders = faces_of(housing, "GeoSurfaceCylinder")
        for i in range(1, SEATS + 1):
            nodes, D, _ = seat_nodes(cylinders, APP["place", 0, i][0])
            say(u"seat %d of diameter %g mm: %d nodes on the bore of %.2f mm" % (i, APP["place", 0, i][0][3], len(nodes), D))
            groups["SEAT_%d" % i] = named(model, "SEAT_%d" % i, pick(SelectionTypeEnum.MeshNodes, nodes))
        nodes = rim_nodes(faces_of(housing, "GeoSurfacePlane"))
        say(u"nodes held at the rim: %d" % len(nodes))
        groups["HELD"] = named(model, "HELD", pick(SelectionTypeEnum.MeshNodes, nodes))
    else:
        for group in model.NamedSelections.Children:    # "SEAT_1(External Model)" becomes SEAT_1 again
            group.Name = group.Name.split("(")[0].strip().upper()
            groups[group.Name] = group
        say(u"groups of nodes in the mesh: %s" % u", ".join(sorted(groups)))
        for body in model.Geometry.GetChildren(DataModelObjectCategory.Body, True):
            body.Material = APP["material", 0, 0][1]    # without this Mechanical takes steel
            say(u"body %s is made of %s" % (body.Name, body.Material))
    set_up(model, analysis, groups, from_step)
    say(u"loads and supports are set, ANSYS solves now")
    if incomplete(model):
        say(u"incomplete: %s" % u", ".join(incomplete(model)))
    solve(analysis)
    say(u"solution: %s" % analysis.Solution.ObjectState)
    made = os.path.join(analysis.WorkingDir, "workbench.csv")
    if os.path.exists(made):
        shutil.copy(made, os.path.join(HOME, "sonuc", "workbench.csv"))
    if from_step and os.path.exists(os.path.join(HOME, "veri", "isi_step.txt")):
        APP_HEAT = app("isi_uygulama.csv")              # of this file only the names of the seats are used here
        RELEASE = u"%s.%s" % (str(ExtAPI.DataModel.Project.ProductVersion).replace("20", "", 1).split(" R")[0],
                              str(ExtAPI.DataModel.Project.ProductVersion).split(" R")[-1])
        heat(model, housing, cylinders)
    for message in list(ExtAPI.Application.Messages)[-6:]:
        say(u"%s: %s" % (message.Severity, u" ".join(message.DisplayString.split())[:300]))
except Exception:
    say(u"STOPPED: " + traceback.format_exc().decode("utf-8", "replace"))
