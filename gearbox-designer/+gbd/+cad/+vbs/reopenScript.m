function txt = reopenScript()
%REOPENSCRIPT The CATIA script that opens an exported file again and measures it.
%   txt = gbd.cad.vbs.reopenScript(): the text of kontrol.vbs, ASCII with CR LF line ends. It is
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

line = {gbd.cad.vbs.loadLibrary('kontrol.vbs <file> - opens an exported file again and measures it')
    'If WScript.Arguments.Count <> 1 Then'
    '    WScript.Echo "kontrol.vbs needs the name of one file in the folder Aktarim"'
    '    WScript.Quit 3'
    'End If'
    'OpenReport "kontrol-" & Replace(WScript.Arguments(0), ".", "-")'
    'Connect'
    'On Error Resume Next'};
step = {'Reopen', 'Reopen WScript.Arguments(0)'; 'Measure', 'MeasureReopened'; 'PutAway', 'PutAwayReopened'};
for k = 1:size(step, 1)
    line = [line; {''; ['BeginStep ' gbd.cad.vbs.lit(step{k, 1})]; step{k, 2}; 'Check'}]; %#ok<AGROW>
end
txt = strrep(strjoin([line; {''; 'EndReport'; ''}], newline), newline, sprintf('\r\n'));
end
