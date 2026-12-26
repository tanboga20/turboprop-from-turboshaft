SetLocale 1033
' catlib.vbs - the routines the CATIA V5 R19 scripts of parts and assemblies share.
'
' A script names this file as its library (<script src="catlib.vbs"/> of a .wsf file) and
' runs with the 32-bit script host, as CATIA V5 R19 is a 32-bit program:
'   %SystemRoot%\SysWOW64\cscript.exe //nologo <script>.wsf
' Coordinates and lists stand beside the script in a table, <script>.csv (see RowsOf).
' It connects to a CATIA that is already running and never starts one. Lengths in mm, angles
' in degrees; a part turns about its Z axis. Everything is written below the job folder, the
' parent of the folder of the scripts:
'   CAD\<file>.CATPart or .CATProduct, GeriOkuma\<file>.csv (the report),
'   GeriOkuma\<script>.step (the step)
'
' Errors: a script runs under On Error Resume Next and calls Check after every step. The
' routines that build have no handler of their own, so that an error ends them and reaches
' Check, which writes it to the report and ends the script.
' Exit codes: 0 done, 2 no CATIA, 3 a step failed, 4 the file is already there or was not
' saved.
'
' A path is an Array of edges, each the start of the next:
'   Array("line", u1, v1, u2, v2)
'   Array("arc", u1, v1, u2, v2, uc, vc, ccw)      ccw True: from the u axis to the v axis
'   Array("spline", u1, v1, u2, v2, ..., un, vn)   through the points
'   Array("circle", uc, vc, r)                     alone in its path
' with (u, v) = (r, z) for a revolved body and (x, y) for a pad or a pocket.
'
' Construction of the teeth, the revolved bodies and the saving: catlib.vbs of the project
' this app grew from.

Const PI = 3.14159265358979

Dim CATIA, Doc, Part, Fso
Dim TableRows                               ' the table of the script, read at its first use
Dim PartFile, Report, StepName, StepCount, Started, OldAlerts
Dim LastVolume                              ' of the main body before a feature (MeasureChange)
Dim Placed, Held                            ' an assembly: places and constraints by name
Dim Mech, Turning                           ' a moving one: its mechanism, the instances with a command
Dim Before                                  ' the number of documents before the script opened its own
Dim OnlyRead                                ' whether Doc was opened by the script only to be read
Dim Source, ReadOnlySource                  ' a drawing: the document it shows, and whether that was opened for it
Dim Unsaved                                 ' the new document the script works on, as long as it has no file
Set Unsaved = Nothing
Set Fso = CreateObject("Scripting.FileSystemObject")

' ---------------------------------------------------------------- the table beside the script
' <script>.csv, UTF-8, cells separated by semicolons, the names of the columns in its first
' line. The table of a part has the columns
'   0 feature, 1 edge or name, 2 kind, 3 4 5 start (x y z), 6 7 8 end, 9 10 11 centre, 12 radius
' and that of an assembly
'   0 instance, 1 part, 2 to 13 its X, Y and Z axes and its position, 14 15 16 red green blue,
'   17 opacity, then a column for each step of the pictures ("new", "there" or nothing);
'   in the table of the bolts and pins 18 the standard and 19 the size.
Function LinesOf(path)
    ' the lines of a UTF-8 text file
    Dim s
    Set s = CreateObject("ADODB.Stream")
    s.Type = 2
    s.Charset = "utf-8"
    s.Open
    s.LoadFromFile path
    LinesOf = Split(Replace(s.ReadText, vbCr, ""), vbLf)
    s.Close
End Function

Function CellsOf(path)
    ' the lines of a table without the first one, each an Array of its cells; from the third
    ' cell on a number is a number
    Dim lines, rows(), cells, i, k, n
    lines = LinesOf(path)
    ReDim rows(UBound(lines))
    n = 0
    For i = 1 To UBound(lines)
        If lines(i) <> "" Then
            cells = Split(lines(i), ";")
            For k = 2 To UBound(cells)
                If IsNumeric(cells(k)) Then cells(k) = CDbl(cells(k))
            Next
            rows(n) = cells
            n = n + 1
        End If
    Next
    If n = 0 Then Err.Raise 5, "CellsOf", "no rows in " & path
    ReDim Preserve rows(n - 1)
    CellsOf = rows
End Function

Function AllRows()
    ' the rows of the table of this script
    If IsEmpty(TableRows) Then
        TableRows = CellsOf(Fso.GetParentFolderName(WScript.ScriptFullName) & "\" & _
            Fso.GetBaseName(WScript.ScriptName) & ".csv")
    End If
    AllRows = TableRows
End Function

Function RowsOf(name)
    ' the rows of the table that begin with this name
    Dim row, list(), n
    n = 0
    For Each row In AllRows
        If row(0) = name Then
            ReDim Preserve list(n)
            list(n) = row
            n = n + 1
        End If
    Next
    If n = 0 Then Err.Raise 5, "RowsOf", "not in the table: " & name
    RowsOf = list
End Function

Function PathOf(name)
    ' the outline or the profile of a feature as a path: its rows, those of a spline put together
    Dim row, path(), edge, n, m, u, v, last
    n = 0
    For Each row In RowsOf(name)
        u = 3                               ' the two columns that are filled: x y, x z or y z
        If row(2) = "circle" Then u = 9
        v = u + 2
        If row(v) = "" Then v = u + 1
        If row(u) = "" Then u = u + 1
        If n > 0 And row(2) = "spline" And row(1) = last Then
            edge = path(n - 1)              ' one more point of the same edge
            m = UBound(edge)
            ReDim Preserve edge(m + 2)
            edge(m + 1) = row(u + 3)
            edge(m + 2) = row(v + 3)
            path(n - 1) = edge
        Else
            ReDim Preserve path(n)
            Select Case row(2)
            Case "circle"
                path(n) = Array("circle", row(u), row(v), row(12))
            Case "arc ccw", "arc cw"
                path(n) = Array("arc", row(u), row(v), row(u + 3), row(v + 3), row(u + 6), row(v + 6), row(2) = "arc ccw")
            Case Else
                path(n) = Array(row(2), row(u), row(v), row(u + 3), row(v + 3))
            End Select
            n = n + 1
        End If
        last = row(1)
    Next
    PathOf = path
End Function

Function CirclesOf(name)
    ' the circles of a feature, each a path of its own
    Dim row, paths(), n
    n = 0
    For Each row In RowsOf(name)
        ReDim Preserve paths(n)
        paths(n) = Array(Array("circle", row(9), row(10), row(12)))
        n = n + 1
    Next
    CirclesOf = paths
End Function

Function PointsOf(name)
    ' the points Array(x, y, z) of the middle line of a tube
    Dim row, points(), n
    n = 0
    For Each row In RowsOf(name)
        ReDim Preserve points(n)
        points(n) = Array(row(3), row(4), row(5))
        n = n + 1
    Next
    PointsOf = points
End Function

Function BendsOf(name)
    ' the radius of the bend at each point of that line but the first and the last
    Dim rows, radii(), i
    rows = RowsOf(name)
    BendsOf = Array()
    If UBound(rows) < 2 Then Exit Function
    ReDim radii(UBound(rows) - 2)
    For i = 1 To UBound(rows) - 1
        radii(i - 1) = rows(i)(12)
    Next
    BendsOf = radii
End Function

' ---------------------------------------------------------------- report and steps
Function JobRoot()
    ' the job folder: the parent of the folder this script lies in
    JobRoot = Fso.GetParentFolderName(Fso.GetParentFolderName(WScript.ScriptFullName))
End Function

Sub NeedFolder(path)
    If Not Fso.FolderExists(path) Then Fso.CreateFolder path
End Sub

Sub StartReport(file, target)
    ' Lines part;item;name;type;value, added to a report that is there: the last start counts.
    ' When target, the file the script makes ('CAD\<file>.CATPart'), is already there, the
    ' script ends at once and leaves the file and its report as they are.
    PartFile = file
    If Fso.FileExists(JobRoot & "\" & target) Then
        WScript.Echo "exists;" & PartFile & ";" & target
        WScript.Quit 4
    End If
    OpenReport file
End Sub

Sub OpenReport(file)
    ' the report of a script whatever files are there; that of a sheet, <part>.check, names the part
    Dim isNew, f
    PartFile = Replace(file, ".check", "")
    Started = Timer
    NeedFolder JobRoot & "\GeriOkuma"
    ForgetNumber                            ' a document left open before is the user's now
    Report = JobRoot & "\GeriOkuma\" & file & ".csv"
    isNew = Not Fso.FileExists(Report)
    Set f = Fso.OpenTextFile(Report, 8, True)
    If isNew Then f.WriteLine "part;item;name;type;value"
    f.Close
    Row "start", "", "", IsoTime()
End Sub

Sub Row(item, name, kind, value)
    ' one line of the report; the file is closed again, so that a script that is stopped
    ' leaves what it has written
    Dim f
    Set f = Fso.OpenTextFile(Report, 8, True)
    f.WriteLine PartFile & ";" & item & ";" & name & ";" & kind & ";" & value
    f.Close
End Sub

Sub EndReport()
    RestoreExportSettings
    RestoreAlerts
    Row "end", "", "", Round(Seconds(), 1)
    WScript.Echo "ok;" & PartFile & ";" & Round(Seconds(), 1)
End Sub

Sub BeginStep(name)
    ' the step that comes next, written before it starts: a script that is stopped after its
    ' time limit has left where it stood; one line time;number;name
    Dim f
    On Error Resume Next                    ' the step file is a help, never a reason to stop
    StepName = name
    StepCount = StepCount + 1
    Set f = Fso.CreateTextFile(JobRoot & "\GeriOkuma\" & Fso.GetBaseName(WScript.ScriptName) & ".step", True)
    f.WriteLine IsoTime() & ";" & StepCount & ";" & name
    f.Close
End Sub

Sub Check()
    ' ends the script when the step before it has failed
    If Err.Number <> 0 Then Fail Err.Number, Err.Description, 3
End Sub

Sub Fail(number, text, code)
    ' The error in the report, then the end of the script. Nothing the script has opened stays
    ' behind: a new document would block its number for the parts that come after it.
    Dim isClosed
    On Error Resume Next                    ' a report that cannot be written must not go on
    Row "error", StepName, number, Ascii(text)
    WScript.Echo "error;" & PartFile & ";" & StepName & ";" & number & ";" & Ascii(text)
    If Not Unsaved Is Nothing Then
        isClosed = PutAway(Unsaved, PartFile)
        Row "closed", "", "", Abs(isClosed)
        If Not isClosed Then WScript.Echo "open;" & PartFile
        ForgetNumber
    End If
    If ReadOnlySource Then CloseIfSaved Source
    If OnlyRead Then CloseIfSaved Doc
    RestoreExportSettings
    RestoreAlerts
    WScript.Quit code
End Sub

Function Ascii(text)
    ' a message on one line, '?' for each letter outside ASCII
    Dim i, c, s
    For i = 1 To Len(text)
        c = AscW(Mid(text, i, 1))
        If c = 10 Or c = 13 Or c = 9 Then
            s = s & " "
        ElseIf c < 32 Or c > 126 Then
            s = s & "?"
        Else
            s = s & Chr(c)
        End If
    Next
    Ascii = Trim(s)
End Function

Function IsoTime()
    Dim t
    t = Now
    IsoTime = Year(t) & "-" & Two(Month(t)) & "-" & Two(Day(t)) & "T" & Two(Hour(t)) & ":" & _
              Two(Minute(t)) & ":" & Two(Second(t))
End Function

Function Two(n)
    Two = Right("0" & n, 2)
End Function

Function Seconds()
    Seconds = Timer - Started
    If Seconds < 0 Then Seconds = Seconds + 86400       ' past midnight
End Function

' ---------------------------------------------------------------- CATIA and the document
Sub Connect()
    ' the running CATIA; its question boxes about files are off until the end of the script
    Dim n, d
    BeginStep "Connect"
    On Error Resume Next
    Set CATIA = GetObject(, "CATIA.Application")
    If Err.Number = 0 Then KeepAlerts
    If Err.Number = 0 Then CATIA.DisplayFileAlerts = False
    n = Err.Number
    d = Err.Description
    If n <> 0 Then Fail n, d, 2
    CATIA.RefreshDisplay = True             ' off after a drawing that was stopped half way
End Sub

Function AlertsFile()
    AlertsFile = JobRoot & "\GeriOkuma\catia.alerts"
End Function

Sub KeepAlerts()
    ' The value the setting has to go back to. It is also kept in a file until then: a script
    ' that is stopped cannot put it back, and the next one takes it from there.
    Dim f
    OldAlerts = CATIA.DisplayFileAlerts
    If Fso.FileExists(AlertsFile) Then
        Set f = Fso.OpenTextFile(AlertsFile)
        OldAlerts = (f.ReadLine = "1")
    Else
        Set f = Fso.CreateTextFile(AlertsFile)
        If OldAlerts Then f.WriteLine "1" Else f.WriteLine "0"    ' CATIA's True is not -1
    End If
    f.Close
End Sub

Sub RestoreAlerts()
    ' the setting as it was, after the part of a script that was stopped is put away
    On Error Resume Next
    PutAwayStopped
    If VarType(OldAlerts) = vbBoolean Then
        CATIA.DisplayFileAlerts = OldAlerts
        If Err.Number = 0 Then Fso.DeleteFile AlertsFile
    End If
    CATIA.RefreshDisplay = True             ' a drawing has it off while it is made
End Sub

' ---------------------------------------------------------------- a document that was not finished
' It is saved in CAD\tmp under the name of its script, where it can be looked at until the next
' run makes the part anew, and closed. So no document with a change is ever closed, and none
' keeps its number from the next part. A script that is stopped at its time limit cannot do this
' itself: it has noted the number of its document in GeriOkuma\catia.open, and the short script
' the app runs after it (Connect, RestoreAlerts) does it.
Function PutAway(aDoc, name)
    ' True when the document is saved in CAD\tmp and closed
    Dim ext, path
    On Error Resume Next
    ext = ".CATPart"
    If TypeName(aDoc) = "ProductDocument" Then ext = ".CATProduct"
    If TypeName(aDoc) = "DrawingDocument" Then ext = ".CATDrawing"
    If TypeName(aDoc) = "MaterialDocument" Then ext = ".CATMaterial"
    NeedFolder JobRoot & "\CAD"
    NeedFolder JobRoot & "\CAD\tmp"
    path = JobRoot & "\CAD\tmp\" & name & ext
    If Not IsSavedDoc(aDoc) Then
        If Fso.FileExists(path) Then Fso.DeleteFile path, True
        aDoc.SaveAs path
    End If
    Err.Clear
    PutAway = CloseIfSaved(aDoc)
    Set Unsaved = Nothing
End Function

Function NumberFile()
    NumberFile = JobRoot & "\GeriOkuma\catia.open"
End Function

Sub NoteNumber(number)
    ' the number and the name of the document that is going to be made
    Dim f
    Set f = Fso.CreateTextFile(NumberFile, True)
    f.WriteLine PartFile & ";" & number
    f.Close
End Sub

Sub ForgetNumber()
    On Error Resume Next
    If Fso.FileExists(NumberFile) Then Fso.DeleteFile NumberFile, True
    Err.Clear
End Sub

Sub PutAwayStopped()
    ' the document of a script that was stopped; the note is there only then
    Dim f, note, k, d, found
    On Error Resume Next
    If Not Fso.FileExists(NumberFile) Then Exit Sub
    Set f = Fso.OpenTextFile(NumberFile)
    note = Split(f.ReadLine, ";")
    f.Close
    ForgetNumber
    If UBound(note) <> 1 Then Exit Sub
    For k = CATIA.Documents.Count To 1 Step -1
        found = False
        Set d = CATIA.Documents.Item(k)
        found = (InStr(d.FullName, "\") = 0 And d.Product.PartNumber = note(1))
        If found Then PutAway d, note(0)
    Next
    Err.Clear
End Sub

Sub NewPart(partNo, title)
    ' a new part document with its part number, which is read back
    NeedFreeNumber partNo
    NoteNumber partNo
    Set Doc = CATIA.Documents.Add("Part")
    Set Unsaved = Doc
    Set Part = Doc.Part
    Doc.Product.PartNumber = partNo
    Doc.Product.DescriptionRef = title
    Part.MainBody.Name = "PartBody"
    LastVolume = 0
    Row "part_number", Ascii(Doc.Product.PartNumber), "", 1
End Sub

Sub NeedFreeNumber(number)
    ' CATIA refuses a number that an open document has which was never saved: one of the user, or
    ' a part that could not be put away. It is looked for before the new document is made; saved
    ' documents of the same number do no harm.
    Dim k, d, taken
    On Error Resume Next                    ' a drawing has no number
    For k = 1 To CATIA.Documents.Count
        taken = False
        Set d = CATIA.Documents.Item(k)
        taken = (InStr(d.FullName, "\") = 0 And d.Product.PartNumber = number)
        If taken Then Fail 1004, "an unsaved document with the number " & number & " is open in CATIA. Save it or close it there, then run again.", 3
    Next
    Err.Clear
End Sub

Sub SavePart()
    ' saves the part, closes its document and gives the file its name
    HideConstruction
    SafeSaveAs Doc, JobRoot & "\CAD\" & PartFile & ".CATPart"
End Sub

Sub SafeSaveAs(aDoc, path)
    ' Saves under a temporary folder, checks the file, closes the document and only then moves
    ' the file to path. A file that is already there is not replaced. R19 sometimes raises an
    ' error on a SaveAs that has written the file: the save counts when the document says it
    ' is saved and the file is there.
    Dim folder, temp, n, d, isSaved, isClosed, size, short
    folder = Fso.GetParentFolderName(path)
    short = Fso.GetFileName(folder) & "\" & Fso.GetFileName(path)
    temp = folder & "\tmp\" & Fso.GetFileName(path)
    If Fso.FileExists(path) Then
        Row "saved", short, "", 0
        Fail 58, short & " is already there and is not replaced", 4
    End If
    NeedFolder folder
    NeedFolder folder & "\tmp"
    If Fso.FileExists(temp) Then Fso.DeleteFile temp, True
    On Error Resume Next
    aDoc.SaveAs temp
    n = Err.Number
    d = Err.Description
    Err.Clear
    isSaved = IsSavedDoc(aDoc)
    size = 0
    If Fso.FileExists(temp) Then size = Fso.GetFile(temp).Size
    If Not isSaved Or size = 0 Then
        Row "saved", short, "", 0
        Row "closed", "", "", 0
        If d = "" Then d = "CATIA does not call the document saved, or there is no file"
        Fail n, "not saved: " & d, 4
    End If
    Set Unsaved = Nothing
    ForgetNumber
    isClosed = CloseIfSaved(aDoc)
    Err.Clear
    If isClosed Then
        Fso.MoveFile temp, path
    Else
        Fso.CopyFile temp, path, False
    End If
    n = Err.Number
    d = Err.Description
    If n = 0 Then If Fso.GetFile(path).Size <> size Then n = 57
    Row "saved", short, "", Abs(n = 0)
    Row "closed", "", "", Abs(isClosed)
    If n <> 0 Then Fail n, "saved as " & Fso.GetFileName(temp) & " in CAD\tmp but not moved: " & d, 4
End Sub

Function IsSavedDoc(aDoc)
    ' True only when CATIA answers that the document has no change; an error counts as no.
    ' (After an error in the condition of an If its Then branch would run.)
    Dim s, n
    On Error Resume Next
    s = False
    s = aDoc.Saved
    n = Err.Number
    IsSavedDoc = False
    If n = 0 And VarType(s) = vbBoolean Then IsSavedDoc = s
End Function

Function CloseIfSaved(aDoc)
    ' closes a document of the script when it has no change, else leaves it open; True when
    ' it was closed
    Dim isSaved
    CloseIfSaved = False
    isSaved = IsSavedDoc(aDoc)
    If isSaved Then
        On Error Resume Next
        aDoc.Close
        CloseIfSaved = (Err.Number = 0)
    End If
End Function

' ---------------------------------------------------------------- sets, planes, references
Function SetNamed(name)
    ' the geometrical set of this name, made when it is not there
    Dim i
    For i = 1 To Part.HybridBodies.Count
        If Part.HybridBodies.Item(i).Name = name Then
            Set SetNamed = Part.HybridBodies.Item(i)
            Exit Function
        End If
    Next
    Set SetNamed = Part.HybridBodies.Add()
    SetNamed.Name = name
End Function

Function RefTo(obj)
    Set RefTo = Part.CreateReferenceFromObject(obj)
End Function

Function PlaneAt(z)
    ' a plane normal to Z at z, in the set of the construction geometry
    Set PlaneAt = Part.HybridShapeFactory.AddNewPlaneOffset(RefTo(Part.OriginElements.PlaneXY), z, False)
    SetNamed("Construction").AppendHybridShape PlaneAt
    Part.UpdateObject PlaneAt
End Function

Sub AddRefs(rows)
    ' The named references of the part, which the constraints of the assembly take, in the set
    ' 'Refs' and published under the same name. A row of the table is an axis from its start
    ' to its end or a plane normal to Z at the height z.
    Dim hsf, d, shape, product
    Set hsf = Part.HybridShapeFactory
    Set product = Doc.Product
    For Each d In rows
        If d(2) = "axis" Then
            Set shape = hsf.AddNewLinePtPt(RefTo(hsf.AddNewPointCoord(d(3), d(4), d(5))), _
                                           RefTo(hsf.AddNewPointCoord(d(6), d(7), d(8))))
        Else
            Set shape = hsf.AddNewPlaneOffset(RefTo(Part.OriginElements.PlaneXY), d(5), False)
        End If
        SetNamed("Refs").AppendHybridShape shape
        shape.Name = d(1)
        Part.UpdateObject shape
        product.Publications.Add d(1)
        product.Publications.SetDirect d(1), _
            product.CreateReferenceFromName(product.PartNumber & "/!" & d(1))
    Next
End Sub

Function AxisZ()
    Set AxisZ = RefTo(SetNamed("Refs").HybridShapes.Item("AXIS_Z"))
End Function

' ---------------------------------------------------------------- sketches
Function Angle(y, x)
    ' of the direction (x, y), radians
    If x > 0 Then
        Angle = Atn(y / x)
    ElseIf x < 0 Then
        Angle = Atn(y / x) + PI
    Else
        Angle = Sgn(y) * PI / 2
    End If
End Function

Sub DrawPath(f2, path, turned)
    ' The closed path in an open sketch. turned: v runs along the H axis of the sketch and u
    ' along its V axis (the ZX plane, with H the Z axis of the part), which mirrors the arcs.
    Dim n, i, k, m, e, node(), pt(), cur, u, v, a(1), back
    n = UBound(path) + 1
    If path(0)(0) = "circle" Then
        e = path(0)
        If turned Then f2.CreateClosedCircle e(2), e(1), e(3) Else f2.CreateClosedCircle e(1), e(2), e(3)
        Exit Sub
    End If
    ReDim node(n)
    For i = 0 To n - 1                      ' the start of each edge, shared with the one before
        e = path(i)
        If turned Then u = e(2) Else u = e(1)
        If turned Then v = e(1) Else v = e(2)
        If e(0) = "spline" Or path((i + n - 1) Mod n)(0) = "spline" Then
            Set node(i) = f2.CreateControlPoint(u, v)
        Else
            Set node(i) = f2.CreatePoint(u, v)
        End If
    Next
    Set node(n) = node(0)
    For i = 0 To n - 1
        e = path(i)
        Select Case e(0)
        Case "line"
            If turned Then
                Set cur = f2.CreateLine(e(2), e(1), e(4), e(3))
            Else
                Set cur = f2.CreateLine(e(1), e(2), e(3), e(4))
            End If
            cur.StartPoint = node(i)
            cur.EndPoint = node(i + 1)
        Case "arc"
            back = (e(7) = turned)          ' CreateCircle runs anticlockwise in the sketch
            For k = 0 To 1
                u = e(1 + 2 * k) - e(5)
                v = e(2 + 2 * k) - e(6)
                If turned Then a(k) = Angle(u, v) Else a(k) = Angle(v, u)
            Next
            If back Then
                u = a(0) : a(0) = a(1) : a(1) = u
            End If
            Do While a(1) <= a(0)
                a(1) = a(1) + 2 * PI
            Loop
            u = Sqr((e(1) - e(5)) ^ 2 + (e(2) - e(6)) ^ 2)
            If turned Then
                Set cur = f2.CreateCircle(e(6), e(5), u, a(0), a(1))
            Else
                Set cur = f2.CreateCircle(e(5), e(6), u, a(0), a(1))
            End If
            If back Then
                cur.StartPoint = node(i + 1)
                cur.EndPoint = node(i)
            Else
                cur.StartPoint = node(i)
                cur.EndPoint = node(i + 1)
            End If
        Case "spline"
            m = UBound(e) / 2
            ReDim pt(m - 1)
            Set pt(0) = node(i)
            Set pt(m - 1) = node(i + 1)
            For k = 1 To m - 2
                If turned Then
                    Set pt(k) = f2.CreateControlPoint(e(2 * k + 2), e(2 * k + 1))
                Else
                    Set pt(k) = f2.CreateControlPoint(e(2 * k + 1), e(2 * k + 2))
                End If
            Next
            f2.CreateSpline pt
        End Select
    Next
End Sub

Function SketchPaths(paths, z)
    ' a sketch in the main body on the plane at z, with the closed paths [x y]
    Dim plane, p, f2
    Set plane = PlaneAt(z)                  ' first: its set becomes the object in work
    Part.InWorkObject = Part.MainBody
    Set SketchPaths = Part.MainBody.Sketches.Add(plane)
    Set f2 = SketchPaths.OpenEdition()
    For Each p In paths
        DrawPath f2, p, False
    Next
    SketchPaths.CloseEdition
End Function

' ---------------------------------------------------------------- solid features
Sub Finish(shape, name)
    shape.Name = name
    Part.Update
End Sub

Function ProfileSketch(path)
    ' a sketch in the main body on the ZX plane with the closed profile (r, z) and Z as its axis
    Dim f2
    Part.InWorkObject = Part.MainBody
    Set ProfileSketch = Part.MainBody.Sketches.Add(Part.OriginElements.PlaneZX)
    Set f2 = ProfileSketch.OpenEdition()
    DrawPath f2, path, True
    ProfileSketch.CenterLine = f2.CreateLine(-10, 0, 10, 0)
    ProfileSketch.CloseEdition
End Function

Sub RevolveProfile(name, path)
    ' 'Shaft': the closed profile (r, z) turned about Z
    Finish Part.ShapeFactory.AddNewShaft(ProfileSketch(path)), name
End Sub

Sub GrooveProfile(name, path)
    ' 'Groove': the closed profile (r, z) cut out all round Z
    Finish Part.ShapeFactory.AddNewGroove(ProfileSketch(path)), name
End Sub

Sub PocketRadial(name, path, angleDeg, r0, r1)
    ' 'Pocket' of a keyway or a cross hole: the closed path (t, z) lies in the plane whose normal
    ' is the radius at angleDeg from X, t in the direction in which the angle grows. It is cut
    ' along that radius from r1 inwards to r0, which is below zero past the axis.
    Dim sk
    Set sk = SketchRadial(path, angleDeg, r1)
    Finish Part.ShapeFactory.AddNewPocket(sk, r1 - r0), name
End Sub

Sub PadRadial(name, path, angleDeg, r0, r1)
    ' 'Fillet', a post of a carrier with its fillets: a path as of PocketRadial, filled along that
    ' radius from r0 outwards to r1.
    Dim sk
    Set sk = SketchRadial(path, angleDeg, r0)
    Finish Part.ShapeFactory.AddNewPad(sk, r1 - r0), name
End Sub

Function SketchRadial(path, angleDeg, r)
    ' a sketch in the plane across the radius at angleDeg, r from the axis; it looks outwards
    Dim plane, sk, f2, c, s
    c = Cos(angleDeg * PI / 180)
    s = Sin(angleDeg * PI / 180)
    Set plane = Part.HybridShapeFactory.AddNewPlaneEquation(c, s, 0, r)
    SetNamed("Construction").AppendHybridShape plane
    Part.UpdateObject plane
    Part.InWorkObject = Part.MainBody
    Set sk = Part.MainBody.Sketches.Add(plane)
    ' decimals throughout: R19 reads a whole number of such an array as no number at all
    sk.SetAbsoluteAxisData Array(c * r, s * r, 0.0, -s, c, 0.0, 0.0, 0.0, 1.0)
    Set f2 = sk.OpenEdition()
    DrawPath f2, path, False
    sk.CloseEdition
    Set SketchRadial = sk
End Function

' A pad grows from its sketch along +Z, a pocket cuts from its sketch along -Z (R19).
Sub PadPathZ(name, path, z0, z1)
    Dim sk
    Set sk = SketchPaths(Array(path), z0)
    Finish Part.ShapeFactory.AddNewPad(sk, z1 - z0), name
End Sub

Sub PadCirclesZ(name, paths, z0, z1)
    Dim sk
    Set sk = SketchPaths(paths, z0)
    Finish Part.ShapeFactory.AddNewPad(sk, z1 - z0), name
End Sub

Sub PadGusset(name, angleDeg, t, corners)
    ' A plate t thick about the plane that holds the Z axis and the direction at angleDeg from X;
    ' corners: Array(r, z) of its outline in that plane, r outwards from the axis.
    Dim hsf, plane, sk, f2, pad, path(), axes(8), i, n
    For i = 0 To 8
        axes(i) = CDbl(0)
    Next
    axes(3) = Cos(angleDeg * PI / 180)      ' H is the direction outwards, V the Z axis
    axes(4) = Sin(angleDeg * PI / 180)
    axes(8) = CDbl(1)
    Set hsf = Part.HybridShapeFactory
    Set plane = hsf.AddNewPlane3Points(RefTo(hsf.AddNewPointCoord(0, 0, 0)), _
        RefTo(hsf.AddNewPointCoord(100 * axes(3), 100 * axes(4), 0)), RefTo(hsf.AddNewPointCoord(0, 0, 100)))
    SetNamed("Construction").AppendHybridShape plane
    Part.UpdateObject plane
    n = UBound(corners) + 1
    ReDim path(n - 1)
    For i = 0 To n - 1
        path(i) = Array("line", corners(i)(0), corners(i)(1), corners((i + 1) Mod n)(0), corners((i + 1) Mod n)(1))
    Next
    Part.InWorkObject = Part.MainBody
    Set sk = Part.MainBody.Sketches.Add(plane)
    sk.SetAbsoluteAxisData axes
    Set f2 = sk.OpenEdition()
    DrawPath f2, path, False
    sk.CloseEdition
    Set pad = Part.ShapeFactory.AddNewPad(sk, t / 2)
    pad.IsSymmetric = True
    Finish pad, name
End Sub

Sub PocketPathZ(name, path, z0, z1)
    Dim sk
    Set sk = SketchPaths(Array(path), z1)
    Finish Part.ShapeFactory.AddNewPocket(sk, z1 - z0), name
End Sub

Sub PocketCirclesZ(name, paths, z0, z1)
    Dim sk
    Set sk = SketchPaths(paths, z1)
    Finish Part.ShapeFactory.AddNewPocket(sk, z1 - z0), name
End Sub

' ---------------------------------------------------------------- round bars and tubes (oil system)
Function BarSketch(x, y, z, ux, uy, uz, r)
    ' a sketch in the main body with the circle of the radius r round the point (x, y, z), on the
    ' plane normal to the unit vector u, which is the side a pad grows to
    Dim plane, f2, n, h1, h2, h3
    Set plane = Part.HybridShapeFactory.AddNewPlaneEquation(ux, uy, uz, x * ux + y * uy + z * uz)
    SetNamed("Construction").AppendHybridShape plane
    Part.UpdateObject plane
    If Abs(uz) < 0.9 Then                   ' the first axis: square to u and to Z, or to u and to X
        n = Sqr(ux * ux + uy * uy)
        h1 = uy / n
        h2 = -ux / n
        h3 = 0
    Else
        n = Sqr(uy * uy + uz * uz)
        h1 = 0
        h2 = uz / n
        h3 = -uy / n
    End If
    Part.InWorkObject = Part.MainBody
    Set BarSketch = Part.MainBody.Sketches.Add(plane)
    BarSketch.SetAbsoluteAxisData Array(CDbl(x), CDbl(y), CDbl(z), CDbl(h1), CDbl(h2), CDbl(h3), _
        CDbl(uy * h3 - uz * h2), CDbl(uz * h1 - ux * h3), CDbl(ux * h2 - uy * h1))
    Set f2 = BarSketch.OpenEdition()
    f2.CreateClosedCircle 0, 0, r
    BarSketch.CloseEdition
End Function

Function Along(a, b)
    ' the unit vector from the point a to the point b, and their distance
    Dim L
    L = Sqr((b(0) - a(0)) ^ 2 + (b(1) - a(1)) ^ 2 + (b(2) - a(2)) ^ 2)
    Along = Array((b(0) - a(0)) / L, (b(1) - a(1)) / L, (b(2) - a(2)) / L, L)
End Function

Sub RodBetween(name, a, b, d)
    ' 'Rod': a round bar of the diameter d from the point a to the point b, a pad
    Dim u
    u = Along(a, b)
    Finish Part.ShapeFactory.AddNewPad(BarSketch(a(0), a(1), a(2), u(0), u(1), u(2), d / 2), u(3)), name
End Sub

Sub DrillBetween(name, a, b, d)
    ' 'Drill': a hole of the diameter d with flat ends from the point a to the point b, a pocket
    Dim u
    u = Along(a, b)
    Finish Part.ShapeFactory.AddNewPocket(BarSketch(b(0), b(1), b(2), u(0), u(1), u(2), d / 2), u(3)), name
End Sub

Function NearlyStraight(a, b, c, r)
    ' whether an arc of the radius r at the corner b of a line from a to c would pass the corner
    ' by less than 0.002 mm. R19 makes no rib along such an arc: seen at 0.0006 mm (a turn of 1.1
    ' degrees with r = 13.6, one of 0.2 with r = 400), while 0.0012 mm works (1.5 degrees with
    ' 13.6). Along the corner without an arc it makes one (seen from 0.2 to 51 degrees), and the
    ' line gets longer by less than a thousandth of a millimetre.
    Dim u, v
    u = Along(a, b)
    v = Along(b, c)
    NearlyStraight = r * ((u(1) * v(2) - u(2) * v(1)) ^ 2 + (u(2) * v(0) - u(0) * v(2)) ^ 2 _
        + (u(0) * v(1) - u(1) * v(0)) ^ 2) / 8 < 0.002 And u(0) * v(0) + u(1) * v(1) + u(2) * v(2) > 0
End Function

Sub TubeAlong(name, points, radii, d, cut)
    ' 'Rib' or, with cut, 'Slot': a circle of the diameter d drawn along a line through the points,
    ' whose corners are rounded with the radii (0: a sharp corner, as a nearly straight one is)
    Dim hsf, line, i, u, sk
    Set hsf = Part.HybridShapeFactory
    Set line = hsf.AddNewPolyline()
    For i = 0 To UBound(points)
        line.InsertElement RefTo(hsf.AddNewPointCoord(points(i)(0), points(i)(1), points(i)(2))), i + 1
    Next
    For i = 0 To UBound(radii)
        If radii(i) > 0 And Not NearlyStraight(points(i), points(i + 1), points(i + 2), radii(i)) Then
            line.SetRadius i + 2, radii(i)
        End If
    Next
    SetNamed("Construction").AppendHybridShape line
    Part.UpdateObject line
    u = Along(points(0), points(1))
    Set sk = BarSketch(points(0)(0), points(0)(1), points(0)(2), u(0), u(1), u(2), d / 2)
    If cut Then
        Finish Part.ShapeFactory.AddNewSlotFromRef(RefTo(sk), RefTo(line)), name
    Else
        Finish Part.ShapeFactory.AddNewRibFromRef(RefTo(sk), RefTo(line)), name
    End If
End Sub

Sub CircPatternZ(name, ofName, count, stepAngle)
    ' the feature ofName count times about AXIS_Z, in the body of that feature
    Dim i, k, of_, axis
    For i = 1 To Part.Bodies.Count
        For k = 1 To Part.Bodies.Item(i).Shapes.Count
            If Part.Bodies.Item(i).Shapes.Item(k).Name = ofName Then
                Set of_ = Part.Bodies.Item(i).Shapes.Item(k)
                Part.InWorkObject = Part.Bodies.Item(i)
            End If
        Next
    Next
    Set axis = AxisZ()
    Finish Part.ShapeFactory.AddNewCircPattern(of_, 1, count, 0, stepAngle, 1, 1, axis, axis, True, 0, True), name
End Sub

Sub HelicalSpace(name, path, xs, ys, lead, rightHand, z0, z1)
    ' 'CloseSurface' in the body 'Tool': the transverse section path at z0 swept along the
    ' helix through (xs, ys, z0) up to z1, with Z as the pulling direction, which keeps the
    ' section in its plane (an exact helicoid). lead: mm per turn.
    Dim hsf, hb, dirZ, start, helix, sk, f2, sweep, tool
    Set hsf = Part.HybridShapeFactory
    Set hb = SetNamed("Construction")
    Set dirZ = hsf.AddNewDirectionByCoord(0, 0, 1)
    Set start = hsf.AddNewPointCoord(xs, ys, z0)
    hb.AppendHybridShape start
    Set helix = hsf.AddNewHelix(AxisZ(), False, RefTo(start), lead, z1 - z0, Not rightHand, 0, 0, False)
    hb.AppendHybridShape helix
    Set sk = hb.HybridSketches.Add(PlaneAt(z0))
    Set f2 = sk.OpenEdition()
    DrawPath f2, path, False
    sk.CloseEdition
    Part.Update
    Set sweep = hsf.AddNewSweepExplicit(RefTo(sk), RefTo(helix))
    sweep.SubType = 3                       ' with a pulling direction
    sweep.PullingDirection = dirZ
    hb.AppendHybridShape sweep
    Part.Update
    Set tool = Part.Bodies.Add()
    tool.Name = "Tool"
    Part.InWorkObject = tool
    Finish Part.ShapeFactory.AddNewCloseSurface(RefTo(sweep)), name
End Sub

Sub LoftSections(name, heights)
    ' 'CloseSurface' in the main body: one surface through closed sections across Z, closed to a
    ' solid by the planes of its ends. heights: the z of the sections from the lowest to the
    ' highest; the outline of section k is the path "<name> k" of the table. Every outline has
    ' the same edges and starts at the same corner, which keeps the surface untwisted.
    Dim hsf, hb, loft, sk, f2, k, path, corner
    Set hsf = Part.HybridShapeFactory
    Set hb = SetNamed("Construction")
    Set loft = hsf.AddNewLoft()
    loft.SectionCoupling = 4                ' corner to corner
    loft.Relimitation = 1                   ' from the first section to the last
    loft.CanonicalDetection = 0
    For k = 0 To UBound(heights)
        path = PathOf(name & " " & (k + 1))
        Set sk = hb.HybridSketches.Add(PlaneAt(heights(k)))
        Set f2 = sk.OpenEdition()
        DrawPath f2, path, False
        sk.CloseEdition
        Set corner = hsf.AddNewPointCoord(path(0)(1), path(0)(2), heights(k))
        hb.AppendHybridShape corner
        Part.Update
        loft.AddSectionToLoft RefTo(sk), 1, RefTo(corner)
    Next
    hb.AppendHybridShape loft
    Part.Update
    Part.InWorkObject = Part.MainBody
    Finish Part.ShapeFactory.AddNewCloseSurface(RefTo(loft)), name
End Sub

Sub RemoveTool(name)
    ' 'Remove': the body 'Tool' taken from the main body
    Part.InWorkObject = Part.MainBody
    Finish Part.ShapeFactory.AddNewRemove(Part.Bodies.Item("Tool")), name
End Sub

Sub HideConstruction()
    ' the planes of the origin and the geometrical sets out of sight
    Dim sel, i
    Set sel = Doc.Selection
    sel.Clear
    sel.Add Part.OriginElements.PlaneXY
    sel.Add Part.OriginElements.PlaneYZ
    sel.Add Part.OriginElements.PlaneZX
    For i = 1 To Part.HybridBodies.Count
        sel.Add Part.HybridBodies.Item(i)
    Next
    sel.VisProperties.SetShow 1
    sel.Clear
End Sub

' ---------------------------------------------------------------- materials
' The library of the job is CAD\malzemeler.CATMaterial. The first part script that finds none
' makes it from the table malzemeler.csv: name, density, Young's modulus, Poisson's ratio, thermal
' expansion, yield strength. A part takes a copy of its material, never a link:
' in R19 a part with a link has no material any more where the library is missing. The material
' is put on the main body and not on the part, because ANSYS reads it from there.

Function LibraryPath()
    LibraryPath = JobRoot & "\CAD\malzemeler.CATMaterial"
End Function

Function MaterialKeys()
    ' the values in the order of the list; R19 keeps what it shows as "Yield Strength" under
    ' the name SAMShearModulus
    MaterialKeys = Array("SAMDensity", "SAMYoungModulus", "SAMPoissonRatio", "SAMThermalExpansion", "SAMShearModulus")
End Function

Function MaterialUnits()
    ' CATIA wants each value as a text with its unit; these are the units of the table
    MaterialUnits = Array("kg_m3", "MPa", "", "_Kdeg", "MPa")
End Function

Sub NeedMaterials()
    Dim lib, all, m, data, lines, v, k, n
    If Fso.FileExists(LibraryPath) Then Exit Sub
    lines = LinesOf(Fso.GetParentFolderName(WScript.ScriptFullName) & "\malzemeler.csv")
    If UBound(lines) < 1 Then Exit Sub      ' the names of the columns alone: no part has a material
    If lines(1) = "" Then Exit Sub
    Set lib = CATIA.Documents.Add("CATMaterial")
    Set Unsaved = lib
    lib.Families.Item(1).Name = "GearboxDesigner"
    Set all = lib.Families.Item(1).Materials
    For n = 1 To UBound(lines)              ' after the names of the columns
        If lines(n) = "" Then Exit For
        v = Split(lines(n), ";")
        If n = 1 Then
            Set m = all.Item(1)             ' a new library holds one material without data
        Else
            Set m = all.Add()
        End If
        m.Name = v(0)
        Set data = m.CreateAnalysisData("SAMIsotropicMaterial")
        For k = 0 To 4
            If v(k + 1) <> "" Then data.PutValue MaterialKeys()(k), v(k + 1) & MaterialUnits()(k)
        Next
    Next
    SafeSaveAs lib, LibraryPath
End Sub

Sub UseMaterial(name)
    ' A copy of the material on the main body. The report gets what the part itself holds of
    ' it, in SI units, and the mass [kg] CATIA has with it.
    Dim before, lib, manager, m, k, s
    before = CATIA.Documents.Count
    Set lib = CATIA.Documents.Read(LibraryPath)
    Set manager = Part.GetItem("CATMatManagerVBExt")
    manager.ApplyMaterialOnBody Part.MainBody, lib.Families.Item(1).Materials.Item(name), 0
    Part.Update
    Set m = Nothing
    manager.GetMaterialOnBody Part.MainBody, m
    For Each k In MaterialKeys()
        s = s & " " & ValueOf(m.AnalysisMaterial, k)
    Next
    Row "material", Ascii(m.Name), "copy", Trim(s)
    Row "catia_mass", "PartBody", "", Doc.GetWorkbench("SPAWorkbench").Inertias.Add(Part.MainBody).Mass
    If CATIA.Documents.Count > before Then CloseIfSaved lib      ' not one the user has open
End Sub

Function ValueOf(data, key)
    ' 0 for a value the material does not have
    Dim v
    On Error Resume Next
    v = 0
    v = data.GetValue(key)
    ValueOf = v
End Function

' ---------------------------------------------------------------- read-back
Sub MeasureBody()
    ' volume [mm3] of the main body, and its mass [kg] at the density CATIA takes for a part
    ' without material (1000 kg/m3)
    Dim m
    m = Doc.GetWorkbench("SPAWorkbench").Inertias.Add(Part.MainBody).Mass
    Row "volume", "PartBody", "", m * 1e6
    Row "spa_mass", "PartBody", "", m
End Sub

Sub MeasureChange(name)
    ' the volume [mm3] the main body has gained by the feature name or, below zero, lost
    Dim v
    v = Doc.GetWorkbench("SPAWorkbench").Inertias.Add(Part.MainBody).Mass * 1e6
    Row "change", Ascii(name), "", v - LastVolume
    LastVolume = v
End Sub

Sub MeasureBox()
    ' the box of the main body along the axes of the part [mm], from extremum points in a set
    ' that is deleted again. The second and third direction single out one point where a whole
    ' edge or face lies farthest.
    Dim hsf, spa, hb, i, k, way(2), extremum, p(2), lim(5), sel
    Set hsf = Part.HybridShapeFactory
    Set spa = Doc.GetWorkbench("SPAWorkbench")
    Set hb = SetNamed("Box")
    For i = 0 To 2
        Set way(i) = hsf.AddNewDirectionByCoord(Abs(i = 0), Abs(i = 1), Abs(i = 2))
    Next
    For k = 0 To 1                          ' least, then largest
        For i = 0 To 2
            Set extremum = hsf.AddNewExtremum(RefTo(Part.MainBody), way(i), k)
            extremum.Direction2 = way((i + 1) Mod 3)
            extremum.ExtremumType2 = 1
            extremum.Direction3 = way((i + 2) Mod 3)
            extremum.ExtremumType3 = 1
            hb.AppendHybridShape extremum
            Part.UpdateObject extremum
            spa.GetMeasurable(RefTo(extremum)).GetPoint p
            lim(3 * k + i) = Round(p(i), 6)
        Next
    Next
    Set sel = Doc.Selection
    sel.Clear
    sel.Add hb
    sel.Delete
    Part.Update
    Row "bbox", "PartBody", "", Join(lim, " ")
End Sub

Sub ListFeatures()
    ' the solid features of every body
    Dim i, s
    For i = 1 To Part.Bodies.Count
        ListBody Part.Bodies.Item(i)
    Next
    ' once a body is taken from another one, Bodies leaves it out; the Remove still has it
    For i = 1 To Part.MainBody.Shapes.Count
        Set s = Part.MainBody.Shapes.Item(i)
        If TypeName(s) = "Remove" Then ListBody s.Body
    Next
End Sub

Sub ListBody(b)
    ' the features of a body, with the number of instances of a pattern, then the body
    Dim k, s, n
    For k = 1 To b.Shapes.Count
        Set s = b.Shapes.Item(k)
        n = 1
        If TypeName(s) = "CircPattern" Then n = s.AngularRepartition.InstancesCount.Value
        Row "feature", Ascii(s.Name), TypeName(s), n
    Next
    Row "body", Ascii(b.Name), "", b.Shapes.Count
End Sub

Sub ListRefs()
    ' the named references that are there and published under their name
    Dim i, k, s, kind, pubs
    Set pubs = Doc.Product.Publications
    For i = 1 To SetNamed("Refs").HybridShapes.Count
        Set s = SetNamed("Refs").HybridShapes.Item(i)
        kind = "line"
        If InStr(TypeName(s), "Plane") > 0 Then kind = "plane"
        For k = 1 To pubs.Count
            If pubs.Item(k).Name = s.Name Then Row "ref", s.Name, kind, 1
        Next
    Next
End Sub

' ---------------------------------------------------------------- assemblies
' The product of the script is Doc.Product. Its instances are named by the script, and the
' references of a constraint are the published ones of the parts: "<instance>/AXIS_Z".
Sub NeedParts(files)
    ' ends the script when a part of the product, or a product in it, has not been built
    Dim f, missing
    For Each f In files
        If ModelOf(f) = "" Then missing = missing & " " & f
    Next
    If missing <> "" Then
        StepName = "NeedParts"
        Fail 53, "not built yet:" & missing, 3
    End If
End Sub

Function PartsListed()
    ' the files of the parts in the table, each once
    Dim row, files
    Set files = CreateObject("Scripting.Dictionary")
    For Each row In AllRows
        files(row(1)) = True
    Next
    PartsListed = files.Keys
End Function

Function ModelOf(file)
    ' the path of CAD\<file>.CATPart or, without one, CAD\<file>.CATProduct, "" for neither
    ModelOf = JobRoot & "\CAD\" & file & ".CATPart"
    If Not Fso.FileExists(ModelOf) Then ModelOf = JobRoot & "\CAD\" & file & ".CATProduct"
    If Not Fso.FileExists(ModelOf) Then ModelOf = ""
End Function

Sub NewProduct(number, title)
    ' a new product document with its number, which is read back
    Set Placed = CreateObject("Scripting.Dictionary")
    Set Held = CreateObject("Scripting.Dictionary")
    NeedFreeNumber number
    NoteNumber number
    Set Doc = CATIA.Documents.Add("Product")
    Set Unsaved = Doc
    Doc.Product.PartNumber = number
    Doc.Product.DescriptionRef = title
    Row "part_number", Ascii(Doc.Product.PartNumber), "", 1
End Sub

Sub AddInstance(file, name, place)
    ' an instance of CAD\<file>.CATPart or .CATProduct; place: its X, Y and Z axes, then its position
    Dim all, inst
    Set all = Doc.Product.Products
    all.AddComponentsFromFiles Array(ModelOf(file)), "All"
    Set inst = all.Item(all.Count)
    inst.Name = name
    inst.Move.Apply place
    Placed.Add name, place
End Sub

Sub AddListed()
    ' The instances of the table that the product does not have yet, each at its place. Each is a
    ' step of its own, so that the report names the one that fails.
    Dim row, there, place(11), k
    Set there = CreateObject("Scripting.Dictionary")
    For k = 1 To Doc.Product.Products.Count
        there(Doc.Product.Products.Item(k).Name) = True
    Next
    For Each row In AllRows
        If Not there.Exists(row(0)) Then
            BeginStep row(0)
            For k = 0 To 11
                place(k) = row(k + 2)
            Next
            AddInstance row(1), row(0), place
        End If
    Next
End Sub

Sub PaintListed()
    ' every instance of the table in its colour
    PaintRows AllRows, False
End Sub

Sub PaintPale()
    ' every instance of the table in a pale shade of its colour
    PaintRows AllRows, True
End Sub

Sub PaintRows(rows, isPale)
    ' the instances of these rows, all those of one colour and opacity together
    Dim row, looks, look, c, k
    Set looks = CreateObject("Scripting.Dictionary")
    For Each row In rows
        If row(17) <> "" Then               ' one without a colour keeps those of its parts
            look = ""
            For k = 14 To 16
                c = row(k)
                If isPale Then c = Int(0.35 * c + 0.65 * 225 + 0.5)     ' 65 % of a light grey
                look = look & c & " "
            Next
            look = look & row(17)
            If Not looks.Exists(look) Then looks.Add look, CreateObject("Scripting.Dictionary")
            looks.Item(look).Item(row(0)) = True
        End If
    Next
    For Each look In looks.Keys
        c = Split(look, " ")
        PaintInstances looks.Item(look).Keys, CLng(c(0)), CLng(c(1)), CLng(c(2)), CLng(c(3))
    Next
End Sub

Sub PaintInstances(names, r, g, b, opacity)
    ' the colour of these instances in the product, 0 to 255; the parts keep theirs
    Dim sel, name
    Set sel = Doc.Selection
    sel.Clear
    For Each name In names
        sel.Add Doc.Product.Products.Item(name)
    Next
    sel.VisProperties.SetRealColor r, g, b, 1
    sel.VisProperties.SetRealOpacity opacity, 1
    sel.Clear
End Sub

Function Published(ref)
    ' "<instance>/<reference>" as a reference of the product
    Set Published = Doc.Product.CreateReferenceFromName(Doc.Product.PartNumber & "/" & Replace(ref, "/", "/!"))
End Function

Function AddFix(instName)
    Dim path
    path = Doc.Product.PartNumber & "/" & instName & "/"
    Set AddFix = Doc.Product.Connections("CATIAConstraints").AddMonoEltCst(0, _
        Doc.Product.CreateReferenceFromName(path & "!" & path))     ' catCstTypeReference
End Function

Sub FixInstance(name, instName)
    ' the instance stays where it is
    Dim c
    On Error Resume Next
    Set c = AddFix(instName)
    Hold name, "fix", instName, c, Err.Number
End Sub

Sub AxisOnAxis(name, instName, a, b)
    ' the axis a of the instance on the line of the axis b
    Dim c
    On Error Resume Next
    Set c = Doc.Product.Connections("CATIAConstraints").AddBiEltCst(2, Published(a), Published(b))
    Hold name, "coincidence", instName, c, Err.Number                ' 2: catCstTypeOn
End Sub

Sub PlaneFromPlane(name, instName, a, b, distance)
    ' the plane b at the signed distance from the plane a of the instance
    Dim c
    On Error Resume Next
    Set c = Doc.Product.Connections("CATIAConstraints").AddBiEltCst(1, Published(a), Published(b))
    If Err.Number = 0 Then c.Dimension.Value = distance
    Hold name, "offset", instName, c, Err.Number                     ' 1: catCstTypeDistance
End Sub

Sub Hold(name, kind, instName, c, failed)
    ' notes a constraint; one that could not be made is no error of the script
    Err.Clear
    If failed = 0 Then c.Name = name
    Held.Add name, Array(kind, instName, failed)
End Sub

Function Met(name)
    ' whether CATIA has the constraint and calls it satisfied (catCstStatusOK, 0)
    Dim s
    On Error Resume Next
    s = -1
    s = Doc.Product.Connections("CATIAConstraints").Item(name).Status
    Met = False
    If Err.Number = 0 Then Met = (s = 0)
End Function

Sub SettleConstraints()
    ' Updates the product and writes what became of each constraint. One that was not made or
    ' is not met is deleted, and its instance fixed at its place in the plan unless it already
    ' is ('fallback_fix').
    Dim name, h, result, fixed, again, all
    Set all = Doc.Product.Connections("CATIAConstraints")
    Set result = CreateObject("Scripting.Dictionary")
    Set fixed = CreateObject("Scripting.Dictionary")
    again = False
    TryUpdate
    For Each name In Held.Keys
        h = Held(name)
        If h(2) = 0 And Met(name) Then
            result.Add name, "ok"
            If h(0) = "fix" Then fixed.Add h(1), True
        Else
            again = True
            result.Add name, "failed"
        End If
    Next
    If again Then
        For Each name In Held.Keys
            If result(name) = "failed" And Held(name)(2) = 0 Then all.Remove name
        Next
        For Each name In Placed.Keys
            Doc.Product.Products.Item(name).Position.SetComponents Placed(name)
        Next
        For Each name In Held.Keys
            h = Held(name)
            If result(name) = "failed" And h(0) <> "fix" Then
                If Not fixed.Exists(h(1)) Then
                    AddFix(h(1)).Name = h(1) & "-yedek"
                    fixed.Add h(1), True
                End If
                result(name) = "fallback_fix"
            End If
        Next
    End If
    Doc.Product.Update
    For Each name In Held.Keys
        If result(name) = "ok" Then If Not Met(name) Then result(name) = "failed"
        Row "constraint", name, Held(name)(0), result(name)
    Next
End Sub

Sub TryUpdate()
    ' an update that stops at a constraint says so in the status of that constraint
    On Error Resume Next
    Doc.Product.Update
End Sub

Sub ListInstances()
    ' every instance of the tree with the number of its part and its place
    Dim i, k, inst, place(11), s
    For i = 1 To Doc.Product.Products.Count
        Set inst = Doc.Product.Products.Item(i)
        inst.Position.GetComponents place
        s = place(0)
        For k = 1 To 11
            s = s & " " & place(k)
        Next
        Row "instance", Ascii(inst.Name), Ascii(inst.PartNumber), s
    Next
End Sub

Sub MeasureClashes()
    ' CATIA's own check of every part against every other one: a row for each two that run into
    ' each other, with the depth [mm], then their number. Parts that touch are no clash. The
    ' check belongs to DMU Space Analysis; without its licence the last row says 'none'.
    Dim checks, one, k, c, n
    n = "none"
    On Error Resume Next
    Set checks = Doc.Product.GetTechnologicalObject("Clashes")
    Set one = checks.Add
    one.ComputationType = 0                 ' catClashComputationTypeBetweenAll
    one.InterferenceType = 0                ' catClashInterferenceTypeContact: contacts and clashes
    one.Compute
    If Err.Number = 0 Then
        n = 0
        For k = 1 To one.Conflicts.Count
            Set c = one.Conflicts.Item(k)
            If c.Type = 0 Then              ' catConflictTypeClash
                n = n + 1
                Row "clash", Ascii(c.FirstProduct.Name), Ascii(c.SecondProduct.Name), Abs(c.Value)
            End If
        Next
        If Err.Number <> 0 Then n = "none"
        checks.Remove checks.Count
    End If
    Row "clashes", "", "", n
End Sub

' ---------------------------------------------------------------- the moving assembly
' A mechanism of DMU Kinematics. A joint sets the constraints it needs itself. Every
' instance that turns has a revolute joint with an angle command, and a formula that gives
' the angle from the time of the simulation: 'Simulation with Laws' plays them together.
Sub NewMechanism(ground)
    ' the mechanism of the product; everything turns in the instance ground
    Set Turning = CreateObject("Scripting.Dictionary")
    Set Mech = Doc.Product.GetTechnologicalObject("Mechanisms").Add()
    Mech.FixedPart = Doc.Product.Products.Item(ground)
End Sub

Sub TieInstance(name, instName, onto)
    ' the instance moves as one with the instance onto
    Dim refs(1), j
    Set refs(0) = Published(onto & "/AXIS_Z")
    Set refs(1) = Published(instName & "/AXIS_Z")
    Set j = Mech.AddJoint("CATKinRigidJoint", refs)
    j.Name = name
    Row "joint", name, "rigid", "ok"
End Sub

Sub TurnInstance(name, instName, onto, axis, height, perSecond)
    ' The instance turns about the axis of the instance onto, its plane REF_A at height above
    ' that of onto. perSecond: the angle in a second, as the text of a formula.
    Dim refs(3), j, all, k, n, c, angle
    Set all = Doc.Product.Connections("CATIAConstraints")
    n = all.Count
    Set refs(0) = Published(axis)
    Set refs(1) = Published(instName & "/AXIS_Z")
    Set refs(2) = Published(onto & "/REF_A")
    Set refs(3) = Published(instName & "/REF_A")
    Set j = Mech.AddJoint("CATKinRevoluteJoint", refs)
    j.Name = name
    SetDistance n, height                   ' the joint has put the two planes together
    Set c = Mech.AddCommand("CATKinAngleCmd", j)
    c.Name = instName
    angle = Mech.Name & "\Commands\" & instName & "\Angle"
    Doc.Product.Relations.CreateFormula instName & "-yasa", "", Doc.Product.Parameters.Item(angle), _
        "`" & Mech.Name & "\KINTime` / 1s * " & perSecond
    Turning.Add instName, angle
    Row "joint", name, "revolute", "ok"
End Sub

Sub SetDistance(n, height)
    ' the distance of the offset among the constraints after the first n; the list also counts
    ' items that cannot be reached by number
    Dim all, k, kind, done
    Set all = Doc.Product.Connections("CATIAConstraints")
    done = False
    On Error Resume Next
    For k = n + 1 To all.Count
        kind = -1
        kind = all.Item(k).Type
        If kind = 1 Then
            Err.Clear
            all.Item(k).Dimension.Value = height
            done = (Err.Number = 0)
        End If
    Next
    On Error GoTo 0
    If Not done Then Err.Raise 5, "SetDistance", "the joint has no distance between its planes"
End Sub

Sub PutBack()
    ' every instance at its place in the assembly
    Dim name
    For Each name In Placed.Keys
        Doc.Product.Products.Item(name).Position.SetComponents Placed(name)
    Next
    Doc.Product.Update
End Sub

Sub MoveTo(seconds)
    ' solves the mechanism at a time of the simulation, with the angles its formulas give
    Dim angles(), name, k
    ReDim angles(Turning.Count - 1)
    Doc.Product.Parameters.Item(Mech.Name & "\KINTime").Value = seconds
    k = 0
    For Each name In Turning.Keys
        angles(k) = Doc.Product.Parameters.Item(Turning(name)).Value
        k = k + 1
    Next
    Mech.PutCommandValues angles
End Sub

Sub CheckMotion(times)
    ' The place of every instance at these times [s], as the mechanism of CATIA gives it. At
    ' the last one the instances are brought there and looked at for clashes: teeth that do
    ' not turn at the ratio of their tooth counts run into each other. Then all goes back.
    Dim t, name, place(11), k, s
    PutBack
    For Each t In times
        MoveTo t
        For Each name In Placed.Keys
            Mech.GetProductMotion Doc.Product.Products.Item(name), place
            s = place(0)
            For k = 1 To 11
                s = s & " " & place(k)
            Next
            Row "motion", name, t, s
        Next
    Next
    For Each name In Placed.Keys
        Mech.GetProductMotion Doc.Product.Products.Item(name), place
        Doc.Product.Products.Item(name).Position.SetComponents place
    Next
    MeasureClashes
    MoveTo 0
    PutBack
End Sub

Sub OpenMotion(file)
    ' the saved moving assembly CAD\<file>.CATProduct, for the pictures of a film
    Dim k, inst, place, c, n
    Set Placed = CreateObject("Scripting.Dictionary")
    Set Turning = CreateObject("Scripting.Dictionary")
    Set Doc = CATIA.Documents.Open(JobRoot & "\CAD\" & file & ".CATProduct")
    Set Mech = Doc.Product.GetTechnologicalObject("Mechanisms").Item(1)
    For k = 1 To Doc.Product.Products.Count
        Set inst = Doc.Product.Products.Item(k)
        ReDim place(11)
        inst.Position.GetComponents place
        Placed.Add inst.Name, place
    Next
    For k = 1 To Mech.NbCommands
        n = Mech.Commands.Item(k).Name
        Turning.Add n, Mech.Name & "\Commands\" & n & "\Angle"
    Next
End Sub

Sub HideInstances(names)
    Dim sel, name
    Set sel = Doc.Selection
    sel.Clear
    For Each name In names
        sel.Add Doc.Product.Products.Item(name)
    Next
    sel.VisProperties.SetShow 1
    sel.Clear
End Sub

Sub FilmMotion(folder, count, seconds)
    ' count pictures Aktarim\<folder>\0001.jpg ... of the turning gears, seconds of the
    ' simulation apart, seen from the side of the propeller and a little from above. The
    ' formulas are read once, at 1 s: the angles grow with the time.
    Dim view, k, i, name, place(11), path, inst, rate(), angles()
    ReDim rate(Turning.Count - 1)
    ReDim angles(Turning.Count - 1)
    Doc.Product.Parameters.Item(Mech.Name & "\KINTime").Value = 1
    i = 0
    For Each name In Turning.Keys
        rate(i) = Doc.Product.Parameters.Item(Turning(name)).Value
        i = i + 1
    Next
    Set inst = CreateObject("Scripting.Dictionary")
    For Each name In Placed.Keys
        inst.Add name, Doc.Product.Products.Item(name)
    Next
    path = JobRoot & "\Aktarim"
    NeedFolder path
    path = path & "\" & folder
    NeedFolder path
    Set view = Camera()
    For k = 1 To count
        For i = 0 To UBound(rate)
            angles(i) = rate(i) * (k - 1) * seconds
        Next
        Mech.PutCommandValues angles
        CATIA.RefreshDisplay = False
        For Each name In inst.Keys
            Mech.GetProductMotion inst(name), place
            If Moved(Placed(name), place) Then inst(name).Position.SetComponents place
        Next
        CATIA.RefreshDisplay = True
        view.Update
        view.CaptureToFile 5, path & "\" & Right("000" & k, 4) & ".jpg"     ' catCaptureFormatJPEG
    Next
End Sub

Function Camera()
    ' the window without its tree, white, seen from the side of the propeller and a little from
    ' above, with all that is shown now in it
    CATIA.ActiveWindow.Layout = 1           ' catWindowGeomOnly
    Set Camera = CATIA.ActiveWindow.ActiveViewer
    Camera.PutBackgroundColor Array(1, 1, 1)
    Camera.RenderingMode = 1                ' catRenderShadingWithEdges
    Camera.Viewpoint3D.PutSightDirection Array(-0.62, -0.36, -0.7)
    Camera.Viewpoint3D.PutUpDirection Array(-0.24, 0.93, -0.27)
    Camera.Update
    Camera.Reframe                          ' to a ball around the parts, which leaves a wide rim
    Camera.Viewpoint3D.Zoom = 1.3 * Camera.Viewpoint3D.Zoom
End Function

Function Moved(a, b)
    ' whether two places differ, so that what stands in the housing is left alone
    Dim k
    Moved = False
    For k = 0 To 11
        If Abs(a(k) - b(k)) > 0.0000001 Then Moved = True
    Next
End Function

Sub LeaveMotion()
    ' Closes the film's document and leaves the saved assembly as it was: the turned copy is
    ' saved under another name, so that no changed document is closed, and deleted.
    Dim copy, n
    copy = JobRoot & "\Aktarim\" & Fso.GetBaseName(WScript.ScriptName) & ".CATProduct"
    If Fso.FileExists(copy) Then Fso.DeleteFile copy, True
    On Error Resume Next
    Doc.SaveAs copy
    Err.Clear
    n = CloseIfSaved(Doc)
    Row "closed", "", "", Abs(n)
    If n Then Fso.DeleteFile copy, True
    Err.Clear
End Sub

Sub HideConstraints()
    ' the symbols of the constraints out of sight, they stay in the tree; for the eye only, so
    ' an item that cannot be reached is passed over, as the anchor of the fixed part of a
    ' mechanism. (Selection.Search is no way to it: R19 has ended there with an error.)
    Dim sel, all, k
    On Error Resume Next
    Set sel = Doc.Selection
    Set all = Doc.Product.Connections("CATIAConstraints")
    sel.Clear
    For k = 1 To all.Count
        sel.Add all.Item(k)
    Next
    sel.VisProperties.SetShow 1
    sel.Clear
End Sub

Sub SaveProduct()
    ' saves the product, closes its document and gives the file its name
    HideConstraints
    SafeSaveAs Doc, JobRoot & "\CAD\" & PartFile & ".CATProduct"
End Sub

' ---------------------------------------------------------------- bolts, nuts, washers and pins
' They come from the parts catalogue that was installed with CATIA. Each of its models is one part with
' a design table: a line for every size of the standard. The files of the catalogue are only read;
' what the script makes of them is saved in the folder CAD of the job.

Function CatalogueFolder()
    ' the folder with the models of the ISO standards, "" when this CATIA was installed without them
    Dim folder
    CatalogueFolder = ""
    For Each folder In Split(CATIA.SystemService.Environ("CATStartupPath"), ";")
        folder = folder & "\components\MechanicalStandardParts\ISO_Standards\Models"
        If CatalogueFolder = "" And Fso.FolderExists(folder) Then CatalogueFolder = folder
    Next
End Function

Function CatalogueModel(standard)
    ' the file of a standard in that folder
    Select Case standard
    Case "ISO 4014"
        CatalogueModel = "ISO_4014_GRADES_A_B_HEXAGON_HEAD_BOLT.CATPart"
    Case "ISO 4017"
        CatalogueModel = "ISO_4017_GRADES_A_B_HEXAGON_HEAD_SCREW.CATPart"
    Case "ISO 4032"
        CatalogueModel = "ISO_4032_HEXAGON_NUT_STYLE_1.CATPart"
    Case "ISO 7089"
        CatalogueModel = "ISO_7089_PLAIN_WASHER_GRADE_A_NORMAL_SERIES.CATPart"
    Case "ISO 8734"
        CatalogueModel = "ISO_8734_STEEL_PARALLEL_PIN.CATPart"
    Case Else
        CatalogueModel = standard & ".CATPart"
    End Select
End Function

Sub MakePieces()
    ' Each piece of the table once, as a part in the folder CAD. A piece the catalogue does not have
    ' leaves the table, so that the product is made without it; the report names it. Without a
    ' catalogue the script ends here.
    Dim folder, line, made, kept(), n
    folder = CatalogueFolder
    If folder = "" Then
        Row "catalogue", "", "", 0
        WScript.Echo "no_catalogue;" & PartFile
        EndReport
        WScript.Quit 0
    End If
    Row "catalogue", "", "", 1
    Set made = CreateObject("Scripting.Dictionary")
    n = 0
    For Each line In AllRows
        If line(18) = "" Then
            made(line(1)) = "ok"                ' a product of the job, not a piece
        ElseIf Not made.Exists(line(1)) Then
            BeginStep line(1)
            made(line(1)) = MakePiece(folder & "\" & CatalogueModel(line(18)), line(1), line(19))
            Row "piece", line(1), line(18) & " " & line(19), made(line(1))
        End If
        If made(line(1)) = "ok" Then
            ReDim Preserve kept(n)
            kept(n) = line
            n = n + 1
        End If
    Next
    TableRows = kept
End Sub

Function MakePiece(path, file, size)
    ' CAD\<file>.CATPart: the model of the catalogue in this size. "ok", or why there is none:
    ' "no_model", "no_size", or "in_use" when the user has the model open.
    Dim target, sizes, k, found
    MakePiece = "ok"
    target = JobRoot & "\CAD\" & file & ".CATPart"
    If Fso.FileExists(target) Then Exit Function
    MakePiece = "no_model"
    If Not Fso.FileExists(path) Then Exit Function
    MakePiece = "in_use"
    Before = CATIA.Documents.Count
    Set Doc = CATIA.Documents.Open(path)
    If CATIA.Documents.Count = Before Then Exit Function
    Set Unsaved = Doc
    Set sizes = SizesOf(Doc.Part)
    found = 0
    For k = 1 To sizes.ConfigurationsNb         ' the first line of the table has the names of its columns
        If InStr(sizes.CellAsString(k + 1, 1), " " & size & " ") > 0 Then
            found = k
            Exit For
        End If
    Next
    If found = 0 Then
        MakePiece = "no_size"
        PutAway Doc, file
        Exit Function
    End If
    sizes.Configuration = found
    Doc.Part.Update
    Doc.Product.PartNumber = file
    SafeSaveAs Doc, target
    MakePiece = "ok"
End Function

Function SizesOf(aPart)
    ' the design table of a part
    Dim k
    For k = 1 To aPart.Relations.Count
        If TypeName(aPart.Relations.Item(k)) = "DesignTable" Then
            Set SizesOf = aPart.Relations.Item(k)
            Exit Function
        End If
    Next
    Err.Raise 5, "SizesOf", "the model has no design table"
End Function

Sub FixListed()
    ' every instance of the table stays where it is
    Dim line
    For Each line In AllRows
        FixInstance line(0) & "-sabit", line(0)
    Next
End Sub

' ---------------------------------------------------------------- exports
' STEP, IGES and STL of a saved part or product, to Aktarim. What CATIA writes depends on
' settings of the user; the script changes three of them for as long as it runs. They are
' only changed in the open CATIA, never saved to its settings files.
Function StepSettings()
    Set StepSettings = CATIA.SettingControllers.Item("CATSdeStepSettingCtrl")
End Function

Function ViewSettings()
    Set ViewSettings = CATIA.SettingControllers.Item("CATVizVisualizationSettingCtrl")
End Function

Function SettingsFile()
    SettingsFile = JobRoot & "\GeriOkuma\catia.export.alerts"
End Function

Sub UseExportSettings(sag)
    ' STEP by the protocol AP214 (AttAP 2) and an assembly as one file with its geometry
    ' (AttASM 1; with 0 CATIA writes the tree alone), an STL whose chords lie at most sag [mm]
    ' off the surface; on the outside of a tube elbow those of both directions add up.
    ' The values of the user are noted in a file first, as those of KeepAlerts are; a note that
    ' is there is of a script that was stopped, and it counts.
    Dim f
    If Not Fso.FileExists(SettingsFile) Then
        Set f = Fso.CreateTextFile(SettingsFile)
        ' as texts: a number handed to WriteLine itself gets the decimal sign of Windows
        f.WriteLine "" & StepSettings.AttAP
        f.WriteLine "" & StepSettings.AttASM
        f.WriteLine "" & ViewSettings.Viz3DFixedAccuracy
        f.Close
    End If
    StepSettings.AttAP = 2
    StepSettings.AttASM = 1
    ViewSettings.Viz3DFixedAccuracy = sag
End Sub

Sub RestoreExportSettings()
    Dim f, v(2), k
    On Error Resume Next
    If Not Fso.FileExists(SettingsFile) Then Exit Sub
    Set f = Fso.OpenTextFile(SettingsFile)
    For k = 0 To 2
        v(k) = f.ReadLine
    Next
    f.Close
    If Err.Number <> 0 Then Exit Sub
    StepSettings.AttAP = CInt(v(0))
    StepSettings.AttASM = CInt(v(1))
    ViewSettings.Viz3DFixedAccuracy = CDbl(Replace(v(2), ",", "."))
    If Err.Number = 0 Then Fso.DeleteFile SettingsFile
End Sub

Function Wants(ext)
    ' whether this format is asked for: all of them, or those the script was started with
    Dim a
    Wants = (WScript.Arguments.Count = 0)
    For Each a In WScript.Arguments
        If a = ext Then Wants = True
    Next
End Function

Sub OpenSaved(name)
    ' the document CAD\<name>, only to be read; one the user has open stays open afterwards
    Dim path
    path = JobRoot & "\CAD\" & name
    If Not Fso.FileExists(path) Then Err.Raise 53, "OpenSaved", name & " is not built yet"
    Before = CATIA.Documents.Count
    Set Doc = CATIA.Documents.Open(path)
    OnlyRead = (CATIA.Documents.Count > Before)
End Sub

Sub MeasureArea()
    ' the area [mm2] of the main body, which the surfaces of its IGES file have to add up to
    Dim ref
    Set Part = Doc.Part
    Set ref = RefTo(Part.MainBody)
    Row "area", "PartBody", "", Doc.GetWorkbench("SPAWorkbench").GetMeasurable(ref).Area * 1e6
End Sub

Sub ExportAs(file, ext)
    ' Aktarim\<file>.<ext> of the open document. A file that is there is not replaced. CATIA
    ' writes to a temporary folder first, so that no half file gets the name. R19 sometimes
    ' raises an error on an ExportData that has written the file, as on a SaveAs: the export
    ' counts when the file is there and has its end.
    Dim name, folder, temp, clean, n, d
    name = file & "." & ext
    folder = JobRoot & "\Aktarim"
    If Fso.FileExists(folder & "\" & name) Then
        Row "export", name, ext, "skipped_exists"
        Exit Sub
    End If
    NeedFolder folder
    NeedFolder folder & "\tmp"
    temp = folder & "\tmp\" & name
    clean = folder & "\tmp\" & file & "-temiz." & ext
    If Fso.FileExists(temp) Then Fso.DeleteFile temp, True
    On Error Resume Next
    Doc.ExportData temp, ext
    n = Err.Number
    d = Err.Description
    On Error GoTo 0
    If Not IsWhole(temp, ext) Then
        If n = 0 Then n = 53
        Err.Raise n, "ExportAs", "CATIA wrote no whole " & name & ". " & d
    End If
    Select Case ext
    Case "stp"
        CleanStep temp, clean, name
    Case "igs"
        CleanIges temp, clean
    Case Else
        Fso.MoveFile temp, clean
    End Select
    Fso.MoveFile clean, folder & "\" & name
    If Fso.FileExists(temp) Then Fso.DeleteFile temp, True
    Row "export", name, ext, Fso.GetFile(folder & "\" & name).Size
End Sub

Function IsWhole(path, ext)
    ' whether the file ends as a file of its format does
    Dim f, size, tail
    IsWhole = False
    If Not Fso.FileExists(path) Then Exit Function
    size = Fso.GetFile(path).Size
    If size = 0 Then Exit Function
    Set f = Fso.OpenTextFile(path)
    If size > 400 Then f.Skip size - 400
    tail = f.ReadAll
    f.Close
    Select Case ext
    Case "stp"
        IsWhole = (InStr(tail, "END-ISO-10303-21;") > 0)
    Case "igs"
        IsWhole = (InStr(tail, "T      1") > 0)
    Case "stl"
        IsWhole = (InStr(tail, "endsolid") > 0)
    Case "pdf"
        IsWhole = (InStr(tail, "%%EOF") > 0)
    Case "dxf"
        IsWhole = (InStr(tail, "EOF") > 0)
    End Select
End Function

Sub CleanStep(source, target, name)
    ' The STEP file with its own name in FILE_NAME, where CATIA puts the whole path and with it
    ' the name of the Windows user. Nothing behind the header is touched.
    Dim a, b, head, line, find
    Set a = Fso.OpenTextFile(source)
    Do
        line = a.ReadLine
        head = head & line & vbCrLf
    Loop Until Trim(line) = "ENDSEC;" Or a.AtEndOfStream
    Set find = New RegExp
    find.Pattern = "FILE_NAME\s*\(\s*'(?:[^']|'')*'"
    If Not find.Test(head) Then Err.Raise 5, "CleanStep", "no FILE_NAME in the header"
    head = find.Replace(head, "FILE_NAME('" & name & "'")
    Set b = Fso.CreateTextFile(target, True)
    b.Write head
    CopyRest a, b
End Sub

Sub CleanIges(source, target)
    ' The IGES file without the author and the organisation of its global section (parameters
    ' 21 and 22), where CATIA puts the names of the Windows user and of the computer. The
    ' section is written anew, 72 columns to a line, broken behind a comma only, and its lines
    ' counted again in the last record.
    Dim a, b, line, kind, all, p, n, k, text, rows, record
    Set a = Fso.OpenTextFile(source)
    Set b = Fso.CreateTextFile(target, True)
    all = ""
    n = 0
    Do Until a.AtEndOfStream
        line = a.ReadLine
        kind = Mid(line, 73, 1)
        If kind = "G" Then
            all = all & Left(line, 72)
        ElseIf kind = "T" Then
            record = Left(line, 8) & "G" & Right(Space(7) & n, 7) & Mid(line, 17)
            b.WriteLine record
        Else
            If all <> "" And n = 0 Then
                p = GlobalParameters(all)
                p(20) = ""
                p(21) = ""
                text = ""
                For k = 0 To UBound(p)
                    rows = p(k) & ","
                    If k = UBound(p) Then rows = p(k) & ";"
                    If Len(text) + Len(rows) > 72 Then
                        n = n + 1
                        b.WriteLine Left(text & Space(72), 72) & "G" & Right(Space(7) & n, 7)
                        text = ""
                    End If
                    text = text & rows
                Next
                n = n + 1
                b.WriteLine Left(text & Space(72), 72) & "G" & Right(Space(7) & n, 7)
            End If
            b.WriteLine line
        End If
    Loop
    CloseText a
    CloseText b
    If n = 0 Then Err.Raise 5, "CleanIges", "no global section"
End Sub

Function GlobalParameters(text)
    ' the parameters of a global section between their commas; a text is written <n>H<n letters>
    ' and may hold a comma itself
    Dim list(), count, k, start, digits
    count = 0
    start = 1
    k = 1
    Do While k <= Len(text)
        digits = 0
        Do While IsNumeric(Mid(text, k + digits, 1)) And Mid(text, k + digits, 1) <> " "
            digits = digits + 1
        Loop
        If digits > 0 And Mid(text, k + digits, 1) = "H" And Trim(Mid(text, start, k - start)) = "" Then
            k = k + digits + 1 + CLng(Mid(text, k, digits))
        ElseIf Mid(text, k, 1) = "," Or Mid(text, k, 1) = ";" Then
            ReDim Preserve list(count)
            list(count) = Trim(Mid(text, start, k - start))
            count = count + 1
            start = k + 1
            If Mid(text, k, 1) = ";" Then Exit Do
            k = k + 1
        Else
            k = k + 1
        End If
    Loop
    If count < 22 Then Err.Raise 5, "GlobalParameters", "the global section has only " & count & " parameters"
    GlobalParameters = list
End Function

Sub CloseText(f)
    ' a text file, never a document of CATIA: those are closed by CloseIfSaved alone
    f.Close
End Sub

Sub CopyRest(a, b)
    ' the rest of the open text a to b, a million letters at a time; both are closed
    Do Until a.AtEndOfStream
        b.Write a.Read(1000000)
    Loop
    CloseText a
    CloseText b
End Sub

Sub CloseSaved()
    ' closes the document of OpenSaved unless it was open before
    If CATIA.Documents.Count > Before Then Row "closed", "", "", Abs(CloseIfSaved(Doc)) Else Row "closed", "", "", 1
End Sub

' ---------------------------------------------------------------- an exported file read again
Sub Reopen(name)
    ' Opens Aktarim\<name> as any other program would get it. Doc is the document CATIA makes
    ' of it; what Open returns for an assembly is no document that can be used.
    Dim path, k
    path = JobRoot & "\Aktarim\" & name
    If Not Fso.FileExists(path) Then Err.Raise 53, "Reopen", name & " is not there"
    If Fso.GetFile(path).Size = 0 Then Err.Raise 53, "Reopen", name & " is empty"
    Before = CATIA.Documents.Count
    CATIA.Documents.Open path
    If CATIA.Documents.Count = Before Then Err.Raise 5, "Reopen", "CATIA made no document of " & name
    Set Doc = CATIA.Documents.Item(Before + 1)
    For k = Before + 1 To CATIA.Documents.Count
        If TypeName(CATIA.Documents.Item(k)) = "ProductDocument" Then Set Doc = CATIA.Documents.Item(k)
    Next
End Sub

Sub MeasureReopened()
    ' the places of the instances, and of every part its volume [mm3], or the number and the
    ' area [mm2] of its surfaces where the file has no solid
    Dim k, d
    If TypeName(Doc) = "ProductDocument" Then ListInstances
    For k = Before + 1 To CATIA.Documents.Count
        Set d = CATIA.Documents.Item(k)
        If TypeName(d) = "PartDocument" Then
            If d.Part.MainBody.Shapes.Count > 0 Then
                Row "solid", Ascii(d.Product.PartNumber), "", _
                    d.GetWorkbench("SPAWorkbench").Inertias.Add(d.Part.MainBody).Mass * 1e6
            Else
                MeasureSurfaces d
            End If
        End If
    Next
End Sub

Sub MeasureSurfaces(d)
    Dim spa, i, k, n, area, shapes
    Set spa = d.GetWorkbench("SPAWorkbench")
    n = 0                                   ' a file that is cut off opens as an empty part
    area = 0
    For i = 1 To d.Part.HybridBodies.Count
        Set shapes = d.Part.HybridBodies.Item(i).HybridShapes
        For k = 1 To shapes.Count
            area = area + spa.GetMeasurable(d.Part.CreateReferenceFromObject(shapes.Item(k))).Area * 1e6
            n = n + 1
        Next
    Next
    Row "surfaces", Ascii(d.Product.PartNumber), n, area
End Sub

Sub PutAwayReopened()
    ' Closes what Reopen has opened. These documents were never saved, and a changed document is
    ' not closed: they are saved in Aktarim\tmp first, closed and deleted there. An error of a
    ' SaveAs is passed over, as R19 raises it on files that are whole: CloseIfSaved asks the
    ' document. What cannot be closed stays open and is told by the row closed; what was
    ' measured holds all the same.
    Dim folder, k, d, names(), n, isClosed
    folder = JobRoot & "\Aktarim\tmp"
    NeedFolder folder
    On Error Resume Next
    n = 0
    For k = Before + 1 To CATIA.Documents.Count
        Set d = CATIA.Documents.Item(k)
        If TypeName(d) = "PartDocument" And TypeName(Doc) = "ProductDocument" Then
            ReDim Preserve names(n)
            names(n) = folder & "\" & d.Name
            If Fso.FileExists(names(n)) Then Fso.DeleteFile names(n), True
            d.SaveAs names(n)
            n = n + 1
        End If
    Next
    ReDim Preserve names(n)
    names(n) = folder & "\" & Doc.Name
    If Fso.FileExists(names(n)) Then Fso.DeleteFile names(n), True
    Doc.SaveAs names(n)
    Err.Clear
    isClosed = CloseIfSaved(Doc)
    Err.Clear
    Row "closed", "", "", Abs(isClosed)
    If isClosed And CATIA.Documents.Count = Before Then
        For k = 0 To n
            Fso.DeleteFile names(k), True
        Next
    End If
    Err.Clear
End Sub

' ---------------------------------------------------------------- the steps of the assembly
Sub OpenStages(file, folder)
    ' the saved assembly CAD\<file>.CATProduct for a picture of every step, in Aktarim\<folder>
    NeedFolder JobRoot & "\Aktarim"
    NeedFolder JobRoot & "\Aktarim\" & folder
    Set Placed = CreateObject("Scripting.Dictionary")   ' AddInstance writes the parts it adds here
    Set Doc = CATIA.Documents.Open(JobRoot & "\CAD\" & file & ".CATProduct")
    Camera
End Sub

Function RowsIn(number, word)
    ' the rows of the table with this word in the column of this step, an empty Array for none
    Dim row, list(), n
    n = 0
    RowsIn = Array()
    If number < 1 Then Exit Function
    For Each row In AllRows
        If row(17 + number) = word Then
            ReDim Preserve list(n)
            list(n) = row
            n = n + 1
        End If
    Next
    If n > 0 Then RowsIn = list
End Function

Sub ShowStep(number)
    ' What is in place in a step of the assembly, pale, and in their colours the parts it adds;
    ' those of the step before are pale again.
    Dim names, word, row
    Set names = CreateObject("Scripting.Dictionary")
    For Each word In Array("there", "new")
        For Each row In RowsIn(number, word)
            names(row(0)) = True
        Next
    Next
    ShowOnly names.Keys
    PaintRows RowsIn(number - 1, "new"), True
    PaintRows RowsIn(number, "new"), False
End Sub

Sub ShowOnly(names)
    ' these instances alone are to be seen
    Dim sel, k, name
    Set sel = Doc.Selection
    sel.Clear
    For k = 1 To Doc.Product.Products.Count
        sel.Add Doc.Product.Products.Item(k)
    Next
    sel.VisProperties.SetShow 1
    sel.Clear
    For Each name In names
        sel.Add Doc.Product.Products.Item(name)
    Next
    sel.VisProperties.SetShow 0
    sel.Clear
End Sub

Sub TakePicture(folder, number)
    ' Aktarim\<folder>\<number, two digits>.jpg of what is shown now
    Dim view
    Set view = CATIA.ActiveWindow.ActiveViewer
    view.Update
    view.CaptureToFile 5, JobRoot & "\Aktarim\" & folder & "\" & Two(number) & ".jpg"
End Sub
