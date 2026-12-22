SetLocale 1033
' open_product.vbs <file>: opens the assembly beside this script and tells how many of its
' instances have found their part, and how many documents that are; closes what it opened
Dim CATIA, fso, doc, k, n, there, seen, alerts
Set fso = CreateObject("Scripting.FileSystemObject")
Set CATIA = GetObject(, "CATIA.Application")
alerts = CATIA.DisplayFileAlerts
CATIA.DisplayFileAlerts = False
Set doc = CATIA.Documents.Open(fso.GetParentFolderName(WScript.ScriptFullName) & "\" & WScript.Arguments(0))
n = doc.Product.Products.Count
Set seen = CreateObject("Scripting.Dictionary")
there = 0
On Error Resume Next
For k = 1 To n
    Err.Clear
    seen(doc.Product.Products.Item(k).ReferenceProduct.Parent.FullName) = True
    If Err.Number = 0 Then there = there + 1
Next
Err.Clear
WScript.Echo "instances " & n & " loaded " & there & " parts " & seen.Count
k = False
k = doc.Saved
If Err.Number = 0 And k Then doc.Close
CATIA.DisplayFileAlerts = alerts
