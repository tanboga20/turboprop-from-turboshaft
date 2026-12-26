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
%   is the mass breakdown (gbd.arch.layout.drawnMass: its fields shafts, bearings, coupling,
%   housing, fasteners and total are read, and prop_shaft: the propeller shaft with its flange,
%   part of m.shafts) [kg] and in the sizing inputs.
%   Inputs after lead: the densities. Outputs: parts, then the shafts (with the propeller
%   shaft's share m_shaft,prop, a share of m_shafts and no part of the sum), bearings, the
%   coupling when the design has one, housing, fasteners and the total, then env. Where the housing is
%   wider for its oil (gbd.cad.oil.sumpRoom), env and the relation of D_z show it. The entry has
%   no check. The guide (gbd.trace.guide) says how the parts are laid out and weighed (gears, a
%   ring, a carrier only when the architecture gives their rows, a part known by its name before
%   a stage tag: m_ring,2 is a ring); the sum of the parts with its numbers; the three heaviest
%   parts, each with what drives its mass (a gear its diameter and face width, the carrier the
%   planet circle, face width and pin, the housing its envelope, the shafts the propeller
%   shaft's share and the check that sizes it); the step after it; and what the mass leaves out.
%   txt.guide has data fields of the architecture:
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
%                F_thrust; rgb_layout and shaft_check). Required when m has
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
grown = gbd.arch.layout.sumpGrowth(in);
if grown > 0
    [txt, env] = withGrowth(txt, env, grown);
end
inputs = [lead; {
    'ρ',            in.rho_steel,       'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    'ρ_al',         in.rho_al,          'kg/mm³',  gbd.arch.entries.materialSource(in, 'housing', ['varsayım: rgb_inputs.rho_al (' gbd.ui.str('srcnote_25', 'tr') ')'])
    }];
shares = gbd.arch.entries.massShares();     % shares{1}: the propeller shaft's, m.prop_shaft
shaftRows = {'m_shafts', m.shafts, 'kg'; shares{1}, m.prop_shaft, 'kg'};
rest = {'m_bearings', m.bearings, 'kg'; 'm_coupling', m.coupling, 'kg'; 'm_housing', m.housing, 'kg'
    'm_fasteners', m.fasteners, 'kg'};
if m.coupling == 0                          % the gear sits on the propeller shaft itself
    rest(2, :) = [];
end
outputs = [parts; shaftRows; rest; {'m_total', m.total, 'kg'}; env];
V = gbd.trace.guideValues(inputs, outputs);
names = [reshape(parts(:, 1), 1, []), {'m_shafts'}, reshape(rest(:, 1), 1, [])];
data = struct('envelope', '', 'propShaft', gbd.trace.noChecks(), 'share', shares{1}, ...
    'faces', struct('tag', {}, 'b', {}), 'propGear', false);
if isfield(txt, 'guide') && isstruct(txt.guide)
    for f = {'envelope', 'propShaft', 'faces', 'propGear'}
        if isfield(txt.guide, f{1})
            data.(f{1}) = txt.guide.(f{1});
        end
    end
end
if isempty(data.propShaft)
    error('gbd:arch:propShaft', ['The mass entry with the propeller shaft''s share needs the checks of ' ...
        'that shaft (propShaft).']);
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    drivers = gbd.arch.entries.limitMoment(gbd.arch.entries.designMoment(meaning(V, names, data, lang), in, lang), in);
    if gbd.arch.stage.isPlain(in)
        drivers = gbd.arch.entries.plainWords(drivers);
    end
    own = {};                               % the items of the architecture after the general one
    if isfield(txt.guide, ['method_' lang])
        own = txt.guide.(['method_' lang]);
        txt.guide.(['method_' lang]) = {};
    end
    base = struct('purpose', purpose(lang), 'method', {[method(names, lang), own]}, ...
        'design', {design(names)}, 'meaning', {drivers}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(names, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, outputs, gbd.trace.noChecks(), G{:});
end

% ---------------------------------------------------------------- the guide

function [txt, env] = withGrowth(txt, env, grown)
% The texts and the envelope rows of a design whose housing is wider by grown [mm] than its gears ask
% for, so that its oil runs off (gbd.cad.oil.sumpRoom): a row for the growth, and the growth in the
% relation of D_z, as a formula and with its numbers.
name = 'ΔD_oil';
at = find(strcmp(env(:, 1), 'D_z'), 1);
env = [env(1:at - 1, :); {name, grown, 'mm'}; env(at:end, :)];
txt.formula_tex = strrep(txt.formula_tex, '30,\quad L_g', '30 + \Delta D_{oil},\quad L_g');
for i = 1:numel(txt.guide.design)
    d = txt.guide.design{i};
    if ~iscell(d)
        continue
    end
    for j = find(cellfun(@(x) iscell(x) && strcmp(x{1}, 'D_z'), d))
        plain = d{j}{3};
        d{j}(2:3) = {[d{j}{2} ' + ' name], @(v) plain(v) + v(name)};
    end
    txt.guide.design{i} = d;
end
txt.guide.method_tr{end + 1} = sprintf(['Bu tasarımda D_z ayrıca %s = %s mm büyüdü. Burun yukarı ya da aşağı ' ...
    'uçuşta yağ gövdenin bir ucunda toplanır. Gövdenin dibi bunun yarısı kadar alçaldı. Yağ artık dönen dişlilere değmeden çıkışa ulaşır.'], ...
    name, gbd.ui.fmtShort(grown, 'tr'));
txt.guide.method_en{end + 1} = sprintf(['In this design D_z also grew by %s = %s mm. With the nose up or down the ' ...
    'oil gathers at one end of the housing. The bottom of the housing is lower by half of this growth. So the oil ' ...
    'gets to the outlet before it reaches the turning gears.'], name, gbd.ui.fmtShort(grown, 'en'));
end

function c = purpose(lang)
c = gbd.ui.byLang(lang, ['Bu adım tasarımın kuru kütlesini, yani yağsız kütlesini bulur. Uygulama binlerce tasarımı ' ...
    'bu kütleyle karşılaştırır ve en hafif olanı arar.'], ['This step finds the dry mass of the design, the mass ' ...
    'without oil. The app compares thousands of designs by this mass and looks for the lightest one.']);
end

function c = method(names, lang)
% How the parts are laid out (gbd.arch.layout.drawnMass) in the words of the reader.
has = @(x) any(strcmp(baseName(names), x));
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
parts = {say(['Uygulama her parçayı, çizimdeki ölçüleriyle basit hacimlere böler. Hacimleri toplar ve malzemenin ' ...
    'yoğunluğuyla çarpar. Çizim kurallarının değerleri data/cad/geometry.csv dosyasındadır.'], ...
        ['The app divides each ' ...
    'part into simple volumes with the dimensions of its drawing. It adds them up and multiplies them by the density ' ...
    'of the material. The values of the drawing rules are in the file data/cad/geometry.csv.'])};
if any(cellfun(has, {'m_pinion', 'm_gear', 'm_sun', 'm_planets'}))
    parts{end + 1} = say(['Bir çarkın jantı, ince gövdesi ve göbeği ayrı hesaplanır. Dişleri, diş boşlukları ' ...
        'çıkarılarak sayılır.'], ['The rim, the thin web and the hub of a gear are calculated one by one. Its teeth ' ...
        'count without the spaces between them.']);
end
if has('m_carrier')
    parts{end + 1} = say(['Taşıyıcı iki dolu plakadan, planetlerin arasındaki taşıyıcı direklerinden, göbekten ve içi boş ' ...
        'pimlerden oluşur. Halka, dişlerinden dış çapına kadar dolu sayılır.'], ['The carrier consists of two ' ...
        'full plates, the posts between the planets, a hub and hollow pins. The ring counts as solid from its ' ...
        'teeth to its outer diameter.']);
end
parts{end + 1} = say(['Miller içi boş silindirdir. Pervane milinin flanşı da kütleye girer. Rulmanların iç ve dış ' ...
    'çapı arasındaki hacmin bir bölümü çeliktir.'], ['The shafts are hollow cylinders. The flange of the propeller ' ...
    'shaft is in the mass too. In a bearing a share of the volume between its bore and its outer diameter is steel.']);
parts{end + 1} = say(['Gövde dökme bir kabuktur. Duvarları, rulman yuvaları, kaburgaları ve cıvatalı ' ...
    'flanşı toplanır. Cıvatalar, somunlar, pullar ve merkezleme pimleri m_fasteners ' ...
    'satırındadır.'], ['The housing is a cast ' ...
    'shell. Its walls, bearing seats, ribs and bolted flange are added up. The bolts, nuts, washers ' ...
    'and dowel pins are in the row m_fasteners.']);
c = {gbd.trace.guideItem(strjoin(parts, ' '), 'm_i = ρ·V_i,  m_total = Σ m_i')};
end

function d = design(names)
% The total with its numbers.
sumOf = @(v) sum(cellfun(@(x) v(x), names));
d = {{'Toplam.', 'Total.', {'m_total', strjoin(names, ' + '), @(v) sumOf(v)}}};
end

function c = meaning(V, names, data, lang)
c = cell(1, 0);
names = names(cellfun(@(x) isKey(V, x), names));
if isempty(names) || ~isKey(V, 'm_total')
    return
end
m = cellfun(@(x) V(x).x, names);
total = V('m_total').x;
[~, order] = sort(m, 'descend');
top = order(1:min(3, numel(order)));
parts = arrayfun(@(k) sprintf('%s (%s) %s kg, %s', partName(names{k}, lang), names{k}, gbd.ui.fmtShort(m(k), lang), ...
    share(100 * m(k) / total, lang)), top, 'UniformOutput', false);
c{end + 1} = sprintf(gbd.ui.byLang(lang, 'En ağır üç parça: %s. Kütle en çok bunlarda azaltılabilir.', ...
    'The three heaviest parts: %s. This is where most mass can be saved.'), strjoin(parts, ' · '));
c = [c, arrayfun(@(k) driver(V, names{k}, data, lang), top, 'UniformOutput', false)];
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
% What drives the mass of part name, in whole sentences; the part named with its row, which
% carries its stage tag, and the dimensions of a tagged stage by their tagged symbols
% (d_s,2; b_2 from data.faces).
[~, tag] = strtok(name, ',');               % ',2' of m_ring,2; '' for an untagged part
w = @(symbol) [symbol tag];
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
switch baseName(name)
    case 'm_housing'
        apart = '';
        if isKey(V, 'a_1')
            apart = say(', eksen aralığı (a_1)', ', the centre distance (a_1)');
        elseif isKey(V, 'e')                         % the axis offset of M3
            apart = say(', eksen kaçıklığı (e)', ', the axis offset (e)');
        end
        s = [sprintf(say('Gövdenin kütlesini dış çapı (D_z)%s ve boyu belirler.', ...
            'The housing gets heavier with its outer diameter (D_z)%s and its length.'), apart) ' ' ...
            say('Boyu, dişlilerin diş genişliğinden ve rulmanların yerlerinden oluşur.', ...
            'The length consists of the face width of the gears and the places of the bearings.')];
        if strcmp(data.envelope, 'ring') || startsWith(data.envelope, 'D_h')
            ring = data.envelope;
            if strcmp(ring, 'ring')
                ring = 'D_h';
            end
            s = [s ' ' sprintf(say('Dış çapını halkanın dış çapı (%s) belirler.', ...
                'The outer diameter of the ring (%s) sets that of the housing.'), ring)];
        elseif strcmp(data.envelope, 'gear')
            s = [s ' ' say('Dış çapını en büyük dişlinin diş ucu çapı belirler.', ...
                'The tip diameter of the largest gear sets its outer diameter.')];
        elseif strcmp(data.envelope, 'idlers')
            s = [s ' ' say(['Dış çapını (D_z) ara mil dişlilerinin diş uçları belirler. Bu dişliler, milleri içeren ' ...
                'düzlemin iki yanında y uzaklığındadır (uç çapları d_a2 ve d_a3).'], ['The tips of the gears on the ' ...
                'intermediate shafts set its outer diameter (D_z). These gears and pinions lie at the distance y on ' ...
                'either side of the plane of the axes (tip diameters d_a2 and d_a3).'])];
        end
    case 'm_shafts'
        s = shaftDriver(V, name, data.propShaft, data.share, data.propGear, lang);
    case 'm_carrier'
        plate = [w('t_c') say(' = 0,25·b', ' = 0.25·b')];
        if ~isempty(tag)
            k = strcmp({data.faces.tag}, tag(2:end));
            plate = w('t_c');
            if any(k)
                plate = [plate say(' = 0,25·', ' = 0.25·') data.faces(find(k, 1)).b];
            end
        end
        s = sprintf(say(['Taşıyıcı, planetlerin uçlarına değen dairenin çapının karesiyle ağırlaşır (%s + 2·%s). ' ...
            'Diş genişliği de plakalarını kalınlaştırır (%s). Pimlerinin çapını planet rulmanı belirler (%s).'], ['The ' ...
            'carrier gets heavier with the square of the diameter over the planets (%s + 2·%s). A wider face makes ' ...
            'its plates thicker too (%s). The planet bearing sets the diameter of its pins (%s).']), w('d_s'), w('d_p'), plate, w('d_pin'));
    case 'm_ring'
        s = sprintf(say('Halka, çapı (%s) ve diş genişliği büyüdükçe ağırlaşır.', ...
            'The ring gets heavier with its diameter (%s) and its face width.'), w('d_r'));
    case {'m_pinion', 'm_gear', 'm_sun', 'm_planets'}
        s = sprintf(say('Bir dişlinin kütlesi, çapının karesiyle ve diş genişliğiyle büyür (%s).', ...
            'The mass of a gear grows with the square of its diameter and with its face width (%s).'), name);
    case 'm_bearings'
        s = say('Rulmanların kütlesi, oturdukları millerin çapından bulunur.', ...
            'The mass of the bearings follows from the diameters of the shafts they sit on.');
    case 'm_coupling'
        s = say('Kaplin, taşıyıcıyı pervane miline bağlar. Boyunu tork belirler.', ...
            'The coupling joins the carrier to the propeller shaft. The torque sets its length.');
    case 'm_fasteners'
        s = say('Cıvataların sayısını gövdenin çevresi, çapını taşıdıkları yük belirler.', ...
            'The circumference of the housing sets the number of the bolts, and their load sets their diameter.');
    otherwise
        s = sprintf(say('%s ölçüleriyle birlikte ağırlaşır.', '%s gets heavier with its dimensions.'), name);
end
end

function s = shaftDriver(V, name, checks, prop, gear, lang)
% The shafts' sentences: the propeller shaft's share prop (a row of
% gbd.arch.entries.massShares) and the check of layout.shafts that sizes it, with the
% loads that check takes (rgb_layout and shaft_check; with gear, the loads of a
% propeller shaft that carries a gear, gbd.arch.layout.gearPropShaft).
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
if ~isKey(V, prop)
    s = say('Miller, çapları ve boyları büyüdükçe ağırlaşır.', 'The shafts get heavier with their diameters and lengths.');
    return
end
p = V(prop).x;
s = sprintf(say('Millerin kütlesinin %s kadarı pervane milinden ve flanşından gelir (%s = %s kg).', ...
    'The propeller shaft and its flange make %s of the mass of the shafts (%s = %s kg).'), ...
    share(100 * p / V(name).x, lang), prop, gbd.ui.fmtShort(p, lang));
[~, k, margin] = gbd.trace.guideChecks(checks, lang);
q = checks(k).quantity;
pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
turns = say('Mil döndüğü için bu moment onu her turda bir kez iki yana eğer.', ...
    'As the shaft turns, this moment bends it both ways once in each turn.');
gyro = say('Jiroskopik moment (M_gyro) yalnız limit yük kontrollerine girer.', ...
    'The gyroscopic moment (M_gyro) enters only the checks at limit load.');
fatigue = startsWith(q, 'n_f');
if fatigue
    sets = sprintf(say('Bu milin çapını yorulma kontrolü belirler (%s, pay %%%s).', ...
        'The fatigue check sets the diameter of this shaft (%s, margin %s %%).'), q, pct);
else
    sets = sprintf(say('Bu milin çapını limit yükteki kontrol belirler (%s, pay %%%s).', ...
        'The check at limit load sets the diameter of this shaft (%s, margin %s %%).'), q, pct);
end
if gear && fatigue
    loads = {say(['Mili iki yük eğer: taşıdığı çarkın kuvvetleri ve pervanenin ağırlığı ile 1P momenti. Toplamları ' ...
        'en yüklü kesitte M_alt,prop olur.'], ['Two loads bend the shaft: the forces of the gear it carries, and ' ...
        'the weight of the propeller with the 1P moment. Their sum at the most heavily loaded section is M_alt,prop.']), turns, ...
        say(['Tork (T_prop,design) ve eksenel kuvvet (F_thrust + F_a,gear) ortalama gerilmeyi büyütür. Çark, ' ...
            'kademenin kuvvetlerini bu mile getirir.'], ['The torque (T_prop,design) and the axial force (F_thrust ' ...
        '+ F_a,gear) raise the mean stress. The gear brings the forces of the stage onto this shaft.']), gyro};
elseif gear
    loads = {say(['Bu yükte çarkın kuvvetleri K_tr katına, pervanenin ağırlığı n_z katına çıkar ve jiroskopik ' ...
        'moment (M_gyro) eklenir. En yüklü kesitteki moment M_lim,prop olur.'], ['At this load the forces of the ' ...
        'gear count K_tr times and the weight of the propeller n_z times. The gyroscopic moment (M_gyro) is added. ' ...
        'The moment at the most heavily loaded section is M_lim,prop.']), ...
        say(['Tork (K_tr·T_prop,design) ve eksenel kuvvet (F_thrust + K_tr·F_a,gear) de etki eder. Çark, kademenin ' ...
        'kuvvetlerini bu mile getirir.'], ['The torque (K_tr·T_prop,design) and the axial force (F_thrust + ' ...
        'K_tr·F_a,gear) act too. The gear brings the forces of the stage onto this shaft.'])};
elseif fatigue
    loads = {say(['Mili en çok dış rulmanda eğen moment, 1P momenti ile pervanenin ağırlığından gelir (M_alt,prop = ' ...
        'M_1P + m_p·g·a_p/1000).'], ['The moment that bends the shaft at the outer bearing comes from the 1P moment ' ...
        'and the weight of the propeller (M_alt,prop = M_1P + m_p·g·a_p/1000).']), turns, ...
        say(['Tork (T_prop,design) ve itki (F_thrust) ortalama gerilmeyi büyütür. Dişli kademeleri bu mili ' ...
            'kalınlaştırmaz.'], ...
        ['The torque (T_prop,design) and the thrust (F_thrust) raise the mean stress. The gear stages do not make ' ...
            'this shaft thicker.']), gyro};
else
    loads = {say(['Bu yükte pervanenin ağırlığı n_z katına çıkar ve jiroskopik moment eklenir (M_lim,prop = ' ...
        'n_z·m_p·g·a_p/1000 + M_gyro).'], ['At this load the weight of the propeller counts n_z times and the ' ...
        'gyroscopic moment is added (M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro).']), ...
        say('Tork (K_tr·T_prop,design) ve itki (F_thrust) de etki eder. Dişli kademeleri bu mili kalınlaştırmaz.', ...
        ['The torque (K_tr·T_prop,design) and the thrust (F_thrust) act too. The gear stages do not make this ' ...
            'shaft thicker.'])};
end
s = strjoin([{s, sets}, loads], ' ');
end

function s = share(x, lang)
% A share in percent in the format of lang.
p = gbd.ui.fmt(x, lang, 'Significant', 2);
s = gbd.ui.byLang(lang, ['%' p], [p ' %']);
end

function c = next(lang)
c = {gbd.ui.byLang(lang, ['select (Tasarım seçimi): uygulama en hafif tasarımı toplam kütleye bakarak bulur ' ...
    '(m_total).'], ['select (Design selection): the app compares the total mass of the designs (m_total) and finds ' ...
    'the lightest.'])};
end

function c = assumptions(names, lang)
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
detail = say('Yuvarlatmalar, pahlar ve millerdeki kanallar hesaba katılmaz.', ...
    'Fillets, chamfers and the grooves of the shafts are left out.');
if any(strcmp(baseName(names), 'm_sun'))
    detail = say('Yuvarlatmalar, pahlar, millerdeki kanallar ve güneş dişlinin kaması hesaba katılmaz.', ...
        'Fillets, chamfers, the grooves of the shafts and the spline of the sun gear are left out.');
end
c = {say(['Bu kütle bir arama tahminidir. Uygulama seçilen tasarımın parçalarını çizer ve onların kütlesini ayrıca ' ...
    'verir. İkisi biraz farklıdır, çünkü tahmin küçük ayrıntıları atlar.'], ['This mass is an estimate for the ' ...
    'search. The app draws the parts of the selected design and gives their mass too. The two differ a little, ' ...
    'because the estimate leaves out small details.']), ...
    say(['Aksesuar tahrikleri, yağ sistemi, sızdırmazlık elemanları ve sensörler bu kütlede yoktur. Gerçek bir dişli ' ...
    'kutusu bu yüzden daha ağırdır.'], ['The accessory drives, the oil system, the seals and the sensors are not in ' ...
    'this mass. A real gearbox is therefore heavier.']), detail};
end

function s = partName(name, lang)
% The part of row name in words, without its tag, as it stands inside a sentence.
words = {
    'm_housing',    'gövde',                  'housing'
    'm_shafts',     'miller',                 'shafts'
    'm_carrier',    'taşıyıcı',               'carrier'
    'm_ring',       'halka',                  'ring'
    'm_pinion',     'pinyon',                 'pinion'
    'm_gear',       'çark',                   'gear'
    'm_sun',        'güneş dişli',            'sun gear'
    'm_planets',    'planetler',              'planets'
    'm_bearings',   'rulmanlar',              'bearings'
    'm_coupling',   'kaplin',                 'coupling'
    'm_fasteners',  'bağlantı elemanları',    'fasteners'};
k = strcmp(words(:, 1), baseName(name));
s = name;
if any(k)
    s = words{k, 3 - strcmp(lang, 'tr')};
end
end
