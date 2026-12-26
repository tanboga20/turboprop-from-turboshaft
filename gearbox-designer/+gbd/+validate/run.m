function V = run(id, varargin)
%RUN The validation of the app against one published gearbox of the example library.
%   V = gbd.validate.run(id)
%   V = gbd.validate.run(id, 'Catalog', C)
%   V = gbd.validate.run(id, 'Entered', rows)
%   V = gbd.validate.run(id, 'Run', f)
%
%   id names an example with published gear data (data/gearboxes.csv: gbd.lib.gearboxes),
%   whose architecture is the arch of its rows there. The option 'Catalog' gives the
%   architectures the runs screen and search (gbd.arch.catalog by default; the tests give
%   stand-ins). The option 'Entered' gives inputs entered on top of the example in
%   every run, rows {id, value} (none by default; the tests give a requirement the
%   published examples do not hold). The option 'Run' gives the calculation of both runs,
%   f(reg, 'Catalog', C) (gbd.size.run by default, as the button Calculate does;
%   the tests give gbd.run for a stand-in, which has no parts to settle). V is a table, one row per compared value, in the columns of
%   data/validation.csv: example, arch (the architecture of the published gearbox), run,
%   stage (NaN for a value of the whole gearbox), quantity, published, app, unit,
%   deviation_pct, pass (1, 0, or NaN for a row that is not scored), source and source_en.
%   The validation never throws for what a run or a comparison meets: a run that gives
%   no design, or an error on the way, is a row quantity 'design' (app NaN, pass 0) whose
%   source says why, in each language. Error gbd:validate:unknown for an id without
%   published gear data.
%
%   An example of the list (it has a name, gbd.lib.examples) gets the two runs of the
%   validation, each as Calculate does it (gbd.size.run: the shafts, bearings and oil settled
%   for the temperatures of the design) for the example entered into a new registry
%   (gbd.lib.applyExample):
%     free     (run 'free') the example with architecture 'auto', axis_layout 'any',
%              prop_rotation 'any' and offset_min_mm not given, so that neither the
%              architecture nor any requirement that would screen or remove an
%              architecture by its layout is given (a fixed axis, direction of rotation
%              or least offset would decide the ranking by itself): does the app find
%              the real architecture among the first two? Rows: rank, the place of the
%              real architecture in the ranking (published empty; NaN when it is not
%              ranked; pass = rank <= 2), and n_ranked, the number of candidates ranked
%              (not scored: when fewer than three are ranked, a place within the first
%              two follows from that alone, and this row shows it)
%     forced   (run 'forced') the example with architecture the real one, its own axis and
%              the published number of planets: is the design near the published gearbox?
%              The number is given because the question is whether the app calculates the
%              gearbox right that was built, not whether its builders chose the lightest
%              (decided on 23 December 2026). The app first chooses the number itself.
%              Where that is the published one, giving it changes nothing: the lightest design
%              of all is also the lightest of those. Where it is another, the run is made again
%              with planet_counts = the published number. The first run then stays in the
%              record behind it, as run 'choice', without a verdict: it shows what the app
%              would build. planet_counts holds for every stage of an architecture. With
%              several published numbers the counts are therefore still scored; a single one
%              was given and is not. The design compared is the selected design of the run, L = res.R.best, with
%              in = res.R.in; its values by architecture:
%                M1  stage 1: ratio z2/z1, helix_angle (in.beta1), module (normal, mn of
%                    the stage), pressure_angle; stage 2: ratio 1 + zr/zs, planets, z_s,
%                    z_p, z_r, module, face_width, helix_angle 0, pressure_angle
%                M2  each stage k: ratio, planets, z_s, z_p, z_r, module, face_width,
%                    helix_angle 0 and pressure_angle of its set and its sizing (L.tk,
%                    L.sk); the planetary stages are spur (planet_stage.m:43)
%                M3  paths (of the catalog), stage 1 and 2: ratio (L.t.u1, L.t.u2) and
%                    pressure_angle
%                M4  the values of a stage of M2, of its one stage (L.t, L.s)
%              and in every architecture ratio_total = L.key.ratio, prop_shaft_d, the outer
%              diameter of the propeller shaft (the bore of its bearings), and the pressure
%              angle in.alpha_n. Each value is compared with the published one
%              (gbd.validate.compare); a value the gearbox does not publish has published
%              and pass empty and the source "veri yok" / "no data" (nothing is made up).
%              Where the mass library (data/gearbox_masses.csv) holds an upper bound of the
%              example's gearbox mass, a row mass_bound gives it beside the total mass of
%              the design, without a deviation or a verdict; its source says so when the
%              design is above the bound. Where it holds a published gearbox of the same
%              family (familyOf), a row mass_family gives that mass beside the total mass of
%              the design with the deviation; not scored, it is another gearbox. In M1 a row
%              mass_layout follows: the same published mass beside what the design would weigh with
%              its propeller shaft carried as in the real T56 (gbd.validate.realShafts), not scored
%   Each of the two runs ends with a row quantity 'verdict' whose pass is the result of the run:
%   that of the rank row in the free run; in the forced run 1 when every scored row
%   passed and at least one published stage ratio was scored, else 0 (its source says
%   which rows failed, or "yayımlanmış kademe oranı yok" / "no published stage ratio").
%   A forced run that gives no design (res.ok false) has one row 'design', its source the
%   message of the run, before its verdict 0.
%
%   An example without a name (the stage-level case pt6_ts1, run 'partial') is checked at
%   stage level, without a layout: the output shaft of a turboshaft drives no propeller,
%   and the propeller of the PT6A example at 6230 rpm would stop every design for a
%   reason that has nothing to do with the stage. Its values are those of the PT6A
%   example (pt6a_1971) with its own rows of data/examples.csv on top, the derived values
%   computed without a registry (gbd.params.derive: 6230 rpm lies outside the propeller
%   speeds the app takes); the tooth sets of the stage of M4 within the target ratio
%   n_out/n_prop (1 ± i_tol) are each sized at the design torque and the output speed
%   (gbd.arch.stage.planetarySize), and the value of the app is the set the lightest
%   stage (sun, planets, ring and carrier of rgb_mass) of those that size within
%   the pitch line speed limit of M4 takes (gbd.validate.lightestSet).
%   Its rows are those of a stage of M4, stage 1, compared as above; it has no verdict
%   and gives no label. When no set sizes within the limit, one row 'design' says why:
%   the number of sets and the check that stops the set nearest to passing (the largest
%   margin of its reading), with its value and limit.
%
%   make_validation runs every example and writes data/validation.csv and the labels.

p = inputParser;
p.FunctionName = 'gbd.validate.run';
p.addParameter('Catalog', []);
p.addParameter('Entered', cell(0, 2));
p.addParameter('Run', @gbd.size.run);
p.parse(varargin{:});
C = p.Results.Catalog;
extra = p.Results.Entered;
if isempty(C)
    C = gbd.arch.catalog();
end
id = char(id);
G = gbd.lib.gearboxes();
G = G(G.example == id, :);
if isempty(G)
    error('gbd:validate:unknown', 'No published gear data for the example %s.', id);
end
arch = char(G.arch(1));
E = gbd.lib.examples();
if any(E.example == id & E.param == "name_tr")
    sized = @(reg) p.Results.Run(reg, 'Catalog', C);
    rows = [freeRun(id, arch, sized, extra), forcedRun(id, arch, G, sized, extra)];
else
    rows = partialRun(id, arch, G, E, extra);
end
V = struct2table(reshape([rows{:}], [], 1));
end

% ---------------------------------------------------------------- the runs

function rows = freeRun(id, arch, sized, extra)
% The free run: the place of the real architecture arch in the ranking of an automatic
% run with either axis, either direction of rotation and no least offset, and its
% verdict.
T = gbd.ui.str('tr');
N = gbd.ui.str('en');
row = @(q, app, pass, tr, en) newRow(id, arch, 'free', NaN, q, NaN, app, '–', NaN, pass, tr, en);
try
    res = sized(entered(id, [extra; {'architecture', 'auto'; 'axis_layout', 'any'; ...
        'prop_rotation', 'any'; 'offset_min_mm', NaN}]));
    c = res.candidates;
    ranked = c(~isnan([c.rank]));
    [~, order] = sort([ranked.rank]);
    codes = {ranked(order).code};
    k = find(strcmp({c.code}, arch), 1);
    rank = NaN;
    if ~isempty(k)
        rank = c(k).rank;
    end
    pass = double(rank <= 2);
    if ~isnan(rank)
        [tr, en] = deal(sprintf(T.val_free_rank, arch, rank, numel(codes)), ...
            sprintf(N.val_free_rank, arch, rank, numel(codes)));
    elseif ~isempty(k) && ~isempty(c(k).reason_tr)
        [tr, en] = deal(sprintf(T.val_free_unranked, arch, oneLine(gbd.arch.reasonText(c(k), 'tr'))), ...
            sprintf(N.val_free_unranked, arch, oneLine(gbd.arch.reasonText(c(k), 'en'))));
    else
        [tr, en] = deal(sprintf(T.val_free_unranked, arch, oneLine(res.message)), ...
            sprintf(N.val_free_unranked, arch, oneLine(res.message_en)));
    end
    [list_tr, list_en] = deal(T.val_none, N.val_none);
    if ~isempty(codes)
        [list_tr, list_en] = deal(strjoin(codes, ', '));
    end
    rows = {row('rank', rank, pass, tr, en), ...
        row('n_ranked', numel(codes), NaN, sprintf(T.val_ranked, list_tr), sprintf(N.val_ranked, list_en))};
    if pass
        [tr, en] = deal(sprintf(T.val_free_pass, arch), sprintf(N.val_free_pass, arch));
    else
        [tr, en] = deal(sprintf(T.val_free_fail, arch), sprintf(N.val_free_fail, arch));
    end
    rows{end + 1} = row('verdict', NaN, pass, tr, en);
catch err
    rows = {row('design', NaN, 0, sprintf(T.val_error, oneLine(err.message)), ...
        sprintf(N.val_error, oneLine(err.message))), ...
        row('verdict', NaN, 0, T.val_free_error, N.val_free_error)};
end
end

function rows = forcedRun(id, arch, G, sized, extra)
% The forced run: the design of the real architecture arch with the published number of
% planets, on the example's own axis, value by value against the published gearbox G, and
% its verdict; behind it the run 'choice' when the app would choose another number.
T = gbd.ui.str('tr');
N = gbd.ui.str('en');
arrangement = [extra; {'architecture', arch}];
[own, kg] = compareRun(id, arch, arrangement, G, sized, T, N);
if own{1}.quantity == "design"                      % no design with any number of planets
    rows = [own, forcedVerdict(id, arch, own, '', '', T, N)];
    return
end
R = [own{:}];
published = [R([R.quantity] == "planets").published];
chosen = [R([R.quantity] == "planets").app];
known = ~isnan(published);
if isequal(chosen(known), published(known))
    rows = [own, forcedVerdict(id, arch, own, '', '', T, N)];
    return
end
n = unique(published(known));
[given, given_kg] = compareRun(id, arch, [arrangement; {'planet_counts', n}], G, sized, T, N);
[tr, en] = deal('');
if isscalar(n)
    for j = 1:numel(given)
        if given{j}.quantity == "planets"           % given, not found: not scored
            given{j}.pass = NaN;
        end
    end
    said = @(T, lang) sprintf(T.val_forced_given, n, strjoin(compose('%d', unique(chosen(known))), ', '), ...
        gbd.ui.fmt(kg, lang, 'Decimals', 1));
    [tr, en] = deal([' ' said(T, 'tr')], [' ' said(N, 'en')]);
    if ~isnan(given_kg)
        with = @(T, lang) sprintf(T.val_forced_given_mass, n, gbd.ui.fmt(given_kg, lang, 'Decimals', 1));
        [tr, en] = deal([tr ' ' with(T, 'tr')], [en ' ' with(N, 'en')]);
    end
end
for j = 1:numel(own)
    own{j}.run = "choice";
end
rows = [given, forcedVerdict(id, arch, given, tr, en, T, N), own];
end

function [rows, kg] = compareRun(id, arch, set, G, sized, T, N)
% The rows of one run with the inputs set on top of the example, without a verdict, and
% the total mass kg of its design (NaN without a design: one row 'design' says why).
kg = NaN;
row = @(tr, en) {newRow(id, arch, 'forced', NaN, 'design', NaN, NaN, '–', NaN, 0, tr, en)};
try
    res = sized(entered(id, set));
    if ~res.ok
        rows = row(oneLine(res.message), oneLine(res.message_en));
        return
    end
    kg = gbd.arch.massOf(res.R.best);
    rows = [compared(id, arch, 'forced', designValues(arch, res.R.best, res.R.in, res.catalog), G), ...
        massBound(id, arch, kg, T, N), massOfFamily(id, arch, kg, res.R, T, N)];
catch err
    rows = row(sprintf(T.val_error, oneLine(err.message)), sprintf(N.val_error, oneLine(err.message)));
end
end

function rows = massBound(id, arch, app, T, N)
% The row of the published upper bound of the gearbox mass of example id beside the total
% mass app of the design [kg]; none when the mass library holds no bound of it.
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'gearbox_masses.csv');
M = gbd.lib.readLibrary(file, {'mass_kg'});
M = M(M.id == id & M.kind == "bound", :);
rows = {};
if ~isempty(M)
    [dev, pass] = gbd.validate.compare('mass_bound', app, M.mass_kg(1));
    [above_tr, above_en] = deal('');
    if app > M.mass_kg(1)
        [above_tr, above_en] = deal([' ' T.val_bound_above], [' ' N.val_bound_above]);
    end
    rows = {newRow(id, arch, 'forced', NaN, 'mass_bound', M.mass_kg(1), app, 'kg', dev, pass, ...
        [sprintf(T.val_bound_source, M.includes_tr(1), M.source_tr(1)) above_tr], ...
        [sprintf(N.val_bound_source, M.includes_en(1), M.source_en(1)) above_en])};
end
end

function rows = massOfFamily(id, arch, app, R, T, N)
% The row of the published mass of a gearbox of the same family as example id beside the
% total mass app of the design [kg]; none when no such gearbox is known.
% T56-A-14 for the T56-A-1: the same engine family with another ratio (13.54 for 12.5), as
% data/gearbox_masses.csv says. A second row compares the design R.best with its propeller shaft
% carried as in the real T56 (gbd.validate.realShafts).
rows = {};
family = struct('t56_a1', 't56_a14');
if ~isfield(family, id)
    return
end
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'gearbox_masses.csv');
M = gbd.lib.readLibrary(file, {'mass_kg'});
M = M(M.id == family.(id), :);
[dev, pass] = gbd.validate.compare('mass_family', app, M.mass_kg(1));
rows = {newRow(id, arch, 'forced', NaN, 'mass_family', M.mass_kg(1), app, 'kg', dev, pass, ...
    sprintf(T.val_family_source, M.name_tr(1), M.includes_tr(1), M.source_tr(1)), ...
    sprintf(N.val_family_source, M.name_en(1), M.includes_en(1), M.source_en(1)))};
if strcmp(arch, 'M1') && isfield(R.in, 'prop_span')        % not a stand-in without shafts
    x = gbd.validate.realShafts(R.best, R.in);
    [dev, pass] = gbd.validate.compare('mass_layout', app - x.saved, M.mass_kg(1));
    n = {x.cut, x.nose, x.coupling, x.rear};
    rows{2} = newRow(id, arch, 'forced', NaN, 'mass_layout', M.mass_kg(1), app - x.saved, 'kg', dev, pass, ...
        sprintf(T.val_layout_source, n{:}), sprintf(N.val_layout_source, n{:}));
end
end

function r = forcedVerdict(id, arch, rows, given_tr, given_en, T, N)
% The verdict of a forced run from its compared rows: 1 when every scored row passed and
% a published stage ratio was scored. given_tr and given_en are the sentences that say
% which number of planets was given ('' when the app found it itself).
row = @(pass, tr, en) newRow(id, arch, 'forced', NaN, 'verdict', NaN, NaN, '–', NaN, pass, ...
    [tr given_tr], [en given_en]);
R = [rows{:}];
if R(1).quantity == "design"
    r = row(0, T.val_forced_no_design, N.val_forced_no_design);
    return
end
scored = ~isnan([R.pass]);
failed = R(scored & [R.pass] == 0);
stageRatio = any([R(scored).quantity] == "ratio" & ~isnan([R(scored).stage]));
if ~isempty(failed)
    names_tr = arrayfun(@(x) rowName(x, T), failed, 'UniformOutput', false);
    names_en = arrayfun(@(x) rowName(x, N), failed, 'UniformOutput', false);
    r = row(0, sprintf(T.val_forced_fail, strjoin(names_tr, ', ')), ...
        sprintf(N.val_forced_fail, strjoin(names_en, ', ')));
elseif ~stageRatio
    r = row(0, T.val_no_stage_ratio, N.val_no_stage_ratio);
elseif isempty(given_tr)
    r = row(1, T.val_forced_pass, N.val_forced_pass);
else
    r = row(1, T.val_forced_pass_given, N.val_forced_pass_given);
end
end

function s = rowName(x, T)
% A compared row by the name of its quantity and, for a value of a stage, its stage.
s = T.(['val_q_' char(x.quantity)]);
if ~isnan(x.stage)
    s = sprintf(T.val_row_stage, s, x.stage);
end
end

function rows = partialRun(id, arch, G, E, extra)
% The stage-level check of the example id (pt6_ts1): its tooth sets sized at the design
% torque and the output speed, the lightest stage within the pitch line speed limit
% compared with the published one.
T = gbd.ui.str('tr');
N = gbd.ui.str('en');
try
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, baseExample(id));
    S = reg.toStruct();
    for k = find(E.example == id)'
        S.(char(E.param(k))) = E.typed{k};
    end
    for k = 1:size(extra, 1)
        S.(extra{k, 1}) = extra{k, 2};
    end
    S = gbd.params.derive(S);
    in = gbd.arch.baseInputs(S);
    r = gbd.arch.m4.ranges();
    sets = gbd.arch.stage.planetarySets(r, in.i_target * [1 - in.i_tol, 1 + in.i_tol], S.planet_counts, ...
        r.c_min);
    % the lightest set within the pitch line speed limit of a spur stage (NASA RP-1152,
    % Table 1, PDF p. 9, footnote a: 100 m/s, the limit of gbd.arch.m4.run), and the
    % set nearest to passing when none is
    [best, near] = gbd.validate.lightestSet(sets, ...
        @(t) gbd.arch.stage.planetarySize(t, in.T_PT, S.n_out_rpm, in), @(t, s) coreMass(t, s, in), 100);
    if isempty(sets)
        [tr, en] = deal(T.val_no_set, N.val_no_set);
    elseif isempty(best)
        [tr, en] = deal(noneSized(T, 'tr', numel(sets), near), noneSized(N, 'en', numel(sets), near));
    else
        rows = compared(id, arch, 'partial', planetaryValues(best.t, best.s, in, 1), G);
        return
    end
catch err
    [tr, en] = deal(sprintf(T.val_error, oneLine(err.message)), sprintf(N.val_error, oneLine(err.message)));
end
rows = {newRow(id, arch, 'partial', NaN, 'design', NaN, NaN, '–', NaN, 0, tr, en)};
end

function s = noneSized(T, lang, n, near)
% Why none of the n sets of a stage-level case could be sized: the reading of the set
% nearest to passing (its margin the largest), the check and its limit, the numbers as
% the app writes them in lang (gbd.ui.fmt) and the operator as its sign.
x = near.why.reading;
set = sprintf('%d/%d/%d', near.t.zs, near.t.zp, near.t.zr);
op = strrep(strrep(x.op, '>=', '≥'), '<=', '≤');
num = @(v) gbd.ui.fmt(round(v), lang, 'Decimals', 0);
s = sprintf(T.val_none_sized, n, set, near.t.N, x.name, num(x.value), x.unit, op, num(x.limit), x.unit);
end

function base = baseExample(id)
% The example whose values a stage-level case takes beneath its own rows: the first
% stage of the PT6 turboshaft (SAE 710433, Table 2, Initial Production; SAE 630042: the
% turboshaft drops the second stage of the turboprop) takes those of the PT6A.
cases = struct('pt6_ts1', 'pt6a_1971');
base = cases.(id);
end

function m = coreMass(t, s, in)
% The mass of the stage of set t sized as s: sun, planets, ring and carrier (
% rgb_mass, as gbd.arch.m4.run takes them) [kg].
m = rgb_mass('sun', in, s.ds, s.b) + t.N * s.m_planet + rgb_mass('ring', in, s.dr, s.m, s.b) ...
    + rgb_mass('carrier', in, s.ds, s.dp, s.brg.d_pin, t.N, s.b);
end

% ---------------------------------------------------------------- the values

function D = designValues(arch, L, in, catalog)
% The values of design L of architecture arch that the validation compares, a cell of
% rows {stage, quantity, value, unit}; stage NaN for the whole gearbox.
switch arch
    case 'M1'
        D = [{1, 'ratio', L.t.z2 / L.t.z1, '–'
              1, 'helix_angle', in.beta1, '°'
              1, 'module', L.s1.mn, 'mm'
              1, 'pressure_angle', in.alpha_n, '°'}
             planetaryValues(L.t, L.s2, in, 2)];
    case 'M2'
        D = [planetaryValues(L.t1, L.s1, in, 1); planetaryValues(L.t2, L.s2, in, 2)];
    case 'M3'
        D = {NaN, 'paths', gbd.arch.byCode(catalog, 'M3').paths, '–'
             1, 'ratio', L.t.u1, '–'
             1, 'pressure_angle', in.alpha_n, '°'
             2, 'ratio', L.t.u2, '–'
             2, 'pressure_angle', in.alpha_n, '°'};
    case 'M4'
        D = planetaryValues(L.t, L.s, in, 1);
    otherwise
        error('gbd:validate:arch', 'The validation compares no values of %s.', arch);
end
D(end + 1, :) = {NaN, 'ratio_total', L.key.ratio, '–'};
if isfield(L, 'prop')                       % the bore of its bearings, compared, not scored
    D(end + 1, :) = {NaN, 'prop_shaft_d', L.prop.sh.d_o, 'mm'};
end
end

function D = planetaryValues(t, s, in, k)
% The values of a planetary stage k of tooth set t sized as s; its gears are spur
% (planet_stage.m:43: helix angle 0).
D = {k, 'ratio', 1 + t.zr / t.zs, '–'
     k, 'planets', t.N, '–'
     k, 'z_s', t.zs, '–'
     k, 'z_p', t.zp, '–'
     k, 'z_r', t.zr, '–'
     k, 'module', s.m, 'mm'
     k, 'face_width', s.b, 'mm'
     k, 'helix_angle', 0, '°'
     k, 'pressure_angle', in.alpha_n, '°'};
end

function rows = compared(id, arch, run, D, G)
% One row per value of D, compared with its published value in G (the published rows of
% the example); a value G does not hold is "veri yok" / "no data".
T = gbd.ui.str('tr');
N = gbd.ui.str('en');
rows = cell(1, size(D, 1));
for j = 1:size(D, 1)
    [stage, q, app, unit] = D{j, :};
    k = find(G.quantity == q & (G.stage == stage | (isnan(G.stage) & isnan(stage))), 1);
    if isempty(k)
        [published, tr, en] = deal(NaN, T.val_no_data, N.val_no_data);
    else
        [published, tr, en] = deal(G.value(k), char(G.source(k)), char(G.source_en(k)));
    end
    [dev, pass] = gbd.validate.compare(q, app, published);
    rows{j} = newRow(id, arch, run, stage, q, published, app, unit, dev, pass, tr, en);
end
end

% ---------------------------------------------------------------- helpers

function reg = entered(id, set)
% A new registry holding example id, then the inputs of set (rows {id, value}).
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, id);
for j = 1:size(set, 1)
    reg.set(set{j, 1}, set{j, 2});
end
end

function r = newRow(example, arch, run, stage, quantity, published, app, unit, dev, pass, tr, en)
% One row of the validation record (the columns of data/validation.csv).
r = struct('example', string(example), 'arch', string(arch), 'run', string(run), 'stage', stage, ...
    'quantity', string(quantity), 'published', published, 'app', app, 'unit', string(unit), ...
    'deviation_pct', dev, 'pass', pass, 'source', string(tr), 'source_en', string(en));
end

function s = oneLine(s)
% A message on one line: its lines joined by a space (a record row holds one line).
s = strjoin(strtrim(splitlines(string(s))), ' ');
s = char(strtrim(s));
end
