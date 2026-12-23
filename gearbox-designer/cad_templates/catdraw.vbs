SetLocale 1033
' catdraw.vbs - makes a CATDrawing from the data file of a sheet (gbd.cad.drw.sheetFile).
' Loaded after catlib.vbs by the scripts <id>-resim.vbs. Views, sections and dimensions are
' objects of CATIA; the frame, the title block, tables, notes, signs and tolerance frames are
' drawn in the background view with the same lines, circles, arcs and texts as the preview of
' the app. Lengths in mm. Release 19 is enough.

' its TrueType version: with the name "Arial" alone the PDF gets stroke letters without the Turkish ones
Const DRW_FONT = "Arial (TrueType)"
Const LINE_FULL = 1, LINE_CHAIN = 4         ' line types
Const DIM_LINEAR = 0, DIM_RADIUS = 5, DIM_DIAMETER = 9

Dim Recs, Drawing, Sheet, Source, ReadOnlySource
Dim Views, Scales, Origins                  ' by the name of a view: the view, its scale, its origin on the sheet
Dim Frames                                  ' and the view its axes and dimensions stand in, another one only for a turned view

Sub StartSheet(id)
    ' the report GeriOkuma\<id>.check.csv, whose rows name the sheet
    StartReport id & ".check", "Resimler\" & id & ".CATDrawing"
    PartFile = id
End Sub

Sub ReadSheetData(name)
    ' the records of Resimler\<name>, UTF-8, fields separated by tabs
    Dim s
    Set s = CreateObject("ADODB.Stream")
    s.Type = 2
    s.Charset = "utf-8"
    s.Open
    s.LoadFromFile JobRoot & "\Resimler\" & name
    Recs = Split(s.ReadText, vbCrLf)
    s.Close
End Sub

Function Records(kind)
    ' the records of a kind, an array of arrays of fields
    Dim r, n, list
    list = Array()
    n = 0
    For Each r In Recs
        If Left(r, Len(kind) + 1) = kind & vbTab Then
            ReDim Preserve list(n)
            list(n) = Split(r, vbTab)
            n = n + 1
        End If
    Next
    Records = list
End Function

Sub NewDrawing()
    ' a drawing to ISO on the paper of the sheet, lying
    Dim f
    f = Records("sheet")(0)
    If f(5) <> "prims" Then Err.Raise 5, "NewDrawing", "tolerance frames are drawn here, not " & f(5)
    Set Source = Doc
    ReadOnlySource = OnlyRead
    OnlyRead = False
    Set Doc = CATIA.Documents.Add("Drawing")
    Set Drawing = Doc
    Drawing.Standard = 1                    ' catISO
    Set Sheet = Drawing.Sheets.ActiveSheet
    Sheet.PaperSize = CLng(f(2))
    Sheet.Orientation = 1
    Sheet.Scale = 1
    Set Views = CreateObject("Scripting.Dictionary")
    Set Scales = CreateObject("Scripting.Dictionary")
    Set Origins = CreateObject("Scripting.Dictionary")
    Set Frames = CreateObject("Scripting.Dictionary")
End Sub

' ---------------------------------------------------------------- views

Sub AddViews()
    ' A view with a parent after its parent. Then CATIA draws nothing on the screen until
    ' UpdateDrawing, which saves time. The views need the screen: without it CATIA gives the cut
    ' faces a hatching so wide that small faces get no line, and it puts a thick frame round these.
    Dim f, again
    Do
        again = False
        For Each f In Records("view")
            If Not Views.Exists(f(1)) Then
                If f(3) = "" Or f(2) = "front" Or Views.Exists(f(3)) Then
                    StepName = "AddViews " & f(1)
                    AddView f
                    again = True
                End If
            End If
        Next
    Loop While again
    CATIA.RefreshDisplay = False
End Sub

Sub AddView(f)
    ' The view of the record f; its origin comes to its place after the first update, as CATIA
    ' puts the middle of a new section there.
    Dim v, g, x, y
    x = CDbl(f(11))
    y = CDbl(f(12))
    If f(2) = "section" Then
        Set v = CutView(f)
        Set g = v.GenerativeBehavior
    Else
        Set v = EmptyView(f)
        Set g = v.GenerativeBehavior
        If f(2) = "front" Then
            g.DefineFrontView CDbl(f(5)), CDbl(f(6)), CDbl(f(7)), CDbl(f(8)), CDbl(f(9)), CDbl(f(10))
        Else
            g.DefinePolygonalDetailView BoxPath(f), Views(f(3)).GenerativeBehavior
        End If
        g.Update
    End If
    If f(2) = "section" And f(18) <> "" Then
        g.DefinePolygonalClippingView BoxPath(f)
        g.Update
    End If
    v.xAxisData = x
    v.yAxisData = y
    Do While v.Texts.Count > 0              ' the name CATIA writes: the sheet has its own
        v.Texts.Remove 1
    Loop
    v.SetViewName CStr(f(1)), CStr(f(4)), "" ' the letter stands at the cut in the parent
    Views.Add f(1), v
    If v.Angle <> 0 Then
        Set v = Sheet.Views.Add(CStr(f(1)) & "_olculer")
        v.Scale = CDbl(f(13))
        v.xAxisData = x
        v.yAxisData = y
    End If
    Frames.Add f(1), v
    Scales.Add f(1), CDbl(f(13))
    Origins.Add f(1), Array(x, y)
End Sub

Function EmptyView(f)
    ' a view of the part at the place and scale of the record, not yet told what it shows
    Dim v
    Set v = Sheet.Views.Add(CStr(f(1)))
    v.GenerativeBehavior.Document = Source.Product
    v.Scale = CDbl(f(13))
    v.x = CDbl(f(11))
    v.y = CDbl(f(12))
    Set EmptyView = v
End Function

Function BoxPath(f)
    ' the box of a partial view as a closed path
    BoxPath = Array(CDbl(f(18)), CDbl(f(19)), CDbl(f(20)), CDbl(f(19)), CDbl(f(20)), CDbl(f(21)), _
        CDbl(f(18)), CDbl(f(21)), CDbl(f(18)), CDbl(f(19)))
End Function

Function CutView(f)
    ' A section seen as the sheet wants it. Which way CATIA looks at a cut follows from the
    ' direction of its line and the side: the first of the four pairs whose horizontal and
    ' vertical directions are those of the record, if need be with the view turned by less than a
    ' right angle. Each try has a view of its own: one that is defined again keeps what it has drawn.
    Dim k, side, a, kind, parent, v, g, turn
    kind = "SectionView"
    If f(22) = "0" Then kind = "SectionCut"
    Set parent = Views(f(3)).GenerativeBehavior
    For k = 0 To 3
        side = k Mod 2
        If k < 2 Then
            a = Array(CDbl(f(14)), CDbl(f(15)), CDbl(f(16)), CDbl(f(17)))
        Else
            a = Array(CDbl(f(16)), CDbl(f(17)), CDbl(f(14)), CDbl(f(15)))
        End If
        Set v = EmptyView(f)
        Set g = v.GenerativeBehavior
        g.DefineSectionView a, kind, "Offset", CInt(side), parent
        g.Update
        turn = TurnOf(g, f)
        If Abs(turn) < 1.57 Then
            If Abs(turn) > 0.0001 Then v.Angle = turn
            Set CutView = v
            Exit Function
        End If
        Sheet.Views.Remove v.Name
    Next
    Err.Raise 5, "CutView", "CATIA shows the section " & f(1) & " in none of its four ways as the sheet does"
End Function

Function TurnOf(g, f)
    ' the angle [rad] by which the view has to be turned to have the directions of the record f; 9
    ' when it is seen from the other side
    Dim h(2), v(2), i, c, s, c2, s2
    g.GetProjectionPlane h(0), h(1), h(2), v(0), v(1), v(2)
    For i = 0 To 2                          ' the axes of the view along those of the record
        c = c + h(i) * CDbl(f(5 + i))
        s = s + h(i) * CDbl(f(8 + i))
        c2 = c2 + v(i) * CDbl(f(8 + i))
        s2 = s2 - v(i) * CDbl(f(5 + i))
    Next
    TurnOf = 9
    If Abs(c - c2) + Abs(s - s2) > 0.001 Or Abs(c * c + s * s - 1) > 0.001 Or c < 0.001 Then Exit Function
    TurnOf = Atn(s / c)
End Function

Sub AddAxes()
    ' the centre lines, thin with dashes and dots, and the edges of what the model does not have
    Dim f, v, e, list
    Set list = CreateObject("Scripting.Dictionary")
    For Each f In Records("axis")
        Set v = Frames(f(1))
        v.Activate
        If f(2) = "line" Then
            Set e = v.Factory2D.CreateLine(CDbl(f(3)), CDbl(f(4)), CDbl(f(5)), CDbl(f(6)))
        Else
            Set e = v.Factory2D.CreateClosedCircle(CDbl(f(3)), CDbl(f(4)), CDbl(f(5)))
        End If
        list.Add list.Count, e
    Next
    Style list.Items, 0.25, LINE_CHAIN
    list.RemoveAll
    For Each f In Records("edge")
        Set v = Frames(f(1))
        v.Activate
        list.Add list.Count, v.Factory2D.CreateLine(CDbl(f(2)), CDbl(f(3)), CDbl(f(4)), CDbl(f(5)))
    Next
    Style list.Items, 0.5, LINE_FULL
End Sub

Sub Style(list, width, kind)
    ' the width [mm] of lines as one of the numbers CATIA has for it, and their type, all in one
    ' step: a selection for each takes a quarter of a second. The views of CATIA have 0.13 and
    ' 0.35 mm, so the thin and thick lines of the sheet, 0.25 and 0.5 mm, become these.
    Dim n, e
    If UBound(list) < 0 Then Exit Sub
    n = 1                                   ' 0.13 mm
    If width > 0.4 Then n = 2               ' 0.35 mm
    If width > 0.6 Then n = 3               ' 0.7 mm
    With Drawing.Selection
        .Clear
        For Each e In list
            .Add e
        Next
        .VisProperties.SetRealWidth n, 1
        .VisProperties.SetRealLineType kind, 1
        .Clear
    End With
End Sub

Sub Hide(list)
    Dim e
    Drawing.Selection.Clear
    For Each e In list
        Drawing.Selection.Add e
    Next
    Drawing.Selection.VisProperties.SetShow 1
    Drawing.Selection.Clear
End Sub

' ---------------------------------------------------------------- dimensions

Sub AddDims()
    Dim f
    For Each f In Records("dim")
        StepName = "AddDims " & f(1)
        AddDim f
    Next
End Sub

Sub AddDim(f)
    ' A dimension of CATIA between two points, or on a circle, that lie where the record says.
    ' CATIA measures it; the texts beside the value are its own too. What is read on the sheet is
    ' a text in the letters of the sheet that follows the dimension: automation cannot give
    ' the value itself this font, and the letters it has are half as wide again.
    Dim v, d, e, a, b, x, y, r, t, k
    Set v = Frames(f(2))
    v.Activate
    x = OnView(f(2), 0, f(9))
    y = OnView(f(2), 1, f(10))
    If f(3) = "linear" Or f(3) = "diameter" Then
        Set a = v.Factory2D.CreatePoint(CDbl(f(5)), CDbl(f(6)))
        Set b = v.Factory2D.CreatePoint(CDbl(f(7)), CDbl(f(8)))
        k = 1
        If f(4) = "v" Then k = 2
        Set d = v.Dimensions.Add(DIM_LINEAR, Array(a, b), Array(x, y, x, y), k)
        Hide Array(a, b)
    Else
        r = Sqr((CDbl(f(7)) - CDbl(f(5))) ^ 2 + (CDbl(f(8)) - CDbl(f(6))) ^ 2)
        Set e = v.Factory2D.CreateClosedCircle(CDbl(f(5)), CDbl(f(6)), r)
        k = DIM_DIAMETER
        If f(3) = "radius" Then k = DIM_RADIUS
        Set d = v.Dimensions.Add(k, Array(e), Array(x, y), 3)
        Hide Array(e)
    End If
    d.MoveValue x, y, 0, 0                  ' the place given to Add does not know the scale
    If Between(f, x, y) Then d.ValueAutoMode = 1            ' in the middle, even when CATIA finds it too long
    d.Name = CStr(f(1))
    d.GetValue.SetBaultText 1, CStr(f(12)), CStr(f(13)), "", ""
    d.ValueDisplay = 2
    If f(3) = "radius" Or f(3) = "hole" Then
        ' the leader bends at the place and goes on level under the text. Tried in R19: part 4 is
        ' the bend; part 1 leaves it 15 mm outside the circle whatever the place is
        d.GetDimLine.DimLineGraphRep = 1    ' catDimLine2Parts
        d.MoveValue x, y, 4, 0
    End If
    Set t = PutText(v, f(15), OnView(f(2), 0, f(17)), OnView(f(2), 1, f(18)), CDbl(f(16)), "cm")
    If f(19) = "1" Then t.Angle = 90
    t.AssociativeElement = d
    If f(14) = "1" Then t.ActivateFrame 1       ' catRectangle; FrameType does nothing to a text without a frame
End Sub

Function Between(f, x, y)
    ' whether the value at x, y stands between the arrows of the dimension f
    Dim p, i
    Between = False
    If f(3) <> "linear" And f(3) <> "diameter" Then Exit Function
    p = x
    i = 5
    If f(4) = "v" Then
        p = y
        i = 6
    End If
    Between = (p - CDbl(f(i))) * (p - CDbl(f(i + 2))) < 0
End Function

Function OnView(name, i, place)
    ' a place on the sheet as a coordinate of a view, 0 for h and 1 for v
    OnView = (CDbl(place) - Origins(name)(i)) / Scales(name)
End Function

Function PutText(v, text, x, y, h, anchor)
    ' A text whose capitals are h high; anchor l, c, r and then b, m or t: the base line, the
    ' middle or the top of the capitals
    Dim t, n
    Set t = v.Texts.Add(CStr(text), x, y)
    t.SetFontName 0, 0, DRW_FONT
    t.SetFontSize 0, 0, h
    n = InStr("tmb", Right(anchor, 1)) + 10 + 3 * (InStr("lcr", Left(anchor, 1)) - 1)
    t.AnchorPosition = n
    t.x = x
    t.y = y
    Set PutText = t
End Function

' ---------------------------------------------------------------- what is drawn

Sub DrawPrims()
    ' everything beside views and dimensions, in the background view
    Dim f, v, e, t, width, lists
    Set lists = CreateObject("Scripting.Dictionary")       ' the elements of each width
    Set v = Sheet.Views.Item("Background View")
    v.Activate
    For Each f In Records("prim")
        If f(1) = "text" Then
            Set t = PutText(v, f(13), CDbl(f(2)), CDbl(f(3)), CDbl(f(9)), f(10))
            If f(7) <> "" Then t.Angle = CDbl(f(7))
        Else
            Set e = Shape(v, f)
            If Not lists.Exists(f(12)) Then lists.Add f(12), CreateObject("Scripting.Dictionary")
            lists(f(12)).Add lists(f(12)).Count, e
        End If
    Next
    StepName = "DrawPrims styles"
    For Each width In lists.Keys
        Style lists(width).Items, CDbl(width), LINE_FULL
    Next
End Sub

Function Shape(v, f)
    ' a line, circle or arc of the sheet
    Dim e, rad
    rad = Atn(1) / 45
    Select Case f(1)
    Case "line"
        Set e = v.Factory2D.CreateLine(CDbl(f(2)), CDbl(f(3)), CDbl(f(4)), CDbl(f(5)))
    Case "circle"
        Set e = v.Factory2D.CreateClosedCircle(CDbl(f(2)), CDbl(f(3)), CDbl(f(6)))
    Case "arc"
        Set e = v.Factory2D.CreateCircle(CDbl(f(2)), CDbl(f(3)), CDbl(f(6)), CDbl(f(7)) * rad, CDbl(f(8)) * rad)
    End Select
    Set Shape = e
End Function

Sub UpdateDrawing()
    CATIA.RefreshDisplay = True
    Drawing.Update
    Sheet.Views.Item("Background View").Activate
    Sheet.Views.Item("Main View").Activate
    CATIA.ActiveWindow.ActiveViewer.Reframe
End Sub

' ---------------------------------------------------------------- files and report

Sub ExportSheet(id)
    ' PDF and DXF in Aktarim; a file that is there stays (ExportAs)
    ExportAs id, "pdf"
    ExportAs id, "dxf"
End Sub

Sub ListChecklist()
    ' Reads the drawing back: views, dimensions, texts, and the number of lines, circles and arcs of
    ' the background view. The texts are in UTF-8, which the other rows are too, as they are ASCII.
    Dim f, v, d, a, b, c, e, n, i, s, kinds, turn(1)
    s = ""
    Set kinds = CreateObject("Scripting.Dictionary")
    For Each f In Records("dim")
        kinds.Add f(1), f(3)
    Next
    For Each f In Records("view")
        Set v = Views(f(1))
        v.GetViewName a, b, c               ' CATIA puts a '-' behind the name of a section
        s = s & Line("view", a, f(2), v.Scale)
    Next
    For Each f In Records("view")
        Set v = Frames(f(1))
        For i = 1 To v.Dimensions.Count
            Set d = v.Dimensions.Item(i)
            d.GetValue.GetBaultText 1, a, b, c, e
            s = s & Line("dim", d.Name, kinds(d.Name), d.GetValue.Value)
            s = s & Line("dimtext", d.Name, "before", a) & Line("dimtext", d.Name, "after", b)
        Next
    Next
    Set v = Sheet.Views.Item("Background View")
    For i = 1 To v.Texts.Count
        s = s & Line("text", i, "", v.Texts.Item(i).Text)
    Next
    n = Array(0, 0, 0)
    For i = 1 To v.GeometricElements.Count
        Set e = v.GeometricElements.Item(i)
        Select Case TypeName(e)
        Case "Line2D"
            n(0) = n(0) + 1
        Case "Circle2D"
            e.GetParamExtents turn          ' the angles it begins and ends at
            If turn(1) - turn(0) < 6.28 Then n(2) = n(2) + 1 Else n(1) = n(1) + 1
        End Select
    Next
    s = s & Line("geom", "line", "", n(0)) & Line("geom", "circle", "", n(1)) & Line("geom", "arc", "", n(2))
    AddText s
End Sub

Function Line(item, name, kind, value)
    Line = PartFile & ";" & item & ";" & name & ";" & kind & ";" & value & vbCrLf
End Function

Sub AddText(text)
    ' rows with letters outside ASCII at the end of the report, in UTF-8 without a mark
    Dim s, b
    Set s = CreateObject("ADODB.Stream")
    s.Type = 2
    s.Charset = "utf-8"
    s.Open
    s.LoadFromFile Report
    s.Position = s.Size
    s.WriteText text
    Set b = CreateObject("ADODB.Stream")
    b.Type = 1
    b.Open
    s.Position = 0
    s.Type = 1
    If s.Size > 2 Then
        If AscB(MidB(s.Read(3), 1, 1)) = 239 Then s.Position = 3 Else s.Position = 0
    End If
    s.CopyTo b
    b.SaveToFile Report, 2
    b.Close
    s.Close
End Sub

Sub SaveDrawing(id)
    ' the drawing under its name, then the part or product it shows is closed again
    SafeSaveAs Drawing, JobRoot & "\Resimler\" & id & ".CATDrawing"
    If ReadOnlySource Then CloseIfSaved Source
End Sub
