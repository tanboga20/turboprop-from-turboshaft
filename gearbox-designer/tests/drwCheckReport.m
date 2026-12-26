function text = drwCheckReport(K)
%DRWCHECKREPORT The report CATIA would write of a sheet that came out exactly as planned.
%   text = drwCheckReport(K)
%
%   K a checklist (gbd.cad.drw.checklist), text that of GeriOkuma/<K.id>.check.csv.
%
%   Shared helper of the tests (not a test itself).

r = {sprintf('%s;start;;;2026-12-22T03:00:00', K.id)};
for v = K.views
    r{end + 1} = sprintf('%s;view;%s;%s;%.10g', K.id, v.name, v.type, v.scale); %#ok<AGROW>
end
for d = K.dims
    r{end + 1} = sprintf('%s;dim;%s;;%.10g', K.id, d.name, d.value); %#ok<AGROW>
    r{end + 1} = sprintf('%s;dimtext;%s;before;%s', K.id, d.name, d.before); %#ok<AGROW>
    r{end + 1} = sprintf('%s;dimtext;%s;after;%s', K.id, d.name, d.after); %#ok<AGROW>
end
for k = 1:numel(K.texts)
    r{end + 1} = sprintf('%s;text;%d;;%s', K.id, k, K.texts(k).text); %#ok<AGROW>
end
for f = K.frames
    r{end + 1} = sprintf('%s;gdt;%s;%s;%s', K.id, f.name, f.type, f.text); %#ok<AGROW>
end
for type = {'line', 'circle', 'arc'}
    r{end + 1} = sprintf('%s;geom;%s;;%d', K.id, type{1}, K.drawn.(type{1})); %#ok<AGROW>
end
for e = K.exports
    r{end + 1} = sprintf('%s;export;%s;%s;1000', K.id, e.name, e.type); %#ok<AGROW>
end
r = [r, strcat(K.id, {';saved;x;;1', ';closed;;;1', ';end;;;20'})];
text = strjoin(r, sprintf('\r\n'));
end
