function R = realGearbox(engine)
%REALGEARBOX What is published of the real reduction gearbox of a library engine.
%   R = gbd.lib.realGearbox(engine) collects it from the data the app has: the numbers of the
%   gearbox (data/gearboxes.csv), its mass (data/gearbox_masses.csv) and, for an engine of which
%   only a few figures are known, its row in data/real_gearboxes.csv. R has the fields
%     class        'stages'  numbers of single stages are published (ratios, planets, teeth):
%                            the page Validation compares the app's design with them
%                  'some'    only a few figures of the whole gearbox
%                  'none'    nothing published
%                  'conversion'  the engine is a turboshaft: it has no propeller gearbox
%     ratio        overall ratio, NaN when not published
%     planets      number of planets (one row number per stage), [] when not published
%     teeth        true when tooth numbers are published
%     mass_kg      mass, NaN when not published; mass_kind says what it is: 'published', 'bound'
%                  (the gearbox is lighter than this) or 'family' (a gearbox of the same family)
%     mass_name_tr, mass_name_en   the gearbox a mass of the family belongs to
%     layout_tr, layout_en   its arrangement in words, '' when not published
%     source_tr, source_en, source_url   of the row of data/real_gearboxes.csv
%   A design study is no real gearbox: its mass (kind 'design') is not taken.

R = struct('class', 'none', 'ratio', NaN, 'planets', [], 'teeth', false, 'mass_kg', NaN, 'mass_kind', '', ...
    'mass_name_tr', '', 'mass_name_en', '', 'layout_tr', '', 'layout_en', '', 'source_tr', '', 'source_en', '', 'source_url', '');
data = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data');
engine = string(engine);

G = gbd.lib.gearboxes();
G = G(G.example == engine, :);
if ~isempty(G)
    R.ratio = first(G.value(G.quantity == "ratio_total"));
    R.planets = reshape(G.value(G.quantity == "planets"), 1, []);
    R.teeth = any(G.quantity == "z_s");
    if any(~isnan(G.stage))
        R.class = 'stages';
    end
    key = ['arch_' char(G.arch(1)) '_short'];
    if G.arch(1) == "M1" && any(G.quantity == "helix_angle" & G.value == 0 & G.stage == 1)
        key = [key '_spur'];
    end
    text = gbd.calc.shared.say(key);
    [R.layout_tr, R.layout_en] = text{:};
end

M = gbd.lib.readLibrary(fullfile(data, 'gearbox_masses.csv'), {'mass_kg'});
M = M(M.engine == engine & M.kind ~= "design", :);
if ~isempty(M)
    [R.mass_kg, R.mass_kind] = deal(M.mass_kg(1), char(M.kind(1)));
    if ~strcmp(R.mass_kind, 'bound') && M.id(1) ~= engine
        [R.mass_kind, R.mass_name_tr, R.mass_name_en] = deal('family', char(M.name_tr(1)), char(M.name_en(1)));
    end
end

T = gbd.lib.readLibrary(fullfile(data, 'real_gearboxes.csv'), {'ratio', 'mass_kg'});
T = T(T.engine == engine, :);
if ~isempty(T)
    R.ratio = T.ratio(1);
    R.planets = str2double(split(fillmissing(T.planets(1), 'constant', "")))';
    R.planets = R.planets(~isnan(R.planets));
    if ~isnan(T.mass_kg(1))
        [R.mass_kg, R.mass_kind] = deal(T.mass_kg(1), 'published');
    end
    text = fillmissing([T.arrangement_tr(1), T.arrangement_en(1), T.source(1), T.source_en(1), T.source_url(1)], 'constant', "");
    [R.layout_tr, R.layout_en, R.source_tr, R.source_en, R.source_url] = deal(char(text(1)), char(text(2)), ...
        char(text(3)), char(text(4)), char(text(5)));
end
E = gbd.lib.engines();
if any(E.type(E.id == engine) == "turboshaft")
    R.class = 'conversion';
elseif strcmp(R.class, 'none') && ~(isnan(R.ratio) && isnan(R.mass_kg) && isempty(R.planets) && isempty(R.layout_tr))
    R.class = 'some';
end
end

function v = first(v)
v = [reshape(v, 1, []), NaN];
v = v(1);
end
