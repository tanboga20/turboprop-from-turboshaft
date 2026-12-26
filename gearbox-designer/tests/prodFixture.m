function Q = prodFixture()
%PRODFIXTURE A production plan filled by hand, for the tests of the production tools.
%   Q = prodFixture(): the plan of eight parts with every field of gbd.prod.shape: planet
%   (z 37, m 2, b 70) and ring (z 119) of the T700 example, a pinion cut on its shaft,
%   the planet pin, the propeller shaft, the planet carrier, the rear housing half and a
%   catalogue bearing. The parts and their blanks are those of the builders; grades, heat
%   treatment, routes, checks, inspection, times and prices are written here, so a tool can
%   be tested against the output of another before that exists. Prices, times and most
%   texts are made up for the tests and appear nowhere in the app. In the plan
%     - the pin's rim check is a finding, one check of the housing and one inspection line of
%       each made part are not evaluated;
%     - every cost line of a material or purchase lacks its price, so no part and no plan
%       has a total cost;
%     - the propeller shaft has one operation added by the user.
%   Q.settings.proposals holds the drawing proposals of the made parts, a containers.Map.
%   The plan is built once per session.

persistent kept
if ~isempty(kept)
    Q = kept;                              % with a map of its own: maps are shared handles
    maps = kept.settings.proposals;
    Q.settings.proposals = containers.Map(keys(maps), values(maps));
    return
end
P = parts();
MFG = {'forged', 'forged', 'bar', 'bar', 'forged', 'forged', 'casting', 'bought'};
GRADE = {'P53', 'N13', 'P53', 'M50NiL', '4340', '4340', 'A357', ''};
maps = containers.Map();
items = gbd.prod.shape('item');
for k = 1:numel(P)
    p = P{k};
    it = struct('part', p, 'grade', [], 'mfg', MFG{k}, 'blank', gbd.prod.blank(p, MFG{k}), 'heat', [], ...
        'route', [], 'dfm', gbd.prod.shape('dfm'), 'inspection', gbd.prod.shape('inspection'), 'cost', []);
    if ~strcmp(p.make_buy, 'buy')
        it.grade = gradeOf(GRADE{k});
        it.heat = heatOf(p, GRADE{k});
        maps(p.id) = proposalsOf(p);
        it.dfm = checksOf(p);
    end
    it.route = routeOf(p.id);
    it.inspection = inspectionOf(p, it.route);
    it.cost = costOf(it);
    items = [items, it]; %#ok<AGROW>
end

missing = struct('part', {}, 'item', {}, 'item_tr', {}, 'item_en', {}, 'unit', {});
for it = items
    for m = reshape(it.cost.missing, 1, [])
        missing(end + 1) = struct('part', it.part.id, 'item', m.item, 'item_tr', m.item_tr, ...
            'item_en', m.item_en, 'unit', m.unit); %#ok<AGROW>
    end
end
Q.project = 'Örnek dişli kutusu';
Q.arch = 'M1';
Q.design_line = 'M1, z 45/37/119, m 2 mm, b 70 mm';
Q.items = items;
costs = [items.cost];
t = sum([costs.time_min] .* arrayfun(@(i) i.part.qty, items));
Q.total = struct('time_min', t, 'time_lo', t / 2, 'time_hi', 2 * t, 'cost', NaN, 'cost_lo', NaN, 'cost_hi', NaN, ...
    'missing', missing, 'assumed', sum([costs.assumed]), 'label_tr', 'genel model', 'label_en', 'general model');
Q.versions = struct('file', {'routes', 'route_order', 'dfm', 'inspection'}, 'version', '1');
Q.settings = struct('grades', table(string({P{1}.id; P{2}.id}), ["P53"; "N13"], 'VariableNames', {'part', 'grade'}), ...
    'edits', table("prop_shaft", "deburr", 75, "add", 'VariableNames', {'part', 'op', 'seq', 'action'}), ...
    'manual', [], 'accuracy', 4, 'helix', [], 'rate_mode', 'general', ...
    'rates', table(strings(0, 1), zeros(0, 1), strings(0, 1), 'VariableNames', {'item', 'price', 'source'}), ...
    'currency', 'TRY', 'batch', 1, 'times', [], 'furnace', [], 'proposals', maps);
Q.uncovered = struct('part', '', 'group', 'route', 'name_tr', 'Montaj işlemleri', 'name_en', 'Assembly operations', ...
    'reason_tr', 'plan yalnız tek tek parçaları kapsar', 'reason_en', 'the plan covers single parts only');
kept = Q;
Q = prodFixture();
end

function P = parts()
% The parts, from the builders of the CAD plan.
spur = @(z, b) struct('z', z, 'mn', 2, 'alpha_n', 20, 'b', b);
P{1} = gbd.cad.part.gear('planet', spur(37, 70), struct('bore', 57, 'bore_type', 'raceway'), struct('qty', 4));
P{2} = gbd.cad.part.ring('ring', spur(119, 70), 257);
shaft = gbd.cad.part.shaft('pinion', shaftSpec(45, 0, {0, 20, 'journal', 85; 112, 132, 'journal', 85}, []));
shaft.z0 = 40;
G = setfield(spur(31, 52), 'beta', 15); %#ok<SFLD>
G.hand = 'right';
P{3} = gbd.cad.part.gear('pinion', G, [], struct('shaft', shaft));
P{4} = gbd.cad.part.pin('planet_pin', 43, 105, 21.5, struct('b', 70, 'qty', 4));
P{5} = gbd.cad.part.shaft('prop_shaft', shaftSpec(80, 50, ...
    {0, 45, 'spline', NaN; 60, 86, 'journal', 140; 200, 226, 'journal', 140}, struct('d', 160, 't', 20, 'z', 280)));
P{6} = gbd.cad.part.carrier('carrier', struct('N', 4), ...
    struct('m', 2, 'b', 70, 'ds', 90, 'dp', 74, 'brg', struct('d_pin', 43)), struct('d', 80, 'L', 20));
walls = struct('z', {0, 157.5}, 'seats', {[0 0 140 26], [0 0 180 40]}, 'passes', {[0 -100 45], zeros(0, 3)}, ...
    'side', {[], -1});
P{7} = gbd.cad.part.housing('housing_rear', struct('half', 'rear', 'z0', 0, 'z1', 160, 'joint', 160, ...
    'wall', [], 'zones', struct('z0', 0, 'z1', 400, 'circles', [0 0 280]), 'walls', walls));
P{8} = gbd.cad.part.bearing('brg_prop_roller', [], [], [], 'roller', ...
    struct('designation', 'NU 216 ECP', 'd', 80, 'D', 140, 'B', 26, 'catalog_ref', 'SKF, NU 216 ECP'));
for k = 1:numel(P)
    P{k}.partNo = sprintf('RGB-%d%02d', P{k}.group, k);
    P{k}.file = sprintf('RGB-%d%02d_%s', P{k}.group, k, P{k}.id);
end
end

function spec = shaftSpec(d_o, d_i, rows, flange)
spec = struct('d_o', d_o, 'd_i', d_i, 'stations', cell2struct(rows, {'z0', 'z1', 'role', 'D_brg'}, 2), 'flange', flange);
end

function s = put(s, varargin)
% The source of a row, from a document ('p') or assumed ('a'), and its other fields.
from = {'Deneme belgesi, Tablo 1', 'Test document, Table 1'};
if strcmp(varargin{1}, 'a')
    from = {'uygulamanın varsayımı: deneme verisi', 'assumption of the app: test data'};
end
s.source_tr = from{1};
s.source_en = from{2};
for k = 2:2:numel(varargin)
    s.(varargin{k}) = varargin{k + 1};
end
end

function g = gradeOf(id)
% A grade of the test data; what its table does not give is empty.
ROWS = {
    'P53', 'Pyrowear 53', 'AMS 6308', 'carburize', NaN, NaN, [58 63], [30 NaN], 'sementasyonlu, sertleştirilmiş, iki kez menevişlenmiş', 'carburized, hardened, double tempered'
    'N13', '32CrMoV13', '', 'nitride', NaN, NaN, [NaN NaN], [NaN NaN], 'ıslah edilmiş, nitrürlenmiş', 'quenched and tempered, nitrided'
    'M50NiL', 'M50NiL', 'AMS 6278', 'carburize', NaN, NaN, [60 64], [40 48], 'sementasyonlu, sertleştirilmiş', 'carburized, hardened'
    '4340', '4340', 'AMS 6414', 'through', 1240, NaN, [NaN NaN], [38 42], 'ıslah edilmiş', 'quenched and tempered'
    'A357', 'A357-T6', '', 't6', 310, 240, [NaN NaN], [NaN NaN], 'T6 durumunda döküm', 'cast, T6 condition'};
r = ROWS(strcmp(ROWS(:, 1), id), :);
rho = 7.85e-6;
if strcmp(id, 'A357')
    rho = 2.68e-6;
end
g = put(struct('id', id, 'name', r{2}, 'aliases', {{}}, 'wnr', '', 'uns', '', 'ams', r{3}, 'en', '', ...
    'heat_class', r{4}, 'C_pct', NaN, 'Rm_MPa', r{5}, 'Rp02_MPa', r{6}, 'E_MPa', NaN, 'rho_kg_mm3', rho, ...
    'case_HV', NaN, 'case_HRC_lo', r{7}(1), 'case_HRC_hi', r{7}(2), 'core_HRC_lo', r{8}(1), 'core_HRC_hi', r{8}(2), ...
    'Tmax_C', NaN, 'condition_tr', r{9}, 'condition_en', r{10}, 'note_tr', '', 'note_en', ''), 'p', ...
    'source_url', 'https://example.com/materials', ...
    'read_date', '2026-12-22');
end

function h = heatOf(p, grade)
% The heat treatment: depths of the test data, the grinding stock assumed.
kind = gradeOf(grade).heat_class;
h = put(struct('process', kind, 'depth_lo', NaN, 'depth_hi', NaN, 'limit_HV', NaN, 'stock', NaN, ...
    'before_lo', NaN, 'before_hi', NaN, 'case_HRC', [NaN NaN], 'core_HRC', [NaN NaN], 'iso_grade', '', ...
    'time_h', NaN, 'checks', gbd.calc.check()), 'p');
switch kind
    case 'carburize'
        h = put(h, 'p', 'depth_lo', 0.5, 'depth_hi', 0.7, 'limit_HV', 550, 'stock', 0.15, 'before_lo', 0.65, ...
            'before_hi', 0.85, 'case_HRC', [58 63], 'core_HRC', [30 NaN], 'iso_grade', 'MQ', 'time_h', 5.4);
        if strcmp(p.kind, 'pin')
            h = put(h, 'p', 'depth_lo', 1, 'depth_hi', 1.5, 'before_lo', 1.15, 'before_hi', 1.65, ...
                'case_HRC', [60 64], 'core_HRC', [40 48], 'iso_grade', '');
        end
        h.checks = gbd.calc.check('depth_low', {'sertleşme derinliği', 'case depth'}, 'pass', h.depth_lo, 0.461, 'mm', {'', ''});
    case 'nitride'
        h = put(h, 'p', 'depth_lo', 0.5, 'depth_hi', 0.7, 'stock', 0, 'before_lo', 0.5, 'before_hi', 0.7);
        h.checks = gbd.calc.check('depth_high', {'nitrürleme derinliği', 'nitriding depth'}, 'finding', 0.7, 0.6, 'mm', ...
            {'derinlik 0,6 mm sınırını aşar: derin nitrürleme', 'the depth is above 0.6 mm: deep nitriding'});
    case 'through'
        h = put(h, 'p', 'core_HRC', [38 42]);
end
end

function r = routeOf(id)
% The operations of a part in the order of the route rules.
OPS = struct( ...
    'planet', {{'forge normalize rough_turn hob deburr carburize harden subzero temper bore_grind gear_grind temper_etch magnetic shot_peen superfinish gear_inspect mark'}}, ...
    'ring', {{'ring_roll quench_temper rough_turn stress_relieve shape deburr nitride hone superfinish magnetic gear_inspect mark'}}, ...
    'pinion', {{'bar_cut normalize rough_turn hob deburr carburize harden subzero temper cyl_grind gear_grind temper_etch magnetic shot_peen superfinish gear_inspect mark'}}, ...
    'planet_pin', {{'bar_cut rough_turn carburize harden subzero temper cyl_grind temper_etch superfinish magnetic mark'}}, ...
    'prop_shaft', {{'forge normalize rough_turn quench_temper finish_turn gun_drill spline_cut deburr cyl_grind magnetic shot_peen plate balance mark'}}, ...
    'carrier', {{'forge ultrasonic normalize rough_turn quench_temper finish_mill stress_relieve line_bore cyl_grind magnetic shot_peen balance mark'}}, ...
    'housing_rear', {{'cast heat_t6 xray penetrant rough_mill finish_mill penetrant pressure_test coat liner_fit line_bore paint mark'}}, ...
    'brg_prop_roller', {{'buy incoming'}});
GATES = struct('carburize', {{'kuponda derinlik ve sertlik', 'depth and hardness on a coupon', 'AMS 2759/7'}}, ...
    'temper_etch', {{'taşlama yanığı yok', 'no grinding burn', 'ISO 14104'}}, ...
    'magnetic', {{'belirti yok', 'no indications', 'ASTM E1444'}}, ...
    'shot_peen', {{'Almen şeridi ve örtme', 'Almen strip and coverage', 'AMS 2432'}});
T = gbd.prod.data('operations');
r = struct('ops', gbd.prod.shape('ops'), 'skipped', gbd.prod.shape('skipped'), 'checks', gbd.calc.check(), 'version', '1');
for op = strsplit(OPS.(id){1})
    t = table2struct(T(T.op == op{1}, :));
    n = numel(r.ops) + 1;
    gate = {'', '', ''};
    if isfield(GATES, op{1})
        gate = GATES.(op{1});
    end
    o = put(struct('no', 10 * n, 'op', op{1}, 'name_tr', char(t.name_tr), 'name_en', char(t.name_en), ...
        'machine', char(t.machine), 'why_tr', ['parçanın bu yüzeyleri bu adımda oluşur: ' lower(char(t.name_tr))], ...
        'why_en', ['this step makes these surfaces of the part: ' lower(char(t.name_en))], ...
        'gate_tr', gate{1}, 'gate_en', gate{2}, 'spec', gate{3}, 'ruleId', [id '_' op{1}], 'origin', 'kural'), 'p');
    if strcmp(id, 'prop_shaft') && strcmp(op{1}, 'deburr')
        o = put(o, 'a', 'ruleId', '', 'origin', 'kullanıcı');
    end
    r.ops = [r.ops, o];
end
if strcmp(id, 'ring')
    r.skipped = [put(struct('op', 'gear_grind', 'why_tr', 'ince sert tabaka taşlanmaz, çarpılma küçüktür', ...
        'why_en', 'the thin hard layer is not ground, the distortion is small', 'ruleId', 'ring_no_grind'), 'p'), ...
        put(struct('op', 'temper_etch', 'why_tr', 'yöntem nitrürlü parçaya uygulanmaz', ...
        'why_en', 'the method does not apply to nitrided parts', 'ruleId', 'ring_no_etch'), 'a')];
end
if ~strcmp(id, 'brg_prop_roller')
    r.checks = gbd.calc.check('order', {'işlem sırası', 'order of the operations'}, 'pass', NaN, NaN, '–', {'', ''});
end
end

function C = checksOf(p)
% Two checks of the manufacturability of a made part, one of the housing not evaluated.
C = gbd.prod.shape('dfm');
rows = {'width', {'uzunluk/çap', 'length over diameter'}, 'pass', 0.95, 1.5, 'L/D ≤ 1,5', ...
    'uzunluk/çap 0,95; sınır en çok 1,5', 'length over diameter 0.95; limit at most 1.5'};
if strcmp(p.kind, 'housing')
    rows(2, :) = {'wall_thickness', {'et kalınlığı', 'wall thickness'}, 'not_evaluated', 5, NaN, 't ≥ t_{min}', ...
        'et kalınlığı 5 mm; alaşımın sınırı bilinmiyor', 'wall thickness 5 mm; the limit of the alloy is not known'};
elseif strcmp(p.kind, 'pin')
    rows(2, :) = {'rim_ratio', {'jant oranı', 'rim ratio'}, 'finding', 1.29, 1.3, 's_{R}/h_{t} ≥ 1,3', ...
        'jant 5,8 mm, diş yüksekliği 4,5 mm, oran 1,29; sınır en az 1,3', 'rim 5.8 mm, tooth height 4.5 mm, ratio 1.29; limit at least 1.3'};
end
for k = 1:size(rows, 1)
    r = rows(k, :);
    c = gbd.calc.check(r{1}, r{2}, r{3}, r{4}, r{5}, '–', {r{7}, r{8}});
    c.ruleId = ['rule_' r{1}];
    c.formula = r{6};
    c.basis = 'source';
    [c.evidence_tr, c.evidence_en] = r{7:8};
    c.action_tr = 'Ölçüyü sınırın içine alın.';
    c.action_en = 'Bring the size inside the limit.';
    c = put(c, 'p');
    if k == 1
        c = put(c, 'a', 'basis', 'assumption');
    end
    C = [C, c]; %#ok<AGROW>
end
end

function I = inspectionOf(p, route)
% Lines of every group a part has, the last one of a made part not evaluated.
last = route.ops(end).op;
if strcmp(p.make_buy, 'buy')
    rows = {'size', 'Delik çapı', 'Bore diameter', 'd', 79.985, 80, 'mm', 'incoming'};
else
    rows = {'size', 'Dış çap', 'Outer diameter', 'D', 99.95, 100.05, 'mm', last
        'surface', 'Yüzey pürüzlülüğü', 'Surface roughness', 'R_{a}', NaN, 0.4, 'µm', last
        'hardness', 'Çekirdek sertliği', 'Core hardness', '', 30, NaN, 'HRC', last
        'ndt', 'Çatlak muayenesi', 'Crack detection', '', NaN, NaN, '–', last};
    if ~isempty(p.gear)
        rows = [{'teeth', 'Tek hatve sapması', 'Single pitch deviation', 'f_{p}', NaN, 5.9, 'µm', 'gear_inspect'
            'teeth', 'Toplam hatve sapması', 'Total cumulative pitch deviation', 'F_{p}', NaN, 18, 'µm', 'gear_inspect'}; rows];
    end
    rows(end + 1, :) = {'gdt', 'Konum', 'Position', '', NaN, NaN, 'mm', last};
end
I = gbd.prod.shape('inspection');
for k = 1:size(rows, 1)
    r = rows(k, :);
    s = put(struct('no', 10 * k, 'group', r{1}, 'name_tr', r{2}, 'name_en', r{3}, 'symbol', r{4}, 'lo', r{5}, ...
        'hi', r{6}, 'unit', r{7}, 'method_tr', 'üç boyutlu ölçme', 'method_en', 'coordinate measurement', ...
        'sample_tr', 'her parça', 'sample_en', 'every piece', 'after_op', r{8}, 'spec', '', ...
        'ruleId', sprintf('insp_%s_%d', r{1}, k), 'state', 'planned', 'reason_tr', '', 'reason_en', ''), 'p');
    if strcmp(r{1}, 'gdt')
        s = put(s, 'a', 'state', 'not_evaluated', 'reason_tr', 'teknik resim önerileri yok', ...
            'reason_en', 'no drawing proposals');
    end
    I = [I, s]; %#ok<AGROW>
end
end

function K = costOf(it)
% A line per operation at made-up times and a machine rate of 100, and the lines of the
% material or the purchase without a price.
L = gbd.prod.shape('lines');
for o = it.route.ops
    if any(strcmp(o.machine, {'forge', 'foundry', 'supplier', 'coating'}))
        s = struct('op', o.op, 'machine', o.machine, 'main_min', 0, 'aux_min', 0, 'setup_min', 0, ...
            'lo_min', 0, 'hi_min', 0, 'item', ['service_' o.op], 'item_tr', o.name_tr, 'item_en', o.name_en, 'amount', 1, ...
            'unit', 'piece', 'price', NaN, 'cost', NaN, 'missing', true, 'basis', 'missing');
        s = put(s, 'a', 'source_tr', 'eksik: kamuya açık fiyat yok', 'source_en', 'missing: no public price');
    else
        t = [10 5 15];
        s = put(struct('op', o.op, 'machine', o.machine, 'main_min', t(1), 'aux_min', t(2), 'setup_min', t(3), ...
            'lo_min', sum(t) / 2, 'hi_min', 2 * sum(t), 'item', o.machine, 'item_tr', 'Tezgâh saati', 'item_en', 'Machine hour', 'amount', sum(t) / 60, ...
            'unit', 'h', 'price', 100, 'cost', 100 * sum(t) / 60, 'missing', false, 'basis', 'assumption'), 'a');
    end
    L = [L, s]; %#ok<AGROW>
end
if ~strcmp(it.mfg, 'bought')
    s = put(struct('op', '', 'machine', '', 'main_min', 0, 'aux_min', 0, 'setup_min', 0, ...
        'lo_min', 0, 'hi_min', 0, 'item', ['material_' it.grade.id], 'item_tr', it.grade.name, 'item_en', it.grade.name, ...
        'amount', it.blank.mass_kg, 'unit', 'kg', 'price', NaN, 'cost', NaN, 'missing', true, 'basis', 'missing'), 'a', ...
        'source_tr', 'eksik: kamuya açık fiyat yok', 'source_en', 'missing: no public price');
    L = [L, s];
end
gone = L([L.missing]);
t = sum([L.main_min] + [L.aux_min] + [L.setup_min]);
K = struct('lines', L, 'time_min', t, 'time_lo', t / 2, 'time_hi', 2 * t, 'cost', NaN, 'cost_lo', NaN, 'cost_hi', NaN, ...
    'missing', struct('item', {gone.item}, 'item_tr', {gone.item_tr}, 'item_en', {gone.item_en}, 'unit', {gone.unit}), ...
    'assumed', nnz(strcmp({L.basis}, 'assumption')), 'label_tr', 'genel model', 'label_en', 'general model');
end

function T = proposalsOf(p)
% Drawing proposals in the form of gbd.cad.drw.proposals: a fit and a roughness per seat, a
% datum on the first cylinder and one frame on another surface.
FIT = struct('bearing_seat_shaft', 'k5', 'bearing_seat_housing', 'H6', 'pin_seat', 'n6', 'pin_bore', 'H7', 'seat', 'H7');
T = struct('fits', struct('surfaceId', {}, 'd', {}, 'class', {}, 'ruleId', {}, 'source', {}, 'origin', {}), ...
    'datums', struct('letter', {}, 'surfaceIds', {}, 'kind', {}, 'ruleId', {}), ...
    'frames', struct('key', {}, 'characteristic', {}, 'zone', {}, 'value_mm', {}, 'modifier', {}, 'datumRefs', {}, ...
    'ruleId', {}, 'source', {}, 'origin', {}, 'explain_tr', {}, 'explain_en', {}), ...
    'surfaces', struct('surfaceId', {}, 'Ra', {}, 'ruleId', {}, 'source', {}, 'origin', {}), ...
    'noRule', struct('surfaceId', {}, 'type', {}));
from = 'uygulamanın varsayımı: deneme verisi';
for s = reshape(p.surfaces, 1, [])
    if isfield(FIT, s.type)
        T.fits(end + 1) = struct('surfaceId', s.id, 'd', s.d, 'class', FIT.(s.type), 'ruleId', ['fit_' s.type], ...
            'source', from, 'origin', 'kural');
    elseif ~strcmp(s.type, 'raceway')
        T.noRule(end + 1) = struct('surfaceId', s.id, 'type', s.type);
    end
    if ~isnan(s.d)
        T.surfaces(end + 1) = struct('surfaceId', s.id, 'Ra', 0.4, 'ruleId', ['ra_' s.type], 'source', from, 'origin', 'kural');
    end
end
turned = p.surfaces(~isnan([p.surfaces.d]));
T.datums = struct('letter', 'A', 'surfaceIds', {{turned(1).id}}, 'kind', 'axis', 'ruleId', 'datum_axis');
T.frames = struct('key', [p.id '/' turned(1).id '/cylindricity'], 'characteristic', 'cylindricity', 'zone', 'width', ...
    'value_mm', 0.006, 'modifier', '', 'datumRefs', {{}}, 'ruleId', 'gdt_form', 'source', from, 'origin', 'kural', ...
    'explain_tr', 'Yüzey silindir biçiminde olmalı.', 'explain_en', 'The surface must be a cylinder.');
if numel(turned) > 1
    T.frames(2) = struct('key', [p.id '/' turned(2).id '/total_runout'], 'characteristic', 'total_runout', ...
        'zone', 'width', 'value_mm', 0.012, 'modifier', '', 'datumRefs', {{'A'}}, 'ruleId', 'gdt_runout', ...
        'source', from, 'origin', 'kural', 'explain_tr', 'Yüzey A eksenine göre salgısız dönmeli.', ...
        'explain_en', 'The surface must run true about the axis A.');
end
end
