# kur.py - sets up the housing inside ANSYS Mechanical, sent there by proje.wbjn, which puts HOME, the folder
# of the package, in front of this text. Lengths in mm, forces in N, moments in N mm.
import codecs, math, os, re, shutil, time, traceback

LOG = os.path.join(HOME, "calisma", "proje.txt")
START = time.time()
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


def app():
    """The rows of uygulama.csv: {(kind, load set, seat or zone): (numbers, name)}"""
    rows = {}
    for line in lines("uygulama.csv")[1:]:
        front, name = line.split(u',"', 1)
        cells = front.split(u",")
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
    """The nodes of one seat: on the bore round its axis with the diameter closest to it, over its width."""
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
    return nodes_on(faces, lambda px, py, pz: low <= pz <= high), 2 * radius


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


def incomplete(branch):
    """The objects below this one that Mechanical still finds incomplete."""
    found = []
    for thing in getattr(branch, "Children", []):
        if str(getattr(thing, "ObjectState", "")) == "UnderDefined":
            found.append(thing.Name)
        found += incomplete(thing)
    return found


try:
    APP = app()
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
            nodes, D = seat_nodes(cylinders, APP["place", 0, i][0])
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
    for message in list(ExtAPI.Application.Messages)[-6:]:
        say(u"%s: %s" % (message.Severity, u" ".join(message.DisplayString.split())[:300]))
except Exception:
    say(u"STOPPED: " + traceback.format_exc().decode("utf-8", "replace"))
