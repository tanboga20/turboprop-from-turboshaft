' The corners of the middle line of a tube that TubeAlong rounds, with stand-ins for CATIA: the
' script says each radius it sets, and its errors where the line is drawn are passed over.
SetLocale 1033
Class Polyline
    Public Sub InsertElement(p, k)
    End Sub
    Public Sub SetRadius(k, r)
        WScript.Echo "corner " & k & " radius " & r
    End Sub
End Class

Class Factory
    Public Function AddNewPolyline()
        Set AddNewPolyline = New Polyline
    End Function
    Public Function AddNewPointCoord(x, y, z)
        Set AddNewPointCoord = New Polyline
    End Function
End Class

Class StandInPart
    Public HybridShapeFactory
    Public Function CreateReferenceFromObject(obj)
        Set CreateReferenceFromObject = obj
    End Function
End Class

Dim files
Set files = CreateObject("Scripting.FileSystemObject")
ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll
Set Part = New StandInPart
Set Part.HybridShapeFactory = New Factory
On Error Resume Next
' the turns at the corners 2 to 7: 0.21, 0.9, 1.1, 90, 90 without a radius, 179.5 degrees; the
' arcs of the first two would pass their corners by 0.0007 and 0.0004 mm, the third by 0.0023 mm
TubeAlong "Tube", Array(Array(0, 0, 0), Array(0, 0, 10), Array(0.0733, 0, 29.99987), _
    Array(0.46074, 0, 49.99611), Array(1.23199, 0, 69.98124), Array(21.21711, 0, 69.20999), _
    Array(21.21711, 20, 69.20999), Array(21.21711, 0, 69.38452)), _
    Array(400, 13.6, 50, 13.6, 0, 5), 6.8, False
