' A parts catalogue that stands in for the one of CATIA. The test puts the line
'   Const HasCatalogue = True (or False)
' before this text and MakePieces after it. A model of the catalogue has the sizes M8x45 and M8 only.
Class StandIn
    Public DisplayFileAlerts
    Public Property Get SystemService()
        Set SystemService = Me
    End Property
    Public Function Environ(name)
        Environ = "C:\nowhere;" & JobRoot & "\startup"
    End Function
    Public Property Get Documents()
        Set Documents = Models
    End Property
End Class

Class Shelf
    Public Count
    Public Function Open(path)
        WScript.Echo "open;" & Fso.GetFileName(path)
        Count = Count + 1
        Set Open = New Model
    End Function
End Class

Class Model
    Private table
    Private Sub Class_Initialize()
        Set table = New DesignTable
    End Sub
    Public Property Get Part()
        Set Part = Me
    End Property
    Public Property Get Product()
        Set Product = Me
    End Property
    Public Property Get Relations()
        Set Relations = Me
    End Property
    Public Property Get Count()
        Count = 1
    End Property
    Public Function Item(k)
        Set Item = table
    End Function
    Public Property Let PartNumber(text)
        WScript.Echo "number;" & text
    End Property
    Public Property Get FullName()
        FullName = "model"
    End Property
    Public Property Get Saved()
        Saved = True
    End Property
    Public Sub Update()
        WScript.Echo "size;" & table.CellAsString(table.Configuration + 1, 1)
    End Sub
    Public Sub SaveAs(path)
        Dim f
        Set f = Fso.CreateTextFile(path)
        f.Write "part"
        f.Close
    End Sub
    Public Sub Close()
        Models.Count = Models.Count - 1
    End Sub
End Class

Class DesignTable
    Public Configuration
    Public Property Get ConfigurationsNb()
        ConfigurationsNb = 3
    End Property
    Public Function CellAsString(line, column)
        CellAsString = Array("PartNumber", "SCREW M8x4 STEEL", "SCREW M8x45 STEEL", "NUT M8 STEEL")(line - 1)
    End Function
End Class

Dim Models, folder
Set Models = New Shelf
Models.Count = 0
Set CATIA = New StandIn
If HasCatalogue Then
    For Each folder In Array("startup", "startup\components", "startup\components\MechanicalStandardParts", _
            "startup\components\MechanicalStandardParts\ISO_Standards", _
            "startup\components\MechanicalStandardParts\ISO_Standards\Models")
        NeedFolder JobRoot & "\" & folder
    Next
    For Each folder In Array("ISO_4017_GRADES_A_B_HEXAGON_HEAD_SCREW", "ISO_4032_HEXAGON_NUT_STYLE_1")
        Fso.CreateTextFile(CatalogueFolder & "\" & folder & ".CATPart").Close
    Next
End If
