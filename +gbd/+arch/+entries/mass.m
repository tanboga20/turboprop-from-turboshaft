function e = mass(id, txt, lead, parts, m, env, in)
%MASS Trace entry of the mass breakdown and the mass limit.
%   e = gbd.arch.entries.mass(id, txt, lead, parts, m, env, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   lead holds the input rows the architecture words (nx4 cell: name, value, unit,
%   source: the dimensions its masses come from), parts the masses of its gear parts as
%   output rows (nx3 cell: name, value, unit; m_pinion, m_gear, m_sun, m_planets, m_ring,
%   m_carrier, as many as it has) and env the rows of its housing envelope (nx3 cell). m
%   is the mass breakdown (its fields shafts, bearings, housing, accessory, misc and
%   total are read, and prop_shaft when it has one: the propeller shaft with its flange,
%   part of m.shafts) [kg] and in the legacy-form inputs.
%   Inputs after lead: the densities, the housing wall and factor, the accessory mass,
%   the misc share and m_max. Outputs: parts, then the shafts (with the propeller
%   shaft's share m_shaft,prop when m has it, a share of m_shafts and no part of the sum),
%   bearings, housing, accessory drives, misc parts and the total, then env. Check:
%   m_total <= m_max.
%   The guide (gbd.trace.guide) reads the step: the parts the model has, as the parts
%   rows name them (gears, a ring, a carrier only when the architecture gives their rows),
%   a part known by its name before a stage tag (m_ring,2 is a ring); the sum of the
%   parts, the misc share and the total with their numbers; the margin to m_max; the
%   three heaviest parts, each with what drives its mass (a gear its diameter and face
%   width, the carrier the planet circle, face width and pin, the housing its envelope,
%   the shafts the propeller shaft's share and the check that sizes it); the step after
%   it and the fixed assumptions of the rough model. The architecture gives, in
%   txt.guide, the relations of its own part masses and housing (method and design;
%   gbd.arch.entries.planetaryMass gives those of a planetary stage) and two data fields:
%     envelope   what sets the envelope diameter D_z of the housing: 'ring' (the outer
%                diameter of the ring, D_h) or 'gear' (the tip of the largest gear);
%                without it the reading names D_z alone
%     propShaft  the checks of the propeller shaft (gbd.arch.entries.shaftChecks of
%                layout.shafts): the one that governs is the one the reading names as
%                sizing the propeller shaft, with the loads it takes
inputs = [lead; {
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  'varsayım: rgb_inputs.rho_al (A357 döküm gövde)'
    't_w',          in.housing_wall,    'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor,  '–',       'varsayım: rgb_inputs.housing_factor (kaburga, flanş, yatak yuvaları)'
    'm_accessory',  in.m_accessory,     'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,      '–',       'varsayım: rgb_inputs.misc_share'
    'm_max',        in.m_max,           'kg',      'parametre: m_max_kg (SYS-06)'
    }];
shaftRows = {'m_shafts', m.shafts, 'kg'};
if isfield(m, 'prop_shaft')
    shaftRows(end + 1, :) = {'m_shaft,prop', m.prop_shaft, 'kg'};
end
outputs = [parts; shaftRows; {
    'm_bearings',   m.bearings,   'kg'
    'm_housing',    m.housing,    'kg'
    'm_accessory',  m.accessory,  'kg'
    'm_misc',       m.misc,       'kg'
    'm_total',      m.total,      'kg'
    }; env];
checks = gbd.trace.check('m_total', m.total, '<=', in.m_max);
V = gbd.trace.guideValues(inputs, outputs);
names = [reshape(parts(:, 1), 1, []), {'m_shafts', 'm_bearings', 'm_housing', 'm_accessory'}];
data = struct('envelope', '', 'propShaft', gbd.trace.noChecks());
if isfield(txt, 'guide') && isstruct(txt.guide)
    for f = reshape(fieldnames(data), 1, [])
        if isfield(txt.guide, f{1})
            data.(f{1}) = txt.guide.(f{1});
        end
    end
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(lang), 'method', {method(names, lang)}, ...
        'design', {design(names)}, 'meaning', {meaning(V, checks, names, data, lang)}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(V, names, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, outputs, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function c = purpose(lang)
c = gbd.ui.byLang(lang, ['Bu adım tasarımın kuru kütlesini ana ölçülerinden kaba bir modelle toplar ve kütle ' ...
    'sınırını denetler. Tasarımlar bu kütleyle karşılaştırılır: seçim (select) en hafif tasarımı ve ' ...
    'onun yakınındakileri bununla bulur.'], ['This step adds up the dry mass of the design with a rough ' ...
    'model from its main dimensions and checks the mass limit. The designs are compared by this mass: ' ...
    'the selection (select) finds the lightest design and those near it with it.']);
end

function c = method(names, lang)
has = @(x) any(strcmp(baseName(names), x));
parts = cell(1, 0);
if any(cellfun(has, {'m_pinion', 'm_gear', 'm_sun', 'm_planets'}))
    parts{end + 1} = gbd.ui.byLang(lang, ['dişliler dolu silindirin bir payı (disk gövdesi (ağ), hafifletme ' ...
        'delikleri ve göbek için)'], 'the gears as a share of a solid cylinder (for webs, lightening holes and hubs)');
end
if has('m_ring')
    parts{end + 1} = gbd.ui.byLang(lang, 'çember 3,5 modüllük jantla', 'the ring with a rim of 3.5 modules');
end
if has('m_carrier')
    parts{end + 1} = gbd.ui.byLang(lang, 'taşıyıcı iki plaka ve N pim', 'the carrier as two plates and N pins');
end
parts = [parts, gbd.ui.byLang(lang, {'miller delikli silindir', 'rulmanlar deliğin çapından', ...
    'gövde döküm alüminyum bir kabuk'}, {'the shafts as hollow cylinders', 'the bearings from their bore', ...
    'the housing as a cast aluminium shell'})];
c = {[gbd.ui.byLang(lang, 'Parçalar ana ölçülerden kaba katsayılarla bulunur: ', ...
    'The parts follow from the main dimensions with rough factors: ') strjoin(parts, ', ') ...
    gbd.ui.byLang(lang, ['; sızdırmazlık, jet, boru, cıvata ve sensörler alt toplamın s_misc payıdır ' ...
    '(turboprop-from-turboshaft final raporu, bölüm IV.C):'], ['; the seals, jets, tubes, bolts and ' ...
    'sensors are the share s_misc of the subtotal (turboprop-from-turboshaft final report, Section IV.C):']) ...
    newline 'm_misc = s_misc·Σ m_i,  m_total = Σ m_i + m_misc ≤ m_max']};
end

function d = design(names)
% The sum of the parts, the misc share and the total with their numbers.
sumOf = @(v) sum(cellfun(@(x) v(x), names));
d = {{'Toplam.', 'Total.', ...
    {'m_misc', ['s_misc·(' strjoin(names, ' + ') ')'], @(v) v('s_misc') * sumOf(v)}, ...
    {'m_total', [strjoin(names, ' + ') ' + m_misc'], @(v) sumOf(v) + v('m_misc')}}};
end

function c = meaning(V, checks, names, data, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
names = names(cellfun(@(x) isKey(V, x), names));
if isempty(names) || ~isKey(V, 'm_total')
    return
end
m = cellfun(@(x) V(x).x, names);
total = V('m_total').x;
[~, order] = sort(m, 'descend');
top = order(1:min(3, numel(order)));
parts = arrayfun(@(k) sprintf('%s = %s kg (%s)', names{k}, n(m(k)), share(100 * m(k) / total, lang)), ...
    top, 'UniformOutput', false);
drivers = arrayfun(@(k) driver(V, names{k}, data, lang), top, 'UniformOutput', false);
c{end + 1} = [sprintf(gbd.ui.byLang(lang, 'En ağır üç parça: %s. Kütleyi düşürmek için en çok bunlara bakılır.', ...
    'The three heaviest parts: %s. These are where mass is saved first.'), strjoin(parts, '; ')) ...
    sprintf(' %s.', drivers{:})];
end

function b = baseName(name)
% The name of a part before its stage tag: m_ring of m_ring,2 (planetaryMass); a cell of
% names gives a cell.
if iscell(name)
    b = cellfun(@baseName, name, 'UniformOutput', false);
else
    b = strtok(name, ',');
end
end

function s = driver(V, name, data, lang)
% What drives the mass of part name, as a sentence of the reading of the heaviest
% parts; the part named as the row names it, with its stage tag.
switch baseName(name)
    case 'm_housing'
        sets = '';
        if strcmp(data.envelope, 'ring')
            sets = gbd.ui.byLang(lang, 'çemberin dış çapının (D_h) belirlediği ', ', which the outer diameter of the ring (D_h) sets');
        elseif strcmp(data.envelope, 'gear')
            sets = gbd.ui.byLang(lang, 'en büyük dişlinin diş başı çapının belirlediği ', ...
                ', which the tip diameter of the largest gear sets');
        end
        if strcmp(lang, 'tr')
            offset = '';
            if isKey(V, 'a_1')
                offset = ', eksen aralığı a_1';
            end
            s = sprintf('%s, %szarf çapı D_z%s ve boy L_g (diş genişlikleri ve sabit bölgeler) ile büyür', ...
                name, sets, offset);
        else
            items = {['the envelope diameter D_z' sets]};
            if isKey(V, 'a_1')
                items{end + 1} = 'the centre distance a_1';
            end
            if ~isempty(sets) && isscalar(items)
                items{1} = [items{1} ','];   % the clause closed before the last item
            end
            s = sprintf('%s grows with %s and the length L_g (the face widths and the fixed zones)', name, ...
                strjoin(items, ', '));
        end
    case 'm_shafts'
        s = shaftDriver(V, name, data.propShaft, lang);
    case 'm_carrier'
        s = sprintf(gbd.ui.byLang(lang, ['%s planet dairesiyle ((d_s + 2·d_p)²), diş genişliğiyle (plaka ' ...
            't_c = 0,25·b) ve planet rulmanının belirlediği pim çapı d_pin ile büyür'], ['%s grows with the ' ...
            'planet circle ((d_s + 2·d_p)²), the face width (plate t_c = 0.25·b) and the pin diameter d_pin ' ...
            'the planet bearing sets']), name);
    case 'm_ring'
        s = sprintf(gbd.ui.byLang(lang, '%s çember çapı d_r ve diş genişliğiyle büyür', ...
            '%s grows with the ring diameter d_r and the face width'), name);
    case {'m_pinion', 'm_gear', 'm_sun', 'm_planets'}
        s = sprintf(gbd.ui.byLang(lang, '%s dişli çapının karesi ve diş genişliğiyle büyür', ...
            '%s grows with the square of the gear diameter and with the face width'), name);
    case 'm_bearings'
        s = sprintf(gbd.ui.byLang(lang, '%s mil deliklerinden gelir', '%s follows from the shaft bores'), name);
    case 'm_accessory'
        s = sprintf(gbd.ui.byLang(lang, '%s sabittir, motorla ölçeklenmez', '%s is fixed and does not scale'), name);
    otherwise
        s = name;
end
end

function s = shaftDriver(V, name, checks, lang)
% The shafts' sentence: the propeller shaft's share and the check of layout.shafts that
% sizes it, with the loads that check takes.
n = @(x) gbd.ui.fmt(x, lang);
if ~isKey(V, 'm_shaft,prop')
    s = sprintf(gbd.ui.byLang(lang, '%s mil çaplarıyla ve boylarıyla büyür', ...
        '%s grows with the shaft diameters and lengths'), name);
    return
end
p = V('m_shaft,prop').x;
part = share(100 * p / V(name).x, lang);
if strcmp(lang, 'tr')
    s = sprintf('m_shaft,prop = %s kg (%s içinde %s) pervane mili ve flanşıdır', n(p), name, part);
else
    s = sprintf('m_shaft,prop = %s kg of %s (%s) is the propeller shaft and its flange', n(p), name, part);
end
[~, k, margin] = gbd.trace.guideChecks(checks, lang);
if k == 0
    s = [s gbd.ui.byLang(lang, '; çapını kademeler değil layout.shafts adımının kontrolleri belirler', ...
        '; the checks of layout.shafts, not the stages, set its diameter')];
    return
end
q = checks(k).quantity;
pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
if startsWith(q, 'n_f')
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını yorulma kontrolü %s belirler (pay %%%s): M_1P ve m_p·g·a_p kaynaklı ' ...
        'eğilme ile pervane mili torku T_prop,design = 1000·P_design/ω_prop, sabit açıklık L_p ve konsol a_p ' ...
        'üzerinde; kademeler onu boyutlandırmaz, M_gyro ise yalnız sınır yük kontrolüne girer'], ['. Its ' ...
        'diameter is set by the fatigue check %s (margin %s %%): the bending from M_1P and m_p·g·a_p and the ' ...
        'torque T_prop,design = 1000·P_design/ω_prop over the fixed span L_p and overhang a_p; the stages do ' ...
        'not size it, and M_gyro enters only its limit-load check']), q, pct)];
else
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını sınır yük kontrolü %s belirler (pay %%%s): sınır momenti ' ...
        'M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro, tork K_tr·T_prop,design ve itki F_thrust, sabit açıklık ' ...
        'L_p ve konsol a_p üzerinde; kademeler onu boyutlandırmaz'], ['. Its diameter is set by the ' ...
        'limit-load check %s (margin %s %%): the limit moment M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro, the ' ...
        'torque K_tr·T_prop,design and the thrust F_thrust over the fixed span L_p and overhang a_p; the ' ...
        'stages do not size it']), q, pct)];
end
end

function s = share(x, lang)
% A share in percent in the format of lang.
p = gbd.ui.fmt(x, lang, 'Significant', 2);
s = gbd.ui.byLang(lang, ['%' p], [p ' %']);
end

function c = next(lang)
c = {gbd.ui.byLang(lang, ['select (Tasarım seçimi): m_total seçimin sıralama anahtarıdır; seçim önce kütle ' ...
    'sınırını uygular, sonra en hafif tasarımı ve Δm yakınındakileri bununla bulur.'], ['select (Design ' ...
    'selection): m_total is the sort key of the selection; the selection first applies the mass limit, ' ...
    'then finds the lightest design and those within Δm of it.'])};
end

function c = assumptions(V, names, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
if any(strcmp(baseName(names), 'm_sun'))
    detail = gbd.ui.byLang(lang, ['Güneşin tahrik yivi (spline), rulman oturağı çentikleri ve pervane flanşının ' ...
        'ayrıntısı kütlede yoktur.'], ['The drive spline of the sun, the notches of the bearing seats and the ' ...
        'detail of the propeller flange are not in the mass.']);
else
    detail = gbd.ui.byLang(lang, 'Rulman oturağı çentikleri ve pervane flanşının ayrıntısı kütlede yoktur.', ...
        'The notches of the bearing seats and the detail of the propeller flange are not in the mass.');
end
c = {
    gbd.ui.byLang(lang, ['Kütle modeli kabadır ve kalibre edilmemiştir: parça katsayıları önceki projenin ilk ' ...
        'aşamasındandır; tasarımlar arasında küçük bir kütle farkı kesin bir üstünlük değildir.'], ...
        ['The mass model is rough and uncalibrated: the part factors come from the first phase of the ' ...
        'earlier project; a small mass difference between designs is no sure advantage.'])
    sprintf(gbd.ui.byLang(lang, ['Gövde döküm alüminyumdur (et kalınlığı t_w = %s mm; kaburga, flanş ve yatak ' ...
        'yuvaları için f_h = %s); aksesuar tahrikleri sabit %s kg''dır ve motorla ölçeklenmez.'], ...
        ['The housing is cast aluminium (wall t_w = %s mm, f_h = %s for ribs, flanges and bearing ' ...
        'seats); the accessory drives are a fixed %s kg and do not scale with the engine.']), ...
        n('t_w'), n('f_h'), n('m_accessory'))
    detail};
c = reshape(c, 1, []);
end
