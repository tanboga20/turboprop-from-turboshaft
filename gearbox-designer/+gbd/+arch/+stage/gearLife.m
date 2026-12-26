function life = gearLife(in, rate, steel)
%GEARLIFE The life factors the gears of a mesh or a stage are rated with.
%   life = gbd.arch.stage.gearLife(in, rate, steel)
%
%   in holds the sizing inputs (gbd.arch.baseInputs), rate the load cycles a tooth of
%   each gear takes in a minute at the running speed, a column for each gear and a row for
%   each design (one row for one design), and steel, a cell with a text for each column,
%   the life curve of each gear, 'case' or 'nitrided' (gbd.std.iso6336.lifeCurve). This is
%   the one place where the rating of the gears meets the mission: the search, its grid of many
%   designs (gbd.goal.grid), the entries, the parts, the calculators and the checks of another run read it.
%   life has
%     basis   'mission': the steps in.mission, with the propeller at constant speed the
%             shares of time are the shares of the load cycles, over the life in.L10_req
%             (ISO 6336-6:2019, gbd.std.iso6336.missionFactor)
%             'full': the full torque for the whole life, with the factor in.f.ZNT and
%             in.f.YNT, the lower value of the tables at 1e10 cycles; the case without a
%             mission (gbd.arch.stage.hasMission)
%     hours   in.L10_req
%     rate, steel   as given
%     n       load cycles of a tooth of each gear in these hours
%     Z, Y    Z_NT and Y_NT of each gear, for the rating at the full torque
%     nH, nF  load cycles at the full torque that do the damage of the mission on the flank
%             and at the root; n when the basis is 'full', 0 when the factor lies above the
%             static value (a mission without a step near the full torque)
%     Zfull, Yfull   the factors of the full torque for the whole life, in.f.ZNT and YNT
%   in.life_entered (optional, the page of a planetary stage) is [Z Y], factors entered by
%   hand for all gears, NaN where none is entered; they take the place of the calculated
%   ones, and nH or nF is then NaN.

life = struct('basis', 'mission', 'hours', in.L10_req, 'rate', rate, 'steel', {steel}, ...
    'n', rate * 60 * in.L10_req, 'Z', in.f.ZNT * ones(size(rate)), 'Y', in.f.YNT * ones(size(rate)), ...
    'nH', [], 'nF', [], 'Zfull', in.f.ZNT, 'Yfull', in.f.YNT);
[life.nH, life.nF] = deal(life.n);
entered = [NaN NaN];
if isfield(in, 'life_entered')
    entered = in.life_entered;
end
if ~gbd.arch.stage.hasMission(in)
    life.basis = 'full';
end
part = {'flank', 'root'};
name = {'Z', 'Y'; 'nH', 'nF'};
for j = 1:2
    if ~isnan(entered(j))
        life.(name{1, j})(:) = entered(j);
        life.(name{2, j})(:) = NaN;
    elseif strcmp(life.basis, 'mission')
        for k = 1:size(rate, 2)
            Z = gbd.std.iso6336.missionFactor(life.n(:, k), in.mission(:, 1), in.mission(:, 2), part{j}, steel{k});
            life.(name{1, j})(:, k) = Z;
            life.(name{2, j})(:, k) = gbd.std.iso6336.lifeCycles(Z, part{j}, steel{k});
        end
    end
end
end
