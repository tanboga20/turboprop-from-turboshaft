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
%   rows name them (gears, a ring, a carrier only when the architecture gives their rows);
%   the sum of the parts, the misc share and the total with their numbers; the margin to
%   m_max; the three heaviest parts, each with what drives its mass (the housing its
%   envelope, the shafts the propeller shaft's share and its loads, the carrier the
%   planet circle, face width and pin, a gear its diameter and face width); the step after
%   it and the fixed assumptions of the rough model. The architecture gives, in
%   txt.guide, the relations of its own part masses and housing (method and design;
%   gbd.arch.entries.planetaryMass gives those of a planetary stage).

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
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(lang), 'method', {method(names, lang)}, ...
        'design', {design(names)}, 'meaning', {meaning(V, checks, names, lang)}, ...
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
has = @(x) any(strcmp(names, x));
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

function c = meaning(V, checks, names, lang)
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
drivers = arrayfun(@(k) driver(V, names{k}, lang), top, 'UniformOutput', false);
c{end + 1} = sprintf(gbd.ui.byLang(lang, 'En ağır üç parça: %s. Kütleyi düşürmek için en çok bunlara bakılır: %s.', ...
    'The three heaviest parts: %s. These are where mass is saved first: %s.'), strjoin(parts, '; '), ...
    strjoin(drivers, '; '));
end

function s = driver(V, name, lang)
% What drives the mass of part name, as a clause of the reading of the heaviest parts.
n = @(x) gbd.ui.fmt(x, lang);
switch name
    case 'm_housing'
        offset = '';
        if isKey(V, 'a_1')
            offset = gbd.ui.byLang(lang, ', eksen aralığı a_1', ', the centre distance a_1');
        end
        largest = gbd.ui.byLang(lang, 'en büyük dişli', 'the largest gear');
        if isKey(V, 'm_ring')
            largest = gbd.ui.byLang(lang, 'en büyük dişli ya da çember', 'the largest gear or the ring');
        end
        s = sprintf(gbd.ui.byLang(lang, ['m_housing zarfıyla büyür: zarf çapı D_z (%s)%s ve boy L_g (diş ' ...
            'genişlikleri ve sabit bölgeler)'], ['m_housing grows with its envelope: the envelope diameter D_z ' ...
            '(%s)%s and the length L_g (the face widths and the fixed zones)']), largest, offset);
    case 'm_shafts'
        if isKey(V, 'm_shaft,prop')
            p = V('m_shaft,prop').x;
            s = sprintf(gbd.ui.byLang(lang, ['m_shafts''ın m_shaft,prop = %s kg''ı (%s) pervane mili ve ' ...
                'flanşıdır; pervane milini kademeler değil pervane yükleri (M_1P, M_gyro, m_p) ile sabit ' ...
                'açıklık L_p ve konsol a_p boyutlandırır'], ['m_shaft,prop = %s kg of m_shafts (%s) is the ' ...
                'propeller shaft and its flange, which the propeller loads (M_1P, M_gyro, m_p) and the fixed ' ...
                'span L_p and overhang a_p size, not the stages']), n(p), share(100 * p / V('m_shafts').x, lang));
        else
            s = gbd.ui.byLang(lang, 'm_shafts mil çaplarıyla ve boylarıyla büyür', ...
                'm_shafts grows with the shaft diameters and lengths');
        end
    case 'm_carrier'
        s = gbd.ui.byLang(lang, ['m_carrier planet dairesiyle ((d_s + 2·d_p)²), diş genişliğiyle (plaka ' ...
            't_c = 0,25·b) ve planet rulmanının belirlediği pim çapı d_pin ile büyür'], ['m_carrier grows ' ...
            'with the planet circle ((d_s + 2·d_p)²), the face width (plate t_c = 0.25·b) and the pin diameter ' ...
            'd_pin the planet bearing sets']);
    case 'm_ring'
        s = gbd.ui.byLang(lang, 'm_ring çember çapı d_r ve diş genişliğiyle büyür', ...
            'm_ring grows with the ring diameter d_r and the face width');
    case {'m_pinion', 'm_gear', 'm_sun', 'm_planets'}
        s = sprintf(gbd.ui.byLang(lang, '%s dişli çapının karesi ve diş genişliğiyle büyür', ...
            '%s grows with the square of the gear diameter and with the face width'), name);
    case 'm_bearings'
        s = gbd.ui.byLang(lang, 'm_bearings mil deliklerinden gelir', 'm_bearings follows from the shaft bores');
    case 'm_accessory'
        s = gbd.ui.byLang(lang, 'm_accessory sabittir, motorla ölçeklenmez', 'm_accessory is fixed and does not scale');
    otherwise
        s = name;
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
if any(strcmp(names, 'm_sun'))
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
