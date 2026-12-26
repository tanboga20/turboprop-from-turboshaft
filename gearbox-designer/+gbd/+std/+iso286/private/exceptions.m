function [v, found] = exceptions(kind, letter, grade, D)
%EXCEPTIONS A cell of ISO 286 that the relations do not give, from the exceptions file.
%   [v, found] = exceptions(kind, letter, grade, D) looks up data/std/iso286_exceptions.csv
%   for a standard tolerance (kind 'it', letter '') or a fundamental deviation (kind 'fd',
%   letter as written: upper case a hole, lower case a shaft) of grade at the basic size
%   D [mm]: the row whose grades hold grade and whose size step d_lo < D <= d_hi holds D.
%   v is its value [µm, signed for a deviation] and found true; v is [] and found false
%   when the file has no such cell.
%   The file holds, as numbers only, the cells of the tables of ISO 286-1:2010 that the
%   relations and rounding rules of the module miss, each with its table and page; it is
%   read once and kept for the MATLAB session ('clear functions' reads it again).

persistent X
if isempty(X)
    root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
    T = gbd.lib.readLibrary(fullfile(root, 'data', 'std', 'iso286_exceptions.csv'), ...
        {'grade_lo', 'grade_hi', 'd_lo', 'd_hi', 'value_um'});
    T.letter(ismissing(T.letter)) = "";
    X = struct('key', T.kind + ":" + T.letter, 'glo', T.grade_lo, 'ghi', T.grade_hi, ...
        'dlo', T.d_lo, 'dhi', T.d_hi, 'v', T.value_um);
end
k = find(X.key == [kind ':' letter] & X.glo <= grade & grade <= X.ghi & X.dlo < D & D <= X.dhi, 1);
found = ~isempty(k);
v = X.v(k);
end
