function S = spec()
%SPEC The page definition of the stand-in calculator: torsion of a solid shaft.
%   S = stubcalc.spec() follows the calculator contract (gbd.calc.validateSpec): five
%   inputs in three sections, the power P_kW (1000 kW, 0,1 to 5000), the speed n_rpm
%   (1700 rpm, 1 to 30000), the diameter d_mm (60 mm, 5 to 500), the gear steel
%   gear_steel (a choice of gbd.params.definitions, which names its values) and the load
%   spectrum (a table of time shares share_pct and power shares power_pct, in %); the
%   four panels, three coverage items and fromDesign, which takes the power and speed
%   of the input shaft and of the propeller shaft from a design (stubResult).
%
%   Shared helper of the tests (not a test itself).

defs = gbd.params.definitions();
steel = defs(strcmp({defs.id}, 'gear_steel'));
spectrum = table([60; 40], [100; 70], 'VariableNames', {'share_pct', 'power_pct'});
spectrum.Properties.VariableUnits = {'%', '%'};
spectrum = addprop(spectrum, {'label_tr', 'label_en'}, {'variable', 'variable'});
spectrum.Properties.CustomProperties.label_tr = {'Süre payı', 'Güç oranı'};
spectrum.Properties.CustomProperties.label_en = {'Time share', 'Power share'};

loads = {'Yük', 'Load'};
shaft = {'Mil', 'Shaft'};
inputs = [
    inputOf('P_kW', {'Güç', 'Power'}, 'P', 'kW', 'number', {}, 1000, 0.1, 5000, loads, ...
        {'Motorun kalkış gücü ya da tasarımın bir milinin torku ve devri (Tasarımdan al).', ...
        'The take-off power of the engine, or the torque and speed of a shaft of the design (Take from the design).'})
    inputOf('n_rpm', {'Devir', 'Speed'}, 'n', 'rpm', 'number', {}, 1700, 1, 30000, loads, ...
        {'Milin anma devri; tasarımda kritik hız adımının devri.', ...
        'The rated speed of the shaft; in a design the speed of the critical speed step.'})
    inputOf('d_mm', {'Mil çapı', 'Shaft diameter'}, 'd', 'mm', 'number', {}, 60, 5, 500, shaft, ...
        {'Kendi taslağınızın dış çapı.', 'The outer diameter of your own draft.'})
    inputOf('gear_steel', {steel.label_tr, steel.label_en}, '\sigma_{lim}', '', 'choice', ...
        steel.choices, steel.choices{1}, [], [], shaft, ...
        {'Malzeme seçimi; izinli kayma gerilmesi bu taslak aracın sabitidir.', ...
        'The choice of material; the permissible shear stress is a constant of this stand-in tool.'})
    inputOf('spectrum', {'Yük spektrumu', 'Load spectrum'}, 't_{i}, P_{i}', '%', 'table', {}, ...
        spectrum, [], [], {'Yük spektrumu', 'Load spectrum'}, ...
        {'Görev profilinden: her satırın süre payı ve güç oranı.', ...
        'From the mission profile: the time share and power share of each row.'})
    ].';

% the diameter says what it is (gbd.calc.helpText); a calculator's rows <tool>_help_<id> do
% the same without these fields
[inputs.help_tr] = deal('');
[inputs.help_en] = deal('');
k = strcmp({inputs.id}, 'd_mm');
inputs(k).help_tr = 'Dolu milin dış çapı. Gerilme çapın küpüyle azalır.';
inputs(k).help_en = 'The outer diameter of the solid shaft. The stress falls with the cube of the diameter.';

panels = struct();
panels.howto_tr = {'Bu taslak araç, gücü ve devri verilen dolu bir milin burulma gerilmesini hesaplar.', ...
    'Gücü, devri ve mil çapını girin, çeliği seçin ve Hesapla''ya basın.', ...
    'Ana sonuç eşdeğer burulma gerilmesidir; çeliğin izinli değerini aşmıyorsa kontrol geçer.'};
panels.howto_en = {'This stand-in tool computes the torsional stress of a solid shaft from its power and speed.', ...
    'Enter the power, the speed and the shaft diameter, choose the steel and press Compute.', ...
    'The main result is the equivalent torsional stress; the check passes when it stays below the permissible value of the steel.'};
panels.sources_tr = {'Güç ve devir: motorun anma değerleri ya da Tasarımdan al ile gösterilen tasarımın milleri.', ...
    'Mil çapı: kendi taslağınız.', ...
    'İzinli gerilme: bu taslak aracın sabit değerleri, yalnız deneme için.'};
panels.sources_en = {'Power and speed: the rated values of the engine, or the shafts of the shown design through Take from the design.', ...
    'Shaft diameter: your own draft.', ...
    'Permissible stress: constants of this stand-in tool, for trials only.'};
panels.formulas_tr = {'T = 9549.297\,\frac{P}{n}', '\tau = \frac{16\,T \cdot 10^{3}}{\pi\,d^{3}}', ...
    '\tau_{eq} = \tau \left(\frac{\sum t_i\,(P_i/100)^3}{\sum t_i}\right)^{1/3}'};
panels.formulas_en = panels.formulas_tr;
panels.scope_tr = {'Dolu, yuvarlak kesitli bir mil; yalnız burulma.', ...
    'Eğilme, çentik etkisi ve yorulma hesaba katılmaz.'};
panels.scope_en = {'A solid shaft of round section; torsion only.', ...
    'Bending, notch effects and fatigue are not taken into account.'};

coverage = [
    struct('item_tr', 'Dolu milde burulma gerilmesi', 'item_en', 'Torsional stress of a solid shaft', ...
        'state', 'supported', 'reason_tr', '', 'reason_en', '')
    struct('item_tr', 'Yük spektrumu', 'item_en', 'Load spectrum', 'state', 'partial', ...
        'reason_tr', 'Küp ortalamayla tek bir eşdeğer gerilme; hasar birikimi yok.', ...
        'reason_en', 'One equivalent stress by the cubic mean; no damage accumulation.')
    struct('item_tr', 'Eğilme ve yorulma', 'item_en', 'Bending and fatigue', 'state', 'unsupported', ...
        'reason_tr', 'Taslak araç yalnız burulmayı hesaplar.', ...
        'reason_en', 'The stand-in tool computes torsion only.')
    ].';

S = struct('inputs', inputs, 'panels', panels, 'coverage', coverage, 'fromDesign', @fromDesign);
end

function e = inputOf(id, label, symbol, unit, type, choices, default, lo, hi, section, source)
% One input of the page, in the fields of the contract.
e = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'symbol', symbol, 'unit', unit, ...
    'type', type, 'choices', {choices}, 'default', {default}, 'lo', lo, 'hi', hi, ...
    'section_tr', section{1}, 'section_en', section{2}, 'source_tr', source{1}, 'source_en', source{2});
end

function sets = fromDesign(res)
% The input shaft and the propeller shaft of the design: the power from the design
% torque (layout.shafts) and the speed of the shaft (layout.critical), P = T n / 9549.297.
shafts = res.trace(strcmp({res.trace.id}, 'layout.shafts'));
critical = res.trace(strcmp({res.trace.id}, 'layout.critical'));
named = {'Giriş mili', 'Input shaft', 'T_design', 'n_in'
    'Pervane mili', 'Propeller shaft', 'T_prop,design', 'n_prop'};
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
for k = 1:size(named, 1)
    T = valueIn(shafts.inputs, named{k, 3});
    n = valueIn(critical.inputs, named{k, 4});
    sets(k).label_tr = named{k, 1};
    sets(k).label_en = named{k, 2};
    sets(k).values = struct('P_kW', T * n / 9549.297, 'n_rpm', n);
    sets(k).entry = struct('P_kW', 'layout.shafts', 'n_rpm', 'layout.critical');
end
end

function x = valueIn(T, name)
% The value of the row name of a trace table.
x = T.value{strcmp(T.name, name)};
end
