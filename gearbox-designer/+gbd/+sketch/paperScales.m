function [s, text] = paperScales(v)
%PAPERSCALES The scales a drawing can be put on paper with, the largest first.
%   [s, text] = gbd.sketch.paperScales(): s the numbers (2 is 2:1, 0.5 is 1:2), text how
%   they are written. 1, 2 and 5 with their tenfolds from 50:1 to 1:1000: assumption of the
%   app after the series of ISO 5455, whose text was not read; the drawing rules of the
%   app's own sheets name the source of its middle part (data/drawing/sheet.csv).
%   text = gbd.sketch.paperScales(v) writes any scale, 0.4 as '1:2.5'.

if nargin > 0
    if v >= 1
        s = sprintf('%s:1', compact(v));
    else
        s = sprintf('1:%s', compact(1 / v));
    end
    return
end
s = [50 20 10 5 2 1, 1 ./ [2 5 10 20 50 100 200 500 1000]];
text = arrayfun(@gbd.sketch.paperScales, s, 'UniformOutput', false);
end

function t = compact(v)
t = sprintf('%.6g', round(v, 6, 'significant'));
end
