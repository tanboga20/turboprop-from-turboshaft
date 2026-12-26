function res = agbStudy()
%AGBSTUDY The study with five planets, run once in a MATLAB session.
%   res = agbStudy() is the gbd.run result of gbd.lib.studyCase with planet_counts 5. The tests of
%   the take-off on the intermediate shaft need a box there. The study left to itself takes a
%   lighter reducer whose intermediate shaft turns at 7578 rpm, and no layout of its four
%   accessories fits around that shaft: the app says so. With five planets there is one.
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    S = gbd.lib.studyCase();
    S.planet_counts = 5;
    kept = gbd.run(S);
    assert(kept.ok, 'agbStudy: the case gives no design: %s', kept.message_en);
end
res = kept;
end
