' sketch.vbs - a free drawing of the app in CATIA V5 R19: the sketch of a new part, or a
' drawing with its paper.
'
' The script gbd.sketch.out.catia writes names it as its library after catlib.vbs. What to draw stands in
' cizim.txt beside the script, Unicode, one element a line, numbers with a decimal point:
'   N;x;y                          an end that lines and arcs share (sketch), numbered from 0
'   L;n1;n2;aux                    a line between two of them; aux 1: a construction element
'   A;xc;yc;r;a0;a1;n1;n2;aux      an arc, anticlockwise from a0 to a1 [rad]
'   C;xc;yc;r;aux                  a circle
'   P;x;y                          a point
' and for a drawing, where the ends are written out:
'   S;size;lying                   the paper (CATIA's number: 2 to 6 for A0 to A4), 1: landscape
'   V;x;y;scale                    where the origin of the drawing lies on the paper [mm]
'   B                              what follows lies on the paper itself, [mm] from its corner
'   Y;width;type                   the look of the lines that follow, CATIA's numbers
'   L;x1;y1;x2;y2   A;xc;yc;r;a0;a1   C;xc;yc;r
'   T;x;y;height;angle;text        a text, the middle of its left end at (x, y), angle [deg]
' Lengths in mm of the drawing. A drawing is in its real size in the view, and the view has
' the scale of the paper, so a dimension added in CATIA shows the real length.

Function DataLines()
    Dim f
    Set f = Fso.OpenTextFile(Fso.GetParentFolderName(WScript.ScriptFullName) & "\cizim.txt", 1, False, -1)
    DataLines = Split(f.ReadAll, vbLf)
    f.Close
End Function

' ---------------------------------------------------------------- the sketch of a part
Sub DrawSketch(title)
    ' a sketch on the XY plane of the new part, its lines tied end to end
    Dim sk, f2, one, e, node(), px(), py(), n, a, b, cur
    Set sk = Part.MainBody.Sketches.Add(Part.OriginElements.PlaneXY)
    sk.Name = title
    Set f2 = sk.OpenEdition()
    n = 0
    ReDim node(1023), px(1023), py(1023)
    For Each one In DataLines()
        e = Split(one, ";")
        Set cur = Nothing
        If UBound(e) > 0 Then
            Select Case e(0)
            Case "N"
                If n > UBound(node) Then ReDim Preserve node(2 * n), px(2 * n), py(2 * n)
                px(n) = CDbl(e(1))
                py(n) = CDbl(e(2))
                Set node(n) = f2.CreatePoint(px(n), py(n))
                n = n + 1
            Case "L"
                a = CLng(e(1))
                b = CLng(e(2))
                Set cur = f2.CreateLine(px(a), py(a), px(b), py(b))
                cur.StartPoint = node(a)
                cur.EndPoint = node(b)
                If e(3) = "1" Then cur.Construction = True
            Case "A"
                Set cur = f2.CreateCircle(CDbl(e(1)), CDbl(e(2)), CDbl(e(3)), CDbl(e(4)), CDbl(e(5)))
                cur.StartPoint = node(CLng(e(6)))
                cur.EndPoint = node(CLng(e(7)))
                If e(8) = "1" Then cur.Construction = True
            Case "C"
                Set cur = f2.CreateClosedCircle(CDbl(e(1)), CDbl(e(2)), CDbl(e(3)))
                If e(4) = "1" Then cur.Construction = True
            Case "P"
                f2.CreatePoint CDbl(e(1)), CDbl(e(2))
            End Select
        End If
    Next
    sk.CloseEdition
    Part.InWorkObject = Part.MainBody
    Part.Update
    MeasureCurves sk.GeometricElements
End Sub

Sub MeasureCurves(elements)
    ' the number of lines and arcs CATIA holds and the sum of the lengths it measures
    Dim i, e, t(1), n, total
    n = 0
    total = 0
    For i = 1 To elements.Count
        Set e = elements.Item(i)
        If e.GeometricType = 3 Or e.GeometricType = 5 Then       ' lines, circles and arcs
            e.GetParamExtents t
            total = total + e.GetLengthAtParam(t(0), t(1))
            n = n + 1
        End If
    Next
    Row "curves", "", "", n
    Row "length", "", "", Round(total, 6)
End Sub

' ---------------------------------------------------------------- a drawing
Sub DrawSheet(title)
    ' a new drawing: the view with the drawing in its real size, then frame and title block
    Dim sheet, view, f2, one, e, cur, style, t, n, look
    Set Doc = CATIA.Documents.Add("Drawing")
    Set Unsaved = Doc
    Doc.Standard = 1                        ' catISO
    Set sheet = Doc.Sheets.ActiveSheet
    sheet.Scale = 1
    Set look = Doc.Selection
    look.Clear
    n = 0
    style = ""
    For Each one In DataLines()
        e = Split(one, ";", 6)
        Set cur = Nothing
        If UBound(e) >= 0 Then
            Select Case e(0)
            Case "S"
                sheet.PaperSize = CLng(e(1))
                sheet.Orientation = CLng(e(2))
            Case "V"
                Set view = sheet.Views.Add(title)
                view.x = CDbl(e(1))
                view.y = CDbl(e(2))
                view.Scale = CDbl(e(3))
                view.Activate
                Set f2 = view.Factory2D
            Case "B"
                Dress look, style
                MeasureCurves view.GeometricElements
                sheet.Views.Item("Background View").Activate
                Set view = sheet.Views.ActiveView
                Set f2 = view.Factory2D
            Case "Y"
                Dress look, style
                style = e(1) & ";" & e(2)
            Case "L"
                Set cur = f2.CreateLine(CDbl(e(1)), CDbl(e(2)), CDbl(e(3)), CDbl(e(4)))
            Case "A"
                Set cur = f2.CreateCircle(CDbl(e(1)), CDbl(e(2)), CDbl(e(3)), CDbl(e(4)), CDbl(e(5)))
            Case "C"
                Set cur = f2.CreateClosedCircle(CDbl(e(1)), CDbl(e(2)), CDbl(e(3)))
            Case "T"
                Set t = view.Texts.Add(e(5), CDbl(e(1)), CDbl(e(2)))
                t.SetFontName 0, 0, "Arial (TrueType)"
                t.SetFontSize 0, 0, CDbl(e(3))
                t.AnchorPosition = 2        ' the middle of the left end
                t.x = CDbl(e(1))
                t.y = CDbl(e(2))
                If CDbl(e(4)) <> 0 Then t.Angle = CDbl(e(4))
                n = n + 1
            End Select
        End If
        If Not cur Is Nothing Then look.Add cur
    Next
    Dress look, style
    Row "texts", "", "", n
    sheet.Views.Item("Main View").Activate
    Doc.Update
End Sub

Sub Dress(look, style)
    ' width and type of the lines selected since the last call
    Dim s
    If look.Count > 0 And style <> "" Then
        s = Split(style, ";")
        look.VisProperties.SetRealWidth CLng(s(0)), 1
        look.VisProperties.SetRealLineType CLng(s(1)), 1
    End If
    look.Clear
End Sub

Sub ExportSheet(file)
    ' The drawing as the PDF CATIA itself writes, for checking its size. R19 raises an error on
    ' an export that has written its file, so the file counts.
    Dim path, n, d
    path = JobRoot & "\Aktarim\" & file & ".pdf"
    NeedFolder JobRoot & "\Aktarim"
    On Error Resume Next
    Doc.ExportData path, "pdf"
    n = Err.Number
    d = Err.Description
    Err.Clear
    If Not Fso.FileExists(path) Then Fail n, "no PDF: " & d, 3
End Sub
