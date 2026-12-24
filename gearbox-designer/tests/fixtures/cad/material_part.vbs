' The material steps of a part script with objects that stand in for CATIA's. The test puts
' SetLocale before this text. Each call that matters is echoed.
Class StandInData
    Public Values
    Private Sub Class_Initialize()
        Set Values = CreateObject("Scripting.Dictionary")
    End Sub
    Public Sub PutValue(key, text)
        If VarType(text) <> vbString Then Err.Raise 1002, "StandIn", "PutValue wants a text"
        WScript.Echo "put;" & key & ";" & text
        Values(key) = text
    End Sub
    Public Function GetValue(key)
        ' the number of a text with a unit, in SI units, as CATIA gives it
        Dim s, factor
        If Not Values.Exists(key) Then Err.Raise 1003, "StandIn", "no such value"
        s = Values(key)
        factor = 1
        If Right(s, 3) = "MPa" Then factor = 1000000
        s = Replace(Replace(Replace(s, "MPa", ""), "kg_m3", ""), "_Kdeg", "")
        GetValue = CDbl(s) * factor
    End Function
End Class

Class StandInMaterial
    Public Name, AnalysisMaterial
    Public Function CreateAnalysisData(kind)
        WScript.Echo "data;" & Name & ";" & kind
        Set AnalysisMaterial = New StandInData
        Set CreateAnalysisData = AnalysisMaterial
    End Function
End Class

Class StandInMaterials
    Public All()
    Public Count
    Private Sub Class_Initialize()
        ReDim All(50)
        Count = 1
        Set All(1) = New StandInMaterial                ' the one without data of a new library
        All(1).Name = "New Material"
    End Sub
    Public Function Add()
        Count = Count + 1
        Set All(Count) = New StandInMaterial
        Set Add = All(Count)
    End Function
    Public Function Item(which)
        Dim i
        If VarType(which) = vbString Then
            For i = 1 To Count
                If All(i).Name = which Then
                    Set Item = All(i)
                    Exit Function
                End If
            Next
            Err.Raise 1004, "StandIn", "no such material"
        End If
        Set Item = All(which)
    End Function
End Class

Class StandInFamily
    Public Name, Materials
    Private Sub Class_Initialize()
        Set Materials = New StandInMaterials
    End Sub
End Class

Class StandInFamilies
    Private one
    Private Sub Class_Initialize()
        Set one = New StandInFamily
    End Sub
    Public Function Item(k)
        Set Item = one
    End Function
End Class

Class StandInLibrary
    Public Saved, Families
    Private Sub Class_Initialize()
        Saved = True
        Set Families = New StandInFamilies
    End Sub
    Public Sub SaveAs(path)
        Dim f
        WScript.Echo "SaveAs;" & Fso.GetFileName(path)
        Set f = Fso.CreateTextFile(path)
        f.Write "library"
        f.Close
    End Sub
    Public Sub Close()
        WScript.Echo "Close"
        CATIA.Documents.Count = CATIA.Documents.Count - 1
    End Sub
End Class

Class StandInDocuments
    Public Count, Library
    Public Function Add(kind)
        WScript.Echo "new;" & kind
        Count = Count + 1
        Set Library = New StandInLibrary
        Set Add = Library
    End Function
    Public Function Read(path)
        WScript.Echo "read;" & Fso.GetFileName(path)
        Count = Count + 1
        Set Read = Library
    End Function
End Class

Class StandInCatia
    Public Documents
    Private Sub Class_Initialize()
        Set Documents = New StandInDocuments
        Documents.Count = 1
    End Sub
End Class

Class StandInPart
    Public MainBody
    Private onBody
    Public Function GetItem(name)
        Set GetItem = Me
    End Function
    Public Sub Update()
        WScript.Echo "update"
    End Sub
    Public Sub ApplyMaterialOnBody(body, material, link)
        WScript.Echo "apply;" & material.Name & ";" & link
        Set onBody = material
    End Sub
    Public Sub GetMaterialOnBody(body, material)
        Set material = onBody
    End Sub
End Class

Class StandInDoc
    Public Mass
    Public Function GetWorkbench(name)
        Set GetWorkbench = Me
    End Function
    Public Function Inertias()
        Set Inertias = Me
    End Function
    Public Function Add(body)
        Mass = 1.25
        Set Add = Me
    End Function
End Class

Dim files
Set files = CreateObject("Scripting.FileSystemObject")
ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll
Set CATIA = New StandInCatia
Set Part = New StandInPart
Set Doc = New StandInDoc
StartReport "a", "CAD\a.CATPart"
On Error Resume Next
BeginStep "Materials"
NeedMaterials
Check
NeedMaterials
Check
BeginStep "Material"
UseMaterial useName
Check
EndReport
