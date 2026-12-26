SetLocale 1033
' probe.vbs - asks a running CATIA for its version.
'
' Prints ok;<version>;<release>;<service pack>, or no_catia;<error number> with exit code 2.
' Connects to a CATIA that is already open and never starts one; opens and changes no
' document. Run with the 32-bit script host (gbd.cad.probe):
'   C:\Windows\SysWOW64\cscript.exe //nologo probe.vbs

Dim app, config, answer
On Error Resume Next
Set app = GetObject(, "CATIA.Application")
If Err.Number = 0 Then Set config = app.SystemConfiguration
If Err.Number = 0 Then answer = "ok;" & config.Version & ";" & config.Release & ";" & config.ServicePack
If Err.Number <> 0 Then
    WScript.Echo "no_catia;" & Err.Number
    WScript.Quit 2
End If
WScript.Echo answer
