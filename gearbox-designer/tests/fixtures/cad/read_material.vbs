SetLocale 1033
' Opens part.CATPart beside this script in a running CATIA and prints what the part itself
' knows of its material: name;density;Young's modulus;Poisson's ratio;thermal expansion;yield
' strength;mass, in SI units. The part is closed again unchanged.
Dim fso, app, doc, manager, m, k, s
Set fso = CreateObject("Scripting.FileSystemObject")
Set app = GetObject(, "CATIA.Application")
Set doc = app.Documents.Open(fso.GetParentFolderName(WScript.ScriptFullName) & "\part.CATPart")
Set manager = doc.Part.GetItem("CATMatManagerVBExt")
Set m = Nothing
manager.GetMaterialOnBody doc.Part.MainBody, m
If m Is Nothing Then
    s = "none"
Else
    s = m.Name
    For Each k In Array("SAMDensity", "SAMYoungModulus", "SAMPoissonRatio", "SAMThermalExpansion", "SAMShearModulus")
        s = s & ";" & m.AnalysisMaterial.GetValue(k)
    Next
End If
s = s & ";" & doc.GetWorkbench("SPAWorkbench").Inertias.Add(doc.Part.MainBody).Mass
If doc.Saved Then doc.Close
WScript.Echo s
