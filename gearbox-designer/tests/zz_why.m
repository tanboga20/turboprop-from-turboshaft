function zz_why(grown)
% What makes the sized TPE331-10T weigh what it weighs: its walls, its planet mounts, its parts (temporary look).
if ~isfolder('ci_out'), mkdir('ci_out'); end
if nargin && grown > 0
    p = '+gbd/+cad/+oil/sumpRoom.m'; t = fileread(p);
    writelines(regexprep(t, '^function \w+ = sumpRoom\(', ['function mm = sumpRoom(varargin)' newline 'mm = zz_least(sumpRoomOf(varargin{:}));' newline 'end' newline newline 'function mm = sumpRoomOf('], 'once'), p);
    writelines(sprintf('function mm = zz_least(mm)\nmm = max(mm, %g);\nend', grown), 'zz_least.m');
    rehash; clear functions %#ok<CLFUNC>
end
f = fopen(fullfile('ci_out', 'why.txt'), 'w', 'n', 'UTF-8'); done = onCleanup(@() fclose(f));
try
    reg = gbd.params.Registry(); gbd.lib.applyExample(reg, 'tpe331_10t');
    res = gbd.size.settle(gbd.run(reg));
    fprintf(f, 'settled %.2f growth %g D_z %.1f\n', gbd.arch.massOf(res.R.best), res.R.sized.sump, res.R.best.env.D_z);
    S = gbd.tools.cad.sizedDesign(res, struct('coupling', 'auto', 'mount', 'auto'));
    fprintf(f, 'mass %s wider %g ribs %s took %g held %d\n', mat2str(S.mass, 6), S.wider, mat2str(S.ribs), S.took, S.held);
    table2(f, S.walls); table2(f, S.ways); table2(f, S.limits); table2(f, S.helix);
    if ~isempty(S.steps), table2(f, S.steps); end
    r = S.runs(max(1, end - 11):end, :); fprintf(f, 'runs %d\n', height(S.runs)); table2(f, r);
    D = gbd.tools.cad.withDetail(res, S);
    fprintf(f, 'sized %.2f\n', gbd.arch.massOf(D.R.best));
    for x = {res, D}
        P = gbd.cad.partPlan(gbd.calc.shared.oneDesign(x{1}));
        for q = P.parts
            m = q.mass_kg * max(1, numel(q.instances));
            if m > 0.15, fprintf(f, 'part %s %.3f\n', q.id, m); end
        end
        fprintf(f, '--\n');
    end
catch err
    fprintf(f, 'ERR %s\n', strrep(getReport(err, 'extended', 'hyperlinks', 'off'), newline, ' / '));
end
end

function table2(f, T)
if isempty(T), return, end
fprintf(f, '# %s\n', strjoin(T.Properties.VariableNames, ' '));
for k = 1:height(T)
    c = table2cell(T(k, :));
    for i = 1:numel(c), fprintf(f, '%s ', strrep(jsonencode(c{i}), '"', '')); end
    fprintf(f, '\n');
end
end
