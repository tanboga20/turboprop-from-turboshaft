function res = plainCase(code)
%PLAINCASE The design case of an architecture with plain planet bearings, run once.
%   res = plainCase(code) is the gbd.run result of the case of designCase ('M1', 'M2' or
%   'M4') with the input planet_bearing 'plain'; it must give a design (res.ok). Later
%   calls return the kept result. The carrier plate of that M4 leaves no room for the sleeve
%   that brings the oil to its planet bearings; 'M4r' is an M4 whose plate has the room.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, code)
    switch code
        case 'M1'
            S = gbd.lib.studyCase();
            S.planet_bearing = 'plain';
        case 'M2'
            S = archCase('M2', 5000, 625, 'planet_counts', 3, 'planet_bearing', 'plain');
        case 'M4'
            S = archCase('M4', 9000, 1500, 'planet_bearing', 'plain');
        case 'M4r'
            S = archCase('M4', 12000, 1700, 'planet_bearing', 'plain');
        otherwise
            error('plainCase: no design case of architecture %s with planets', code);
    end
    res = gbd.run(S);
    assert(res.ok, 'plainCase: the case of %s gives no design: %s', code, res.message_en);
    kept(code) = res;
end
res = kept(code);
end
