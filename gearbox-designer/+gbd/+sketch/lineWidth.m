function w = lineWidth(name, linetype)
%LINEWIDTH The width a new layer draws its lines with on the paper [mm].
%   w = gbd.sketch.lineWidth(name, linetype): 0.5 for the outlines of a part, 0.25 for
%   dimensions, texts, hatches and every line that is not solid. These are the thick and the
%   thin line of the app's own sheets (data/drawing/sheet.csv, line_thick and line_thin).

w = 0.5;
if ~strcmp(linetype, 'continuous') || any(strcmp(name, {'OLCU', 'YAZI', 'YARDIMCI', 'TARAMA', 'INCE', 'PAFTA'}))
    w = 0.25;
end
end
