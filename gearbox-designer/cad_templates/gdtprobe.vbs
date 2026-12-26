SetLocale 1033
' gdtprobe.vbs - asks a running CATIA whether scripts can make its own tolerance frames.
' Run by gbd.cad.drw.gdtProbe in a folder Betikler beside catlib.vbs. Prints one line,
' gdt;<count>;<error number>;<message>: count is the number of frames that could be read back
' from a new drawing. The drawing is saved as Resimler\gdtprobe.CATDrawing and closed.
Dim files, view, frames, n, number, text
Set files = CreateObject("Scripting.FileSystemObject")
ExecuteGlobal files.OpenTextFile(files.GetParentFolderName(WScript.ScriptFullName) & "\catlib.vbs").ReadAll
OpenReport "gdtprobe"
Connect
On Error Resume Next
BeginStep "NewDrawing"
Set Doc = CATIA.Documents.Add("Drawing")
Set view = Doc.Sheets.ActiveSheet.Views.Add("probe")
Check

BeginStep "GDTs"
n = 0
Set frames = view.GDTs
number = Err.Number
text = Ascii(Err.Description)
Err.Clear
If number = 0 Then
    frames.Add 10, 10, 30, 30, 2, "0.02"
    number = Err.Number
    text = Ascii(Err.Description)
    Err.Clear
    n = frames.Count
    Err.Clear
End If
Row "gdt", n, number, text

BeginStep "SafeSaveAs"
SafeSaveAs Doc, JobRoot & "\Resimler\gdtprobe.CATDrawing"
Check
RestoreAlerts
WScript.Echo "gdt;" & n & ";" & number & ";" & text
