function txt = reopenScript()
%REOPENSCRIPT The CATIA script that opens an exported file again and measures it.
%   txt = gbd.cad.vbs.reopenScript(): the text of kontrol.wsf (gbd.cad.vbs.scriptFile). It is
%   started with the name of one file of the folder Aktarim, 'RGB-montaj.stp', and takes
%   one file at a time, so that each has a time limit of its own: a message of CATIA that
%   waits for an answer stops the script, not the job.
%
%   The question boxes about files are off while it runs, as in every script. The report
%   GeriOkuma\kontrol-<name>-<format>.csv has the places of the instances of an assembly and
%   per part the volume of its solid (rows solid) or the number and the area of its surfaces
%   (rows surfaces). The documents CATIA makes of the file are saved in a temporary folder,
%   closed and deleted. CATIA leaves a window 'Transfer completed' for a STEP file, which no
%   script can close; it stops nothing.

line = {''; ''' The name of the file comes behind the name of the script.'
    'If WScript.Arguments.Count <> 1 Then'
    '    WScript.Echo "kontrol.wsf needs the name of one file in the folder Aktarim"'
    '    WScript.Quit 3'
    'End If'
    'OpenReport "kontrol-" & Replace(WScript.Arguments(0), ".", "-")'
    'Connect'
    'On Error Resume Next'};
line = [line
    gbd.cad.vbs.step('The exported file, opened by CATIA as a new document', 'Reopen', 'Reopen WScript.Arguments(0)')
    gbd.cad.vbs.step('Its solids or surfaces, measured for the comparison', 'Measure', 'MeasureReopened')
    gbd.cad.vbs.step('The new document closed and deleted; the exported file stays', 'PutAway', 'PutAwayReopened')
    {''; 'EndReport'}];
txt = gbd.cad.vbs.scriptFile('kontrol.wsf', ['opens an exported file again and measures it. ' ...
    'The name of the file comes behind it, for example kontrol.wsf RGB-01-001.stp'], line);
end
