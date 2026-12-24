function t = unknown(r)
%UNKNOWN Which values of the drive train a result still needs, as a sentence.
%   t = gbd.fea.unknown(r) for a result r (gbd.fea.compute) is {tr, en}: the torsion of the
%   drive train needs the inertia of the engine's turbine, the stiffness of its output line and
%   its lowest continuous speed, and few of them are published (gbd.lib.engineData). {'', ''}
%   for another analysis or when no value is missing.

t = {'', ''};
if ~strcmp(r.analysis, 'torsion')
    return
end
langs = {'tr', 'en'};
names = {{}, {}};
for j = 1:2
    say = @(key) gbd.ui.str(['torsion_' key], langs{j});
    if isempty(r.in.nlo_pct) || isnan(r.in.nlo_pct)
        names{j}{end + 1} = small(say('in_nlo_pct'));
    end
    for part = {'rotors', 'part_', 'J_kgm2'; 'links', 'link_', 'k'}.'
        T = r.in.(part{1});
        name = cellstr(T.name);
        for k = find(~cellfun(@isempty, name(:)) & isnan(T.(part{3})(:))).'
            names{j}{end + 1} = sprintf('%s (%s)', small(say([part{2} name{k}])), small(say(['col_' part{3}])));
        end
    end
end
if ~isempty(names{1})
    t = gbd.calc.shared.say('fea_unknown', cellfun(@(n) strjoin(n, ', '), names, 'UniformOutput', false));
end
end

function s = small(s)
% The word inside a sentence: its first letter small.
s(1) = lower(s(1));
end
