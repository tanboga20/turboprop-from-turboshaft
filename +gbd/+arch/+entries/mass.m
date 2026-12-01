function e = mass(id, txt, lead, parts, m, env, in)
%MASS Trace entry of the mass breakdown and the mass limit.
%   e = gbd.arch.entries.mass(id, txt, lead, parts, m, env, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   lead holds the input rows the architecture words (nx4 cell: name, value, unit,
%   source: the dimensions its masses come from), parts the masses of its gear parts as
%   output rows (nx3 cell: name, value, unit) and env the rows of its housing envelope
%   (nx3 cell). m is the mass breakdown (its fields shafts, bearings, housing, accessory,
%   misc and total are read) [kg] and in the legacy-form inputs.
%   Inputs after lead: the densities, the housing wall and factor, the accessory mass,
%   the misc share and m_max. Outputs: parts, then the shafts, bearings, housing,
%   accessory drives, misc parts and the total, then env. Check: m_total <= m_max.
%   The guide (gbd.trace.guide) reads the step: the sum of the parts, the misc share and
%   the total with their numbers, the margin to m_max and the heaviest parts, the step
%   after it and the fixed assumptions of the rough model. The architecture gives, in
%   txt.guide, the relations of its own part masses and housing (method and design).

inputs = [lead; {
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  'varsayım: rgb_inputs.rho_al (A357 döküm gövde)'
    't_w',          in.housing_wall,    'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor,  '–',       'varsayım: rgb_inputs.housing_factor (kaburga, flanş, yatak yuvaları)'
    'm_accessory',  in.m_accessory,     'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,      '–',       'varsayım: rgb_inputs.misc_share'
    'm_max',        in.m_max,           'kg',      'parametre: m_max_kg (SYS-06)'
    }];
outputs = [parts; {
    'm_shafts',     m.shafts,     'kg'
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
    base = struct('purpose', purpose(lang), 'method', {method(lang)}, ...
        'design', {design(names)}, 'meaning', {meaning(V, checks, names, lang)}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(V, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, outputs, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function c = purpose(lang)
c = byLang(lang, ['Bu adım tasarımın kuru kütlesini ana ölçülerinden kaba bir modelle toplar ve kütle ' ...
    'sınırını denetler. Tasarımlar bu kütleyle karşılaştırılır: seçim (select) en hafif tasarımı ve ' ...
    'onun yakınındakileri bununla bulur.'], ['This step adds up the dry mass of the design with a rough ' ...
    'model from its main dimensions and checks the mass limit. The designs are compared by this mass: ' ...
    'the selection (select) finds the lightest design and those near it with it.']);
end

function c = method(lang)
c = {byLang(lang, ['Parçalar ana ölçülerden kaba katsayılarla bulunur: dişliler dolu silindirin bir ' ...
    'payı (gövde ağırlaştırma delikleri ve göbek için), çember 3,5 modüllük jantla, taşıyıcı iki plaka ve ' ...
    'N pim, miller delikli silindir, rulmanlar deliğin çapından, gövde döküm alüminyum bir kabuk; ' ...
    'sızdırmazlık, jet, boru, cıvata ve sensörler alt toplamın s_misc payıdır (turboprop-from-turboshaft ' ...
    'final raporu, bölüm IV.C):' newline 'm_misc = s_misc·Σ m_i,  m_total = Σ m_i + m_misc ≤ m_max'], ...
    ['The parts follow from the main dimensions with rough factors: the gears as a share of a solid ' ...
    'cylinder (for webs, lightening holes and hubs), the ring with a rim of 3.5 modules, the carrier as ' ...
    'two plates and N pins, the shafts as hollow cylinders, the bearings from their bore, the housing as ' ...
    'a cast aluminium shell; the seals, jets, tubes, bolts and sensors are the share s_misc of the ' ...
    'subtotal (turboprop-from-turboshaft final report, Section IV.C):' newline ...
    'm_misc = s_misc·Σ m_i,  m_total = Σ m_i + m_misc ≤ m_max'])};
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
c = gbd.trace.guideChecks(checks, lang);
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
c{end + 1} = sprintf(byLang(lang, ['En ağır üç parça: %s. Kütleyi düşürmek için en çok bunlara bakılır; ' ...
    'gövde ve millerin kütlesi kademelerin çapıyla, dişlilerinki çap ve diş genişliğiyle büyür.'], ...
    ['The three heaviest parts: %s. These are where mass is saved first; the housing and the shafts grow ' ...
    'with the diameters of the stages, the gears with their diameter and face width.']), ...
    strjoin(parts, byLang(lang, '; ', '; ')));
end

function s = share(x, lang)
% A share in percent in the format of lang.
p = gbd.ui.fmt(x, lang, 'Significant', 2);
s = byLang(lang, ['%' p], [p ' %']);
end

function c = next(lang)
c = {byLang(lang, ['select (Tasarım seçimi): m_total tasarımın anahtarıdır; seçim önce kütle sınırını ' ...
    'uygular, sonra en hafif tasarımı ve Δm yakınındakileri bununla bulur.'], ['select (Design ' ...
    'selection): m_total is the key of the design; the selection first applies the mass limit, then ' ...
    'finds the lightest design and those within Δm of it.'])};
end

function c = assumptions(V, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = {
    byLang(lang, ['Kütle modeli kabadır ve kalibre edilmemiştir: parça katsayıları önceki projenin ilk ' ...
        'aşamasındandır; tasarımlar arasında küçük bir kütle farkı kesin bir üstünlük değildir.'], ...
        ['The mass model is rough and uncalibrated: the part factors come from the first phase of the ' ...
        'earlier project; a small mass difference between designs is no sure advantage.'])
    sprintf(byLang(lang, ['Gövde döküm alüminyumdur (et kalınlığı t_w = %s mm, kaburga, flanş ve yatak ' ...
        'yuvaları için f_h = %s); aksesuar tahrikleri sabit %s kg''dır ve motorla ölçeklenmez.'], ...
        ['The housing is cast aluminium (wall t_w = %s mm, f_h = %s for ribs, flanges and bearing ' ...
        'seats); the accessory drives are a fixed %s kg and do not scale with the engine.']), ...
        n('t_w'), n('f_h'), n('m_accessory'))
    byLang(lang, ['Güneşin tahrik kamalısı, rulman oturağı çentikleri ve pervane flanşının ayrıntısı ' ...
        'kütlede yoktur.'], ['The drive spline of the sun, the notches of the bearing seats and the ' ...
        'detail of the propeller flange are not in the mass.'])};
c = reshape(c, 1, []);
end
