function sheet = assemblySheet(P, R, opts)
%ASSEMBLYSHEET The drawing plan of the whole gearbox: section, end view, parts list, balloons.
%   sheet = gbd.cad.drw.assemblySheet(P, R, opts): P the part plan of a whole design with its
%   layout (gbd.cad.partPlan), R the drawing rules. Fields of opts: lang, revision, date, res
%   (gbd.cad.drawingPlan) and bom, the table of gbd.cad.bom in that language, [] to make it here.
%   sheet as described in gbd.cad.drawingPlan, its kind 'assembly' and its partId 'assembly',
%   with
%     views      'section_A', the plane through the output axis and the input axis; 'end', from
%                the propeller; 'section_B', part of a plane through axes beside the first one
%     dims       the length of the housing and of the whole gearbox, the flange of the propeller,
%                the distances of the axes, the width and the height; no tolerances: each part has
%                a sheet of its own
%     bom        gbd.cad.drw.bomTable: the parts, then bolts, dowels, pins and snap rings
%     balloons   number (that of the row), partId, view, target (a point inside the part) and at
%                (the middle of the balloon), one for each row that shows in a view
%   A planetary stage without a planet in the plane is drawn turned until one stands in it, and
%   a note says so; so are one bolt, one dowel and one pin of the ring gear. Rolling bearings
%   are boxes with a cross.
%
%   Assumptions of the app: the simplified sign of a bearing (ISO 8826-1 was not read), the
%   hatch of each part and its place in the list.

lang = opts.lang;
T = [];
if isfield(opts, 'bom')
    T = opts.bom;
end
if isempty(T)
    T = gbd.cad.bom(P, [], lang);
end
table = gbd.cad.drw.bomTable(T, lang, R.mm);

[V, places, turned] = assemblyViews(P);
D = sizes(P, V, lang);
M = marks(V, places, T);

A = gbd.cad.assemblyPlan(P);
name = gbd.calc.shared.say('drwsheet_assembly_name');
[partNo, id] = deal(P.project, [gbd.cad.asciiName(P.project) '-montaj']);
if ~isempty(A)
    [partNo, id] = deal(A.normal.file);
end
sheet = struct('id', id, 'partId', 'assembly', 'kind', 'assembly', 'lang', lang, 'size', '', 'paper', [], ...
    'catiaPaper', NaN, 'scale', NaN, 'scaleText', '', 'area', [], 'titleRect', [], 'tableRect', [], ...
    'noteRect', [], 'noteLines', {{}}, 'fill', NaN, 'tried', [], 'views', [], 'dims', [], 'frames', [], ...
    'datumSymbols', [], 'surfaceSymbols', [], 'callouts', [], 'marks', [], 'notes', {notes(P, turned, opts)}, ...
    'gearTable', reshape(struct('label_tr', {}, 'label_en', {}, 'value', {}), 1, 0), 'bom', table, 'balloons', [], ...
    'title', [], 'proposals', [], 'prims', [], 'findings', struct('code', {}, 'msg_tr', {}, 'msg_en', {}));
whole = struct('name_tr', name{1}, 'name_en', name{2}, ...
    'params', struct('name', 'wall', 'value', gbd.cad.rule('housing_wall')));
sheet = gbd.cad.drw.layoutSheet(sheet, whole, V, D, M, R);
sheet.title = struct('partNo', partNo, 'name', name{1 + strcmp(lang, 'en')}, 'material', '', ...
    'mass', sum(T.mass_total_kg), 'scale', sheet.scaleText, 'sheet', '1/1', ...
    'revision', opts.revision, 'date', opts.date, 'rules', R.version, 'standard', R.standard);
sheet = gbd.cad.drw.toPrims(sheet, R);
B = struct('number', {}, 'partId', {}, 'view', {}, 'target', {}, 'at', {});
for m = sheet.marks
    B(end + 1) = struct('number', str2double(m.letter), 'partId', m.surfaceId, 'view', m.view, ...
        'target', m.items(2, :), 'at', m.items(1, :)); %#ok<AGROW>
end
sheet.balloons = B;
end

% ---------------------------------------------------------------- the balloons

function M = marks(V, places, T)
% A mark for each row of the list that shows in a section; places as assemblyViews gives them.
M = struct('kind', {}, 'view', {}, 'surfaceId', {}, 'letter', {}, 'of', {}, 'text', {}, 'frames', {}, 'Ra', {}, ...
    'also', {}, 'dim', {}, 'targets', {}, 'onExt', {}, 'stubs', {});
ids = cellstr(T.id).';
for k = 1:numel(ids)
    put(ids{k}, T.sira(k));
end

    function put(id, number)
        at = places(strcmp({places.id}, id));
        if isempty(at)
            return
        end
        view = V(find(ismember({V.name}, {at.view}), 1)).name;
        at = at(strcmp({at.view}, view));
        M(end + 1) = struct('kind', 'balloon', 'view', view, 'surfaceId', id, 'letter', sprintf('%d', number), ...
            'of', '', 'text', '', 'frames', [], 'Ra', [], 'also', {{}}, 'dim', 0, ...
            'targets', vertcat(at.point), 'onExt', false, 'stubs', []);
    end
end

% ---------------------------------------------------------------- the sizes

function D = sizes(P, V, lang)
% The sizes of the gearbox as a whole, each once.
D = dimRow('', 'linear', 'h', [0 0], [1 0], '', '', false, '', '', {}, {}, [], lang);
D = D([]);
label = struct('tr', 'parça planı: ', 'en', 'part plan: ');
box = @(v) [min(v.mask(:, 1:2), [], 1), max(v.mask(:, 3:4), [], 1)];
A = box(V(1));
housing = P.parts(strcmp({P.parts.kind}, 'housing'));
z = arrayfun(@(p) reshape(p.instances(1).t(3) + spanOf(p), 1, 2), housing, 'UniformOutput', false);
z = vertcat(z{:});
z = [min(z(:, 1)), max(z(:, 2))];
y0 = [heightAt(V(1), z(1)), heightAt(V(1), z(2))];
add('section_A', 'linear', 'h', [z(1), y0(1)], [z(2), y0(2)], '', {'layout.housing'}, {'below'});
add('section_A', 'linear', 'h', [A(1), heightAt(V(1), A(1))], [A(3), heightAt(V(1), A(3))], '', ...
    {'layout.housing', 'parts.length'}, {'below'});
prop = P.parts(strcmp({P.parts.id}, 'prop_shaft'));
if ~isempty(prop)
    f = prop.params(strcmp({prop.params.name}, 'flange_d'));
    if ~isempty(f)
        face = prop.instances(1).t(3) + prop.surfaces(find(strcmp({prop.surfaces.type}, 'flange_face'), 1)).z0;
        add('section_A', 'diameter', 'v', [face, -f.value / 2], [face, f.value / 2], 'Ø', {'prop_shaft.flange_d'}, {'right', 'left'});
    end
end
E = V(strcmp({V.name}, 'end'));
xy = vertcat(P.layout.axes.xy);
for k = find(hypot(xy(:, 1), xy(:, 2)) > 1e-6 & xy(:, 1) > -1e-6).'
    from = {['layout.axes.' P.layout.axes(k).name]};
    if xy(k, 1) < 1e-6
        add('section_A', 'linear', 'v', [A(1), 0], [A(1), xy(k, 2)], '', from, {'left', 'right'});
    else                                   % beside the plane of the section: from the end view
        side = E.hv(1);
        add('end', 'linear', 'h', [-xy(k, 1), xy(k, 2)], [xy(k, 1), xy(k, 2)], '', from, {'above', 'below'});
        add('end', 'linear', 'v', [0 0], [side * xy(k, 1), xy(k, 2)], '', from, {'right', 'left'});
    end
end
b = box(E);
add('end', 'linear', 'h', [b(1), 0], [b(3), 0], '', {'layout.housing'}, {'below', 'above'});
add('end', 'linear', 'v', [0, b(2)], [0, b(4)], '', {'layout.housing'}, {'left', 'right'});
id = compose('D%02d', 1:numel(D));
[D.id] = id{:};

    function add(view, kind, dir, a, b, before, from, place)
        D(end + 1) = dimRow(view, kind, dir, a, b, before, '', false, '', [label.(lang) strjoin(from, ', ')], ...
            {}, place, [], lang);
    end
end

function z = spanOf(p)
% The first and the last face of a housing part along the axis.
z = cell2mat(cellfun(@(a) [a.z0, a.z1], {p.features(strcmp({p.features.type}, 'Pad')).args}.', 'UniformOutput', false));
z = [min(z(:, 1)), max(z(:, 2))];
end

function y = heightAt(v, z)
% The lowest point of the edges that a view has across the axis at the place z; without one, of
% all its edges there.
q = v.outline(strcmp({v.outline.type}, 'line') & strcmp({v.outline.style}, 'visible'));
q = reshape(vertcat(q.p).', 4, []).';                  % [h1 v1 h2 v2]
q = q(min(q(:, [1 3]), [], 2) <= z + 1e-6 & max(q(:, [1 3]), [], 2) >= z - 1e-6, :);
part = min(max((z - q(:, 1)) ./ (q(:, 3) - q(:, 1)), 0), 1);
at = q(:, 2) + part .* (q(:, 4) - q(:, 2));
across = abs(q(:, 3) - q(:, 1)) < 1e-6;
at(across) = min(q(across, [2 4]), [], 2);
if any(across)
    at = at(across);
end
y = min(at);
end

% ---------------------------------------------------------------- the notes

function N = notes(P, turned, opts)
lang = opts.lang;
say = @(key, varargin) sprintf(gbd.ui.str(['drwsheet_note_' key], lang), varargin{:});
num = @(x) gbd.ui.fmt(round(x, 2), lang, 'Significant', 7);
N = {say('unit_only')};
if ~isempty(opts.res)
    in = opts.res.R.in;
    if all(isfield(in, {'n_PT', 'n_prop'})) && all(isfinite([in.n_PT, in.n_prop]))
        N{end + 1} = say('speeds', num(in.n_PT), num(in.n_prop), num(in.n_PT / in.n_prop));
    end
end
N{end + 1} = say('mass');
N{end + 1} = say('own_sheets');
if any([P.parts.representative])
    N{end + 1} = say('representative');
end
if any(strcmp({P.parts.kind}, 'bearing'))
    N{end + 1} = say('bearing_sign');
end
if ~isempty(turned)
    N{end + 1} = say('stage_turned');
end
N{end + 1} = say('teeth_only');
if isfield(P.layout, 'hardware') && ~isempty(P.layout.hardware)
    N{end + 1} = say('pins_turned');
end
end
