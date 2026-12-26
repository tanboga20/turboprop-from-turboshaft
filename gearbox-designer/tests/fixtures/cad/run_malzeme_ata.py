# Runs malzeme-ata.py with objects that stand in for those of ANSYS Mechanical.
#   python run_malzeme_ata.py <script> <bodies>
# <bodies>: a UTF-8 file with a line name|name of its part|volume|unit for each body. Prints
# 'body;<material>' for each body, then 'message;<severity>;<text>' for each message.
import io
import re
import sys
import types

MM3 = {"mm^3": 1.0, "m^3": 1e9}
units = types.ModuleType("units")
units.ConvertUnit = lambda value, a, b: value * MM3[a] / MM3[b]
sys.modules["units"] = units


class Thing(object):
    def __init__(self, **values):
        self.__dict__.update(values)


class Body(Thing):
    def __setattr__(self, name, value):
        if name == "Material" and value == "M50NiL" and self.Name == "refuses":
            raise ValueError("no such material")
        object.__setattr__(self, name, value)


bodies = []
for line in io.open(sys.argv[2], encoding="utf-8"):
    name, part, volume, unit = line.rstrip("\r\n").split("|")
    bodies.append(Body(Name=name, Parent=Thing(Name=part), Material="Structural Steel",
                       Volume=Thing(Value=float(volume), Unit=unit)))
messages = []
geometry = Thing(GetChildren=lambda category, recurse: list(bodies))
api = Thing(DataModel=Thing(Project=Thing(Model=Thing(Geometry=geometry))),
            Application=Thing(Messages=Thing(Add=messages.append)))
message = lambda text, severity: (severity, text)
scope = {"ExtAPI": api, "DataModelObjectCategory": Thing(Body="Body"),
         "MessageSeverityType": Thing(Info="Info", Warning="Warning", Error="Error"),
         "Ansys": Thing(Mechanical=Thing(Application=Thing(Message=message))),
         "print": lambda text: None}
exec(compile(io.open(sys.argv[1], encoding="ascii").read(), "malzeme-ata.py", "exec"), scope)
out = io.open(sys.stdout.fileno(), "w", encoding="utf-8", closefd=False)
for b in bodies:
    out.write(u"body;%s\n" % b.Material)
for severity, text in messages:
    out.write(u"message;%s;%s\n" % (severity, text))
out.flush()
