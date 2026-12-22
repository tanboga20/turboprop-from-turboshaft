function e = mass(id, txt, lead, parts, m, env, in)
%MASS Trace entry of the mass breakdown.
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
%   Inputs after lead: the densities, the housing wall and factor, the accessory mass and
%   the misc share. Outputs: parts, then the shafts (with the propeller shaft's share
%   m_shaft,prop when m has it, a share of m_shafts and no part of the sum), bearings,
%   housing, accessory drives, misc parts and the total, then env. The entry has no check.
%   The guide (gbd.trace.guide) reads the step: the parts the model has, as the parts
%   rows name them (gears, a ring, a carrier only when the architecture gives their rows),
%   a part known by its name before a stage tag (m_ring,2 is a ring); the sum of the
%   parts, the misc share and the total with their numbers; the three heaviest parts,
%   each with what drives its mass (a gear its diameter and face width, the carrier the
%   planet circle, face width and pin, the housing its envelope, the shafts the propeller
%   shaft's share and the check that sizes it); the step after it and the fixed
%   assumptions of the rough model. The architecture gives, in
%   txt.guide, the relations of its own part masses and housing (method and design;
%   gbd.arch.entries.planetaryMass gives those of a planetary stage) and two data fields:
%     envelope   what sets the envelope diameter D_z of the housing: 'ring' (the outer
%                diameter of the ring, D_h), the symbol of the outer diameter of a
%                tagged ring ('D_h,2'), 'gear' (the tip of the largest gear) or
%                'idlers' (the tips of the idler gears and pinions of M3 on either side
%                of the plane of the axes, 2·y + max(d_a2, d_a3)); without it the
%                reading names D_z alone
%     propShaft  the checks of the propeller shaft (gbd.arch.entries.shaftChecks of
%                layout.shafts): the one that governs is the one the reading names as
%                sizing the propeller shaft, with the loads it takes (the fatigue check:
%                the steady bending moment M_alt,prop = M_1P + m_p·g·a_p/1000 at the
%                outer bearing, which the rotating shaft sees as fully reversed bending,
%                the torque T_prop,design and the thrust F_thrust, its axial mean stress;
%                the limit-load checks: M_lim,prop with M_gyro, K_tr·T_prop,design and
%                F_thrust; legacy rgb_layout and shaft_check). Required when m has
%                prop_shaft: error gbd:arch:propShaft without it
%     propGear   (optional) true when the propeller shaft carries a gear
%                (gbd.arch.layout.gearPropShaft): the reading names the loads of that
%                shaft, the gear's forces with the propeller's at its most loaded section
%                and the axial force F_thrust + F_a,gear (at limit load F_thrust +
%                K_tr·F_a,gear), and that the gear brings the forces of the stage onto
%                it; false (default) for a carrier-driven shaft, which the stages do not
%                size
%     faces      the face width of each tagged planetary stage, a struct array with tag
%                ('2') and b (its symbol, 'b_2'), the field face of
%                gbd.arch.entries.planetaryMass: the reading of a tagged carrier names its
%                plate t_c,2 = 0.25·b_2; without the element of its tag it names the plate
%                alone. The reading of a tagged carrier or ring names the symbols of its
%                stage (d_s,2, d_p,2, d_pin,2, d_r,2)
%   The share rows (m_shaft,prop) are those gbd.arch.entries.massShares lists.
inputs = [lead; {
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  ['varsayım: rgb_inputs.rho_al (' gbd.ui.str('srcnote_25', 'tr') ')']
    't_w',          in.housing_wall,    'mm',      'varsayım: rgb_inputs.housing_wall'
    'f_h',          in.housing_factor,  '–',       ['varsayım: rgb_inputs.housing_factor (' gbd.ui.str('srcnote_26', 'tr') ')']
    'm_accessory',  in.m_accessory,     'kg',      'varsayım: rgb_inputs.m_accessory'
    's_misc',       in.misc_share,      '–',       'varsayım: rgb_inputs.misc_share'
    }];
shares = gbd.arch.entries.massShares();     % shares{1}: the propeller shaft's, m.prop_shaft
shaftRows = {'m_shafts', m.shafts, 'kg'};
if isfield(m, 'prop_shaft')
    shaftRows(end + 1, :) = {shares{1}, m.prop_shaft, 'kg'};
end
outputs = [parts; shaftRows; {
    'm_bearings',   m.bearings,   'kg'
    'm_housing',    m.housing,    'kg'
    'm_accessory',  m.accessory,  'kg'
    'm_misc',       m.misc,       'kg'
    'm_total',      m.total,      'kg'
    }; env];
V = gbd.trace.guideValues(inputs, outputs);
names = [reshape(parts(:, 1), 1, []), {'m_shafts', 'm_bearings', 'm_housing', 'm_accessory'}];
data = struct('envelope', '', 'propShaft', gbd.trace.noChecks(), 'share', shares{1}, ...
    'faces', struct('tag', {}, 'b', {}), 'propGear', false);
if isfield(txt, 'guide') && isstruct(txt.guide)
    for f = {'envelope', 'propShaft', 'faces', 'propGear'}
        if isfield(txt.guide, f{1})
            data.(f{1}) = txt.guide.(f{1});
        end
    end
end
if isfield(m, 'prop_shaft') && isempty(data.propShaft)
    error('gbd:arch:propShaft', ['The mass entry with the propeller shaft''s share needs the checks of ' ...
        'that shaft (txt.guide.propShaft, gbd.arch.entries.shaftChecks).']);
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    drivers = meaning(V, names, data, lang);
    if gbd.arch.stage.isPlain(in)
        drivers = gbd.arch.entries.plainWords(drivers);
    end
    base = struct('purpose', purpose(lang), 'method', {method(names, lang)}, ...
        'design', {design(names)}, 'meaning', {drivers}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(V, names, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, outputs, gbd.trace.noChecks(), G{:});
end

% ---------------------------------------------------------------- the guide

function c = purpose(lang)
c = gbd.ui.byLang(lang, ['Bu adım tasarımın kuru kütlesini ana ölçülerinden kaba bir modelle toplar. Tasarımlar ' ...
    'bu kütleyle karşılaştırılır: seçim (select) en hafif tasarımı ve onun yakınındakileri bununla bulur.'], ...
    ['This step adds up the dry mass of the design with a rough model from its main dimensions. The ' ...
    'designs are compared by this mass: the selection (select) uses it to find the lightest design and ' ...
    'those near it.']);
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
% the misc share and what it covers: turboprop-from-turboshaft calc/rgb_sizing
% (rgb_inputs.m:105, rgb_layout.m:97); in words below, as a guide names no file
c = {[gbd.ui.byLang(lang, 'Parçalar ana ölçülerden kaba katsayılarla bulunur: ', ...
    'The parts follow from the main dimensions with rough factors: ') strjoin(parts, ', ') ...
    gbd.ui.byLang(lang, ['; sızdırmazlık, jet, boru, cıvata ve sensörler alt toplamın s_misc payıdır ' ...
    '(önceki T700 çalışmasının girdi dosyası ve yerleşim betiği):'], ['; the seals, jets, tubes, bolts and ' ...
    'sensors are the share s_misc of the subtotal (the earlier T700 study''s input file and layout script):']) ...
    newline 'm_misc = s_misc·Σ m_i,  m_total = Σ m_i + m_misc']};
end

function d = design(names)
% The sum of the parts, the misc share and the total with their numbers.
sumOf = @(v) sum(cellfun(@(x) v(x), names));
d = {{'Toplam.', 'Total.', ...
    {'m_misc', ['s_misc·(' strjoin(names, ' + ') ')'], @(v) v('s_misc') * sumOf(v)}, ...
    {'m_total', [strjoin(names, ' + ') ' + m_misc'], @(v) sumOf(v) + v('m_misc')}}};
end

function c = meaning(V, names, data, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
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
% parts; the part named as the row names it, with its stage tag, and the dimensions of a
% tagged stage by their tagged symbols (d_s,2; b_2 from data.faces).
[~, tag] = strtok(name, ',');               % ',2' of m_ring,2; '' for an untagged part
w = @(symbol) [symbol tag];
switch baseName(name)
    case 'm_housing'
        sets = '';
        if strcmp(data.envelope, 'ring') || startsWith(data.envelope, 'D_h')
            ring = data.envelope;
            if strcmp(ring, 'ring')
                ring = 'D_h';
            end
            sets = sprintf(gbd.ui.byLang(lang, 'çemberin dış çapının (%s) belirlediği ', ...
                ', which the outer diameter of the ring (%s) sets'), ring);
        elseif strcmp(data.envelope, 'gear')
            sets = gbd.ui.byLang(lang, 'en büyük dişlinin diş başı çapının belirlediği ', ...
                ', which the tip diameter of the largest gear sets');
        elseif strcmp(data.envelope, 'idlers')
            sets = gbd.ui.byLang(lang, ['eksenlerin düzleminin iki yanında y uzaklıktaki ara mil ' ...
                'dişlilerinin diş başlarının (2·y + max(d_a2, d_a3)) belirlediği '], [', which the tips of ' ...
                'the idler gears and pinions at y on either side of the plane of the axes set (2·y + ' ...
                'max(d_a2, d_a3))']);
        end
        if strcmp(lang, 'tr')
            offset = '';
            if isKey(V, 'a_1')
                offset = ', eksen aralığı a_1';
            elseif isKey(V, 'e')                     % the axis offset of M3
                offset = ', eksen kaçıklığı e';
            end
            s = sprintf('%s, %szarf çapı D_z%s ve boy L_g (diş genişlikleri ve sabit bölgeler) ile büyür', ...
                name, sets, offset);
        else
            items = {['the envelope diameter D_z' sets]};
            if isKey(V, 'a_1')
                items{end + 1} = 'the centre distance a_1';
            elseif isKey(V, 'e')
                items{end + 1} = 'the axis offset e';
            end
            if ~isempty(sets) && isscalar(items)
                items{1} = [items{1} ','];   % the clause closed before the last item
            end
            s = sprintf('%s grows with %s and the length L_g (the face widths and the fixed zones)', name, ...
                strjoin(items, ', '));
        end
    case 'm_shafts'
        s = shaftDriver(V, name, data.propShaft, data.share, data.propGear, lang);
    case 'm_carrier'
        plate = [w('t_c') gbd.ui.byLang(lang, ' = 0,25·b', ' = 0.25·b')];
        if ~isempty(tag)
            k = strcmp({data.faces.tag}, tag(2:end));
            plate = w('t_c');
            if any(k)
                plate = [plate gbd.ui.byLang(lang, ' = 0,25·', ' = 0.25·') data.faces(find(k, 1)).b];
            end
        end
        s = sprintf(gbd.ui.byLang(lang, ['%s planet dairesiyle ((%s + 2·%s)²), diş genişliğiyle (plaka ' ...
            '%s) ve planet rulmanının belirlediği pim çapı %s ile büyür'], ['%s grows with the planet circle ' ...
            '((%s + 2·%s)²), the face width (plate %s) and the pin diameter %s the planet bearing sets']), ...
            name, w('d_s'), w('d_p'), plate, w('d_pin'));
    case 'm_ring'
        s = sprintf(gbd.ui.byLang(lang, '%s çember çapı %s ve diş genişliğiyle büyür', ...
            '%s grows with the ring diameter %s and the face width'), name, w('d_r'));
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

function s = shaftDriver(V, name, checks, prop, gear, lang)
% The shafts' sentence: the propeller shaft's share prop (a row of
% gbd.arch.entries.massShares) and the check of layout.shafts that sizes it, with the
% loads that check takes (legacy rgb_layout and shaft_check; with gear, the loads of a
% propeller shaft that carries a gear, gbd.arch.layout.gearPropShaft).
n = @(x) gbd.ui.fmt(x, lang);
if ~isKey(V, prop)
    s = sprintf(gbd.ui.byLang(lang, '%s mil çaplarıyla ve boylarıyla büyür', ...
        '%s grows with the shaft diameters and lengths'), name);
    return
end
p = V(prop).x;
part = share(100 * p / V(name).x, lang);
if strcmp(lang, 'tr')
    s = sprintf('%s = %s kg (%s içinde %s) pervane mili ve flanşıdır', prop, n(p), name, part);
else
    s = sprintf('%s = %s kg of %s (%s) is the propeller shaft and its flange', prop, n(p), name, part);
end
[~, k, margin] = gbd.trace.guideChecks(checks, lang);
q = checks(k).quantity;
pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
if gear && startsWith(q, 'n_f')
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını yorulma kontrolü %s belirler (pay %%%s): en yüklü kesitindeki ' ...
        'sürekli eğilme momenti M_alt,prop (dönen mil onu tam değişken eğilme olarak görür), taşıdığı çarkın ' ...
        'anma torkundaki kuvvetlerinden ve pervanenin 1 g ağırlığı ile 1P momentinden; pervane mili torku ' ...
        'T_prop,design ve itki ile çarkın eksenel kuvveti F_thrust + F_a,gear (eksenel ortalama gerilmesi). ' ...
        'Çark kademenin kuvvetlerini bu mile getirir, M_gyro ise yalnız sınır yük kontrollerine girer'], ...
        ['. Its diameter is set by the fatigue check %s (margin %s %%): the steady bending moment M_alt,prop at ' ...
        'its most loaded section, which the rotating shaft sees as fully reversed bending, from the forces of ' ...
        'the gear it carries at the rated torque and the propeller''s 1 g weight and 1P moment; the torque ' ...
        'T_prop,design and the thrust with the gear''s axial force F_thrust + F_a,gear (its axial mean stress). ' ...
        'The gear brings the forces of the stage onto this shaft, and M_gyro enters only its limit-load checks']), ...
        q, pct)];
elseif gear
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını sınır yük kontrolü %s belirler (pay %%%s): en yüklü ' ...
        'kesitindeki sınır momenti M_lim,prop, taşıdığı çarkın K_tr katı kuvvetlerinden ve pervanenin n_z katı ' ...
        'ağırlığı ile M_gyro''dan; sınır tork K_tr·T_prop,design ve itki ile çarkın sınır yükteki eksenel ' ...
        'kuvveti F_thrust + K_tr·F_a,gear. Çark kademenin kuvvetlerini bu mile getirir'], ['. Its diameter is ' ...
        'set by the limit-load check %s (margin %s %%): the limit moment M_lim,prop at its most loaded section, ' ...
        'from K_tr times the forces of the gear it carries and n_z times the propeller weight with M_gyro; the ' ...
        'limit torque K_tr·T_prop,design and the thrust with the gear''s axial force at limit load ' ...
        'F_thrust + K_tr·F_a,gear. The gear brings the forces of the stage onto this shaft']), q, pct)];
elseif startsWith(q, 'n_f')
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını yorulma kontrolü %s belirler (pay %%%s): dış rulmandaki ' ...
        'sürekli eğilme momenti M_alt,prop = M_1P + m_p·g·a_p/1000 (dönen mil onu tam değişken eğilme olarak ' ...
        'görür), pervane mili torku T_prop,design ve itki F_thrust (eksenel ortalama gerilmesi); kademeler onu ' ...
        'boyutlandırmaz, M_gyro ise yalnız sınır yük kontrollerine girer'], ['. Its diameter is set by the ' ...
        'fatigue check %s (margin %s %%): the steady bending moment M_alt,prop = M_1P + m_p·g·a_p/1000 at the ' ...
        'outer bearing, which the rotating shaft sees as fully reversed bending, the torque T_prop,design and ' ...
        'the thrust F_thrust (its axial mean stress); the stages do not size it, and M_gyro enters only its ' ...
        'limit-load checks']), q, pct)];
else
    s = [s sprintf(gbd.ui.byLang(lang, ['. Çapını sınır yük kontrolü %s belirler (pay %%%s): dış rulmandaki ' ...
        'sınır momenti M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro, sınır tork K_tr·T_prop,design ve itki ' ...
        'F_thrust; kademeler onu boyutlandırmaz'], ['. Its diameter is set by the limit-load check %s (margin ' ...
        '%s %%): the limit moment M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro at the outer bearing, the limit ' ...
        'torque K_tr·T_prop,design and the thrust F_thrust; the stages do not size it']), q, pct)];
end
end

function s = share(x, lang)
% A share in percent in the format of lang.
p = gbd.ui.fmt(x, lang, 'Significant', 2);
s = gbd.ui.byLang(lang, ['%' p], [p ' %']);
end

function c = next(lang)
c = {gbd.ui.byLang(lang, ['select (Tasarım seçimi): m_total seçimin sıralama anahtarıdır; seçim en hafif ' ...
    'tasarımı ve Δm yakınındakileri bununla bulur.'], ['select (Design selection): m_total is the sort key ' ...
    'of the selection, which uses it to find the lightest design and those within Δm of it.'])};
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
