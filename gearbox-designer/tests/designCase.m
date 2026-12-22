function res = designCase(code)
%DESIGNCASE A design of one architecture, run once in a MATLAB session.
%   res = designCase(code) is the gbd.run result of the design case of architecture code,
%   which must give a design (res.ok); later calls return the kept result:
%     'M1'  the study (gbd.lib.studyCase)
%     'M0'  archCase('M0', 4560, 1500)
%     'M2'  archCase('M2', 5000, 625, 'planet_counts', 3)
%     'M3'  archCase('M3', 22000, 1384, 'P_TO_kW', 1305, 'P_MC_kW', 1305, 'T_lim_Nm', 692,
%           'K_transient', 1.1763)
%     'M4'  archCase('M4', 9000, 1500)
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
        case 'M0'
            S = archCase('M0', 4560, 1500);
        case 'M2'
            S = archCase('M2', 5000, 625, 'planet_counts', 3);
        case 'M3'
            S = archCase('M3', 22000, 1384, 'P_TO_kW', 1305, 'P_MC_kW', 1305, 'T_lim_Nm', 692, ...
                'K_transient', 1.1763);
        case 'M4'
            S = archCase('M4', 9000, 1500);
        otherwise
            error('designCase: no design case of architecture %s', code);
    end
    res = gbd.run(S);
    assert(res.ok, 'designCase: the case of %s gives no design: %s', code, res.message_en);
    kept(code) = res;
end
res = kept(code);
end
