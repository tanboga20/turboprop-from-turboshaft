' A script that fails after NewPart, or one that was stopped there, with stand-ins for CATIA and
' its documents. The test puts SetLocale and the values before this text:
'   how         'fails' a step after NewPart fails, 'exists' its file is there already,
'               'stopped' it ends without a word and the short script comes after it,
'               'later' another script comes first
'   saves       whether SaveAs of a document works
Class Named
    Public Name, PartNumber, DescriptionRef, MainBody
End Class

Class PartDocument
    Public FullName, Product, Part, Changed
    Public Property Get Saved()
        Saved = Not Changed
    End Property
    Public Sub SaveAs(path)
        If Not saves Then Err.Raise 1001, "PartDocument", "SaveAs has failed"
        Fso.CreateTextFile(path, True).Write "part"
        FullName = path
        Changed = False
        WScript.Echo "SaveAs " & Mid(path, Len(JobRoot) + 2)
    End Sub
    Public Sub Close()
        If Changed Then WScript.Echo "CHANGED DOCUMENT CLOSED"
        CATIA.Documents.Remove Me
        WScript.Echo "Close"
    End Sub
End Class

Class Documents_
    Private List
    Private Sub Class_Initialize()
        Set List = CreateObject("Scripting.Dictionary")
    End Sub
    Public Property Get Count()
        Count = List.Count
    End Property
    Public Function Item(k)
        Set Item = List.Items()(k - 1)
    End Function
    Public Function Add(kind)
        Dim d
        Set d = New PartDocument
        d.FullName = "Part" & (List.Count + 1) & ".CATPart"
        d.Changed = True
        Set d.Product = New Named
        Set d.Part = New Named
        Set d.Part.MainBody = New Named
        List.Add CStr(Timer) & "/" & List.Count, d
        Set Add = d
    End Function
    Public Sub Remove(d)
        Dim k
        For Each k In List.Keys()
            If List(k) Is d Then List.Remove k
        Next
    End Sub
End Class

Class StandInCatia
    Public DisplayFileAlerts, RefreshDisplay, Documents
End Class

Dim files
Set files = CreateObject("Scripting.FileSystemObject")
ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll
Set CATIA = New StandInCatia
Set CATIA.Documents = New Documents_
CATIA.Documents.Add("Part").Product.PartNumber = "OF-THE-USER"
StartReport "a", ""
On Error Resume Next
BeginStep "NewPart"
NewPart "RGB-05-001", "tube"
Check
WScript.Echo "open " & CATIA.Documents.Count & ", noted " & Abs(Fso.FileExists(NumberFile))
If how = "stopped" Or how = "later" Then
    Set Unsaved = Nothing                   ' what a script that comes after it knows
    If how = "later" Then OpenReport "b"
    RestoreAlerts
    WScript.Echo "open " & CATIA.Documents.Count & ", noted " & Abs(Fso.FileExists(NumberFile))
    WScript.Quit 0
End If
BeginStep "Rib_1"
If how = "exists" Then SafeSaveAs Doc, JobRoot & "\CAD\a.CATPart" Else Err.Raise 440, "Rib", "no rib"
Check
EndReport
