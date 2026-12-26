function s = libraryNote(what, id, lang, T, need)
%LIBRARYNOTE The sentences under a library list, about the entry chosen in it.
%   s = gbd.ui.libraryNote('engine', id, lang, E) says of an engine of E (gbd.lib.engines) how it
%   drives its gearbox, what is published of its real gearbox (gbd.lib.realGearbox) and which
%   design the app finds in its example (gbd.fea.library, data/fea). So a published ratio or
%   mass stands beside that of the app. A turboshaft has none: there the design for the
%   turboprop of the same family stands beside it (gbd.lib.conversion).
%   s = gbd.ui.libraryNote('propeller', id, lang, P, need) says of a propeller of P whether it
%   can take the engine (gbd.lib.propellerFit), the diameters it is made with, and the values
%   the app estimates because its document does not give them.
%   For no entry ('') and for the user's own ('custom') s says what to do.

say = @(key) gbd.ui.str(['library_' key], lang);
f = @(x, varargin) gbd.ui.fmt(x, lang, varargin{:});
k = find(T.id == string(id), 1);
if isempty(k)
    s = say(['own_' what]);
    return
end
if strcmp(what, 'engine')
    parts = {turbine(T.turbine(k)), realBox(), ownDesign(), conversion()};
    if T.type(k) == "turboshaft"
        parts(1) = [];
    end
else
    parts = {fits(), range(), estimated()};
end
s = strjoin(parts(~cellfun(@isempty, parts)), ' ');

    function t = turbine(kind)
        [C, c] = gbd.lib.classes('turbine', kind);
        t = [char(C.(lang)(c)) '.'];
    end

    function t = realBox()
        R = gbd.lib.realGearbox(id);
        if any(strcmp(R.class, {'none', 'conversion'}))
            t = say(['real_' R.class]);
            return
        end
        if ~isnan(R.ratio) && isnan(R.mass_kg) && isempty(R.planets) && ~R.teeth && isempty(R.(['layout_' lang]))
            t = sprintf(say('real_ratio_only'), f(R.ratio, 'Significant', 4));
            return
        end
        facts = {R.(['layout_' lang])};
        if ~isnan(R.ratio)
            facts{end + 1} = sprintf(say('real_ratio'), f(R.ratio, 'Significant', 4));
        end
        if ~isempty(R.planets)
            facts{end + 1} = sprintf(say('real_planets'), strjoin(compose('%d', R.planets), ' + '));
        end
        if R.teeth
            facts{end + 1} = say('real_teeth');
        end
        mass = f(R.mass_kg, 'Decimals', 1);
        switch R.mass_kind
            case 'published'
                facts{end + 1} = sprintf(say('real_mass'), mass);
            case 'bound'
                facts{end + 1} = sprintf(say('real_mass_bound'), mass);
            case 'family'
                facts{end + 1} = sprintf(say('real_mass_family'), R.(['mass_name_' lang]), mass);
        end
        t = sprintf(say(['real_' R.class]), strjoin(facts(~cellfun(@isempty, facts)), ', '));
    end

    function t = ownDesign()
        t = '';
        [~, L] = gbd.fea.library(id);
        if isempty(L) || ~any([L.chosen])
            return
        end
        L = L(find([L.chosen], 1));
        t = sprintf(say('app_design'), gbd.arch.genericName(L.arch, lang), f(L.ratio, 'Significant', 4), ...
            f(L.mass, 'Decimals', 1));
    end

    function t = conversion()
        C = gbd.lib.conversion(id);
        t = '';
        if ~isempty(C)
            torque = arrayfun(@(T) f(round(T, -1)), C.torque_Nm, 'UniformOutput', false);
            mass = arrayfun(@(m) f(m, 'Decimals', 1), C.kg_per_kNm, 'UniformOutput', false);
            t = sprintf(say('conversion'), torque{1}, mass{1}, C.(['name_' lang]), torque{2}, mass{2});
        end
    end

    function t = fits()
        F = gbd.lib.propellerFit(T(k, :), need);
        t = gbd.ui.libraryReason(F, lang, 'long');
        if F.state == "fits" && isnan(need.n_prop_rpm)
            t = say('long_fits_power');
        end
    end

    function t = range()
        t = '';
        if ~isnan(T.D_min_m(k))
            t = sprintf(say('note_range'), f(T.D_min_m(k), 'Decimals', 2), f(T.D_m(k), 'Decimals', 2));
        end
    end

    function t = estimated()
        ids = {'prop_Ip_kgm2', 'prop_cg_mm', 'prop_chord_mm'};
        missing = isnan([T.Ip_kgm2(k), T.cg_mm(k), T.chord_mm(k)]);
        t = '';
        if any(missing)
            words = cellfun(@(q) say(['name_' q]), ids(missing), 'UniformOutput', false);
            t = sprintf(say('note_estimated'), strjoin(words, ', '));
        end
    end
end
