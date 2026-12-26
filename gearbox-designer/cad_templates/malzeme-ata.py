# malzeme-ata.py - gives every body of the gearbox its material in ANSYS Mechanical.
#
# First add the materials of malzemeler.xml to the Engineering Data of the project. Then run
# this file in Mechanical: tab Automation, button Run Macro.
#
# A body belongs to a part when its name, or that of the part it lies in, holds the part
# number. Where no name helps, the volume decides, if all the parts of that volume are of one
# material. A body of a bought part has no material here and is named in a message, as is a body
# that fits nothing. Both keep the material they had.
#
# Written for the Python 2.7 of Mechanical with the calls that ANSYS 2023 R1 documents in
# Ansys.ACT.WB1.xml: Geometry.GetChildren, Body.Material, Body.Volume, Messages.Add.

import re
import units

# part number, name of its files, material, volume [mm3]
PARTS = [
@PARTS@
]

# part number and name of the files of the bought parts, whose material the design does not hold
BOUGHT = [
@BOUGHT@
]

TEXT = {
@TEXT@
}

VOLUME_TOLERANCE = 0.001


def plain(text):
    # a name with one hyphen for every run of other signs than letters and digits
    return re.sub("[^0-9A-Za-z]+", "-", text).strip("-").upper()


def material_by_name(names):
    # the material of the longest part number that stands whole in one of the names
    best, material = "", None
    for name in names:
        for number, files, of_part, volume in PARTS:
            for key in (plain(number), plain(files)):
                if len(key) > len(best) and ("-" + key + "-") in ("-" + plain(name) + "-"):
                    best, material = key, of_part
    return material


def is_bought(names):
    # whether one of the names holds the number of a bought part
    return any(("-" + plain(key) + "-") in ("-" + plain(name) + "-")
               for name in names for part in BOUGHT for key in part)


def material_by_volume(body):
    # the only material among the parts of the same volume, None for none or several
    try:
        volume = units.ConvertUnit(body.Volume.Value, body.Volume.Unit, "mm^3")
    except Exception:
        return None
    found = set(p[2] for p in PARTS if abs(volume / p[3] - 1.0) <= VOLUME_TOLERANCE)
    if len(found) == 1:
        return found.pop()
    return None


def tell(text, severity):
    # in the Messages window of Mechanical, and in the Scripting window
    print(text)
    try:
        ExtAPI.Application.Messages.Add(Ansys.Mechanical.Application.Message(text, severity))
    except Exception:
        pass


def names_of(body):
    names = [body.Name]
    try:
        names.append(body.Parent.Name)
    except Exception:
        pass
    return names


def assign():
    done, by_volume, bought, unknown, refused = 0, [], [], [], []
    bodies = ExtAPI.DataModel.Project.Model.Geometry.GetChildren(DataModelObjectCategory.Body, True)
    for body in bodies:
        material = material_by_name(names_of(body))
        if material is None and is_bought(names_of(body)):
            bought.append(body.Name)
            continue
        if material is None:
            material = material_by_volume(body)
            if material is not None:
                by_volume.append(body.Name)
        if material is None:
            unknown.append(body.Name)
            continue
        try:
            body.Material = material
        except Exception:
            pass
        if body.Material == material:
            done += 1
        elif material not in refused:
            refused.append(material)
    tell(TEXT["done"] % (len(bodies), done), MessageSeverityType.Info)
    if by_volume:
        tell(TEXT["volume"] % ", ".join(by_volume), MessageSeverityType.Info)
    if bought:
        tell(TEXT["bought"] % ", ".join(bought), MessageSeverityType.Info)
    if unknown:
        tell(TEXT["unknown"] % ", ".join(unknown), MessageSeverityType.Warning)
    if refused:
        tell(TEXT["refused"] % ", ".join(refused), MessageSeverityType.Error)


assign()
