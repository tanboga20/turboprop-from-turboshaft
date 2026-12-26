function C = conversion(engine)
%CONVERSION The design for a turboshaft beside that for the turboprop made from its family.
%   C = gbd.lib.conversion(engine) compares two examples of the library. A turboshaft has no
%   propeller gearbox, so nothing real can be set beside its design. But the maker may have
%   made a turboprop from the same engine (data/engine_relatives.csv, with the document that
%   says so). C has the fields
%     relative      id of that turboprop
%     name_tr, name_en   its name
%     mass_kg       [engine, relative] mass of the lightest design in the stored results
%                   (gbd.fea.library, data/fea)
%     torque_Nm     [engine, relative] torque of the propeller shaft: the design torque of the
%                   engine (T_design_Nm of the example) times the ratio of that design
%     kg_per_kNm    mass for each 1,000 N·m of that torque
%     source_tr, source_en, source_url
%   C is empty when no relative is known, or one of the two has no stored design.
%   The two numbers show whether the app works alike for both engines. They prove nothing
%   about a real gearbox.

C = [];
file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'engine_relatives.csv');
T = gbd.lib.readLibrary(file, {});
T = T(T.engine == string(engine), :);
if isempty(T)
    return
end
E = gbd.lib.engines();
E = E(E.id == T.relative(1), :);
ids = {char(engine), char(E.id)};
[mass, torque] = deal(NaN(1, 2));
for k = 1:2
    [~, L] = gbd.fea.library(ids{k});
    if isempty(L) || ~any([L.chosen])
        return
    end
    L = L(find([L.chosen], 1));
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, ids{k});
    [mass(k), torque(k)] = deal(L.mass, reg.value('T_design_Nm') * L.ratio);
end
C = struct('relative', ids{2}, 'name_tr', char(E.name_tr), 'name_en', char(E.name_en), 'mass_kg', mass, ...
    'torque_Nm', torque, 'kg_per_kNm', 1000 * mass ./ torque, 'source_tr', char(T.source(1)), ...
    'source_en', char(T.source_en(1)), 'source_url', char(fillmissing(T.source_url(1), 'constant', "")));
end
