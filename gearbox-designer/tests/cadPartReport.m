function text = cadPartReport(p, change)
%CADPARTREPORT The report CATIA would write of a part that came out exactly as planned.
%   text = cadPartReport(p)
%   text = cadPartReport(p, {pattern, replacement, ...})
%
%   p a part of a numbered plan (gbd.cad.numbering), text that of GeriOkuma/<p.file>.csv, its
%   lines changed by regexprep with each pair of pattern and replacement.
%
%   Shared helper of the tests (not a test itself).

row = {'start', '', '', '2026-12-22T03:00:00'; 'part_number', p.partNo, '', '1'};
bodies = unique({p.features.body}, 'stable');
for b = bodies                                                       % body by body
    for f = reshape(p.features(strcmp({p.features.body}, b{1})), 1, [])
        type = regexprep(f.type, {'^Drill$', '^Rod$', '^Fillet$'}, {'Pocket', 'Pad', 'Pad'});     % as CATIA calls them
        row(end + 1, :) = {'feature', f.name, type, sprintf('%d', f.count)}; %#ok<AGROW>
        if strcmp(b{1}, 'PartBody') && isfield(f.args, 'dV_mm3')
            row(end + 1, :) = {'change', f.name, '', sprintf('%.10g', f.args.dV_mm3)}; %#ok<AGROW>
        end
    end
end
for b = bodies
    row(end + 1, :) = {'body', b{1}, '', sprintf('%d', nnz(strcmp({p.features.body}, b{1})))}; %#ok<AGROW>
end
for r = reshape(p.refs, 1, [])
    row(end + 1, :) = {'ref', r.name, r.type, '1'}; %#ok<AGROW>
end
box = gbd.cad.partBox(p);
M = gbd.cad.partMaterial(p);
row = [row; {'volume', 'PartBody', '', sprintf('%.10g', p.volume_mm3)
    'bbox', 'PartBody', '', strtrim(sprintf('%.8g ', box))}];
if ~isempty(M)                             % a bought part whose maker alone knows it has none
    values = [M.rho, 1e6 * M.E, M.nu, M.alpha, 1e6 * M.Rp02];
    values(isnan(values)) = 0;
    row = [row; {'material', M.name, 'copy', strtrim(sprintf('%.10g ', values))
        'catia_mass', 'PartBody', '', sprintf('%.10g', p.mass_kg)}];
end
row = [row; {'saved', ['CAD\' p.file '.CATPart'], '', '1'
    'closed', '', '', '1'
    'end', '', '', '1.0'}];
lines = cellfun(@(varargin) strjoin([{p.partNo}, varargin], ';'), row(:, 1), row(:, 2), row(:, 3), row(:, 4), ...
    'UniformOutput', false);
if nargin > 1
    for k = 1:2:numel(change)
        lines = regexprep(lines, change{k}, change{k + 1});
    end
end
text = [strjoin([{'part;item;name;type;value'}; lines], newline) newline];
end
