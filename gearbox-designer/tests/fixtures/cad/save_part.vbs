' The end of a script that saves, with a document that stands in for one of CATIA. The test
' puts SetLocale and the three values before this text:
'   answer      'yes', 'no' or 'error', what the document says when asked whether it is saved
'   writes      whether SaveAs writes the file
'   complains   whether SaveAs raises an error
Class StandIn
    Public Property Get Saved()
        If answer = "error" Then Err.Raise 1000, "StandIn", "busy"
        Saved = (answer = "yes")
    End Property
    Public Sub SaveAs(path)
        Dim f
        WScript.Echo "SaveAs"
        If writes Then
            Set f = Fso.CreateTextFile(path)
            f.Write "part"
            f.Close
        End If
        If complains Then Err.Raise 1001, "StandIn", "SaveAs has failed"
    End Sub
    Public Sub Close()
        WScript.Echo "Close"
    End Sub
End Class

Dim files
Set files = CreateObject("Scripting.FileSystemObject")
ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll
StartReport "a", ""
On Error Resume Next
BeginStep "Save"
SafeSaveAs New StandIn, JobRoot & "\CAD\a.CATPart"
Check
EndReport
