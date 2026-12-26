classdef EngineDataTest < matlab.unittest.TestCase
%ENGINEDATATEST The own data of the engines (gbd.lib.engineData, data/engine_data.csv), the
%   general choices of the app (gbd.lib.generalChoice, data/general_choices.csv) and the
%   columns of the propeller library: the rows of the T700 study are its values bit for
%   bit, every row names its document, the duty steps are complete, and every value the
%   legacy inputs hold is an input of the project, a value of the engine or a named choice.

    properties (Constant)
        STUDY = 'study_t700'
        % the fields of rgb_inputs the project's own inputs set (gbd.arch.baseInputs), and
        % m_max, which no function of the app reads
        FROM_INPUTS = {'P', 'n_PT', 'n_prop', 'i_target', 'T_PT', 'T_prop', 'K_over', 'L10_req', ...
            'SH_min', 'SF_min', 'm_prop', 'Ip_prop', 'thrust', 'M_gyro', 'N_list', 'm_max'}
        % the fields that belong to one engine, its aircraft and propeller, or its layout
        OWN = {'overspeed', 'mission', 'n_cont_max', 'span1_extra', 'prop_span', 'prop_overhang', ...
            'M_1P', 'thrust_spectrum', 'shaft_d0_prop'}
    end

    methods (Test)
        function testStudyRowsAreTheStudysValues(tc)
            % the study's rows give the legacy inputs exactly; the numbers of the line from
            % the turbine to the gearbox are those TorsionCalcTest calculates with
            in = exampleInputs();
            G = 79.5e9;                                        % Pa, shear modulus of steel
            k = @(d_o, d_i, L) G * pi / 32 * (d_o^4 - d_i^4) / L;
            line = 1 / (1 / k(0.050, 0.030, 0.08) + 1 / k(0.066, 0.063, 0.55) + 2 / 9.3e5);
            want = {
                'n_over_pct',     in.overspeed,                @(v) v / 100
                'n_cont_pct',     in.n_cont_max,               @(v) v / 100
                'nlo_pct',        0.90,                        @(v) v / 100
                'mission_t',      in.mission(:, 1)',           @(v) v
                'mission_T',      in.mission(:, 2)',           @(v) v
                'mission_F_N',    in.thrust_spectrum(:, 2)',   @(v) v
                'M_1P_Nm',        in.M_1P,                     @(v) v
                'overhang_mm',    in.prop_overhang,            @(v) v
                'span_prop_mm',   in.prop_span,                @(v) v
                'span_stage_mm',  in.span1_extra,              @(v) v
                'L10_req_h',      in.L10_req,                  @(v) v
                'thrust_N',       in.thrust,                   @(v) v
                'J_PT_kgm2',      0.084,                       @(v) v
                'J_hub_kgm2',     0.0006,                      @(v) v
                'k_input_Nmrad',  line,                        @(v) v
                'tstop_s',        0.22,                        @(v) v};
            D = gbd.lib.engineData(tc.STUDY);
            tc.verifyEqual(sort({D.quantity}), sort(want(:, 1))');      % no row unchecked
            for j = 1:size(want, 1)
                d = one(D, want{j, 1});
                tc.verifyTrue(isequal(want{j, 3}(d.value), want{j, 2}), want{j, 1});
                tc.verifyEqual(d.kind, 'study', want{j, 1});
                tc.verifyEmpty(d.others, want{j, 1});
            end
            t = one(D, 'mission_t').value;
            tc.verifyTrue(isequal(t, [1/30 28/30 1/30]));
            tc.verifyTrue(isequal(t, in.thrust_spectrum(:, 1)'));       % the thrust has the same steps
        end

        function testEveryRowHasASource(tc)
            % a document in both languages, its page on the web, the day it was read, the
            % model it was published for; a published row names the page of its document
            T = rows('engine_data.csv');
            tc.verifyEqual(T.Properties.VariableNames, {'engine', 'quantity', 'seq', 'value', 'unit', ...
                'applies_to', 'relation', 'kind', 'source', 'source_en', 'source_url', 'read_date'});
            tc.verifyTrue(all(ismember(T.engine, gbd.lib.engines().id)));
            tc.verifyTrue(all(ismember(T.relation, ["same" "family"])));
            tc.verifyTrue(all(ismember(T.kind, ["published" "study" "estimate" "other"])));
            steel = endsWith(T.quantity, "_steel");         % choices, not numbers
            category = T.quantity == "aircraft_category";
            tc.verifyTrue(all(isfinite(str2double(T.value(~steel & ~category)))));
            tc.verifyTrue(all(ismember(T.value(steel), gbd.calc.bearing.steel())));
            tc.verifyTrue(all(ismember(T.value(category), ["cs23" "cs25"])));
            tc.verifyTrue(all(cellfun(@isvarname, cellstr(T.quantity))));
            for v = ["unit" "applies_to" "source" "source_en"]
                tc.verifyTrue(all(filled(T.(v))), v);
            end
            verifySources(tc, T, 'source_en');
            study = T.engine == tc.STUDY;
            tc.verifyEqual(study, T.kind == "study");
            % the example's own values say that they were chosen; one is a published value
            chosen = startsWith(T.source, "Bu örnek için seçilen değer.");
            tc.verifyEqual(chosen, startsWith(T.source_en, "Value chosen for this example."));
            tc.verifyEqual(T.quantity(study & ~chosen), "J_PT_kgm2");
            tc.verifyFalse(any(chosen & ~study));
            tc.verifyTrue(all(contains(T.source(~study), "PDF s. " + digitsPattern)));
            tc.verifyTrue(all(contains(T.source_en(~study), "PDF p. " + digitsPattern)));
            % no other engine holds a value of the T700
            tc.verifyFalse(any(contains(T.applies_to(~study) + T.source(~study) + T.source_en(~study), "T700")));
            % one unit for a quantity, whichever engine it belongs to
            for q = unique(T.quantity)'
                tc.verifyNumElements(unique(T.unit(T.quantity == q)), 1, q);
            end
        end

        function testStepsAreComplete(tc)
            % the duty of an engine: the steps 1 to n of every mission quantity, as many of
            % each, the time shares together 1; a quantity has one chosen value (or one row
            % of steps, from one document), and a second published value stands beside it
            T = rows('engine_data.csv');
            for id = unique(T.engine)'
                D = gbd.lib.engineData(id);
                M = D(startsWith({D.quantity}, 'mission_'));
                if ~isempty(M)
                    tc.verifyNumElements(unique(cellfun(@numel, {M.value})), 1, id);
                    tc.verifyEqual(sum(one(D, 'mission_t').value), 1, 'AbsTol', 1e-12, id);
                    tc.verifyTrue(ismember('mission_T', {M.quantity}), id);
                end
                for q = unique(T.quantity(T.engine == id))'
                    R = T(T.engine == id & T.quantity == q & T.kind ~= "other", :);
                    what = id + " " + q;
                    if startsWith(q, 'mission_')
                        tc.verifyEqual(sort(str2double(R.seq))', 1:height(R), what);
                        tc.verifyEqual(height(unique(R(:, {'unit', 'applies_to', 'relation', 'kind', ...
                            'source', 'source_en', 'source_url'}))), 1, what);
                    else
                        tc.verifyEqual(height(R), 1, what);
                        tc.verifyFalse(any(filled(R.seq)), what);
                    end
                end
            end
        end

        function testStepsComeInTheirOrder(tc)
            % the steps are given by their number, whatever the order of the rows, and each
            % quantity once with the values that were not chosen beside it
            D = gbd.lib.engineData('t56_a1');
            tc.verifyNumElements(unique({D.quantity}), numel(D));
            tc.verifyEqual(one(D, 'mission_t').value, [0.0284 0.1702 0.6808 0.1206]);
            d = one(D, 'n_over_pct');
            tc.verifyEqual([d.value, d.others.value], [115.77 107.81]);
            tc.verifyEqual({d.kind, d.relation, d.others.kind}, {'published', 'family', 'other'});
            tc.verifyEqual(fieldnames(d.others), setdiff(fieldnames(d), 'others', 'stable'));
            % what holds for a relative of the engine only says so; the design moment of the
            % propeller shaft is the engine's own
            own = strcmp({D.relation}, 'same');
            tc.verifyEqual({D(own).quantity}, {'M_shaft_Nm'});
            tc.verifyEqual({D(own).applies_to}, {'T56-A-1'});
            tc.verifyEqual(unique({D(~own).relation}), {'family'});
            tc.verifyEqual(sort(unique({D(~own).applies_to})), {'501-D13', 'T56/501-D22A'});
        end

        function testValuesFollowTheirDocuments(tc)
            % the values converted here, from the numbers the documents print
            lbft = 1.3558179;                                  % N·m
            hp = [4200 3300 2033 1267];                        % NASA TM-87014, table V
            want = {
                't56_a1',    'mission_T',             hp / hp(1)            % at constant speed
                't56_a1',    'n_over_pct',            16000 / 13820 * 100
                't56_a1',    'n_cont_pct',            13960 / 13820 * 100
                't56_a1',    'nlo_pct',               13680 / 13820 * 100
                'pt6a_1971', 'T_transient_Nm',        2100 * lbft * 0.0663   % at the output shaft
                'pt6a_1971', 'T_lim_Nm',              1970 * lbft * 0.0663
                'pt6a_1971', 'P_MC_kW',               750 * 0.745699872
                't56_a1',    'P_MC_kW',               3138 * 0.745699872
                'ct7_9',     'T_transient_Nm',        814
                'ct7_9',     'n_over_pct',            1572 / 1384 * 100
                'ct7_9',     'n_cont_pct',            22200 / 22000 * 100
                'ct7_9',     'nlo_pct',               19855 / 22000 * 100};
            for j = 1:size(want, 1)
                d = one(gbd.lib.engineData(want{j, 1}), want{j, 2});
                tc.verifyEqual(d.value, want{j, 3}, 'RelTol', 1e-4, strjoin(want(j, 1:2)));
            end
            % a transient limit stands in the form it is published in: a torque in this table or
            % a factor in engines.csv, never both. The source of a factor gives it in percent
            E = gbd.lib.engines();
            E = E(~isnan(E.K_transient) & E.id ~= tc.STUDY, :);
            for k = 1:height(E)
                tc.verifySubstring(E.source_en(k), sprintf('%g %%', 100 * E.K_transient(k)), E.id(k));
            end
            R = rows('engine_data.csv');
            tc.verifyFalse(any(R.quantity == "T_transient_Nm" & ismember(R.engine, E.id)));
        end

        function testUnknownEngineIsEmpty(tc)
            % an engine without rows gives no value, and no value of the study
            for id = {'custom', 'nope', '', [], "study"}
                D = gbd.lib.engineData(id{1});
                tc.verifyEmpty(D);
                tc.verifyEqual(fieldnames(D), fieldnames(gbd.lib.engineData(tc.STUDY)));
            end
        end

        function testEveryGeneralFieldIsNamed(tc)
            % each of the 75 fields of the legacy inputs is in exactly one of three lists: set
            % by the project's inputs (or not read, as the mass of the accessory drives), a value of the engine, a general choice
            in = exampleInputs();
            T = rows('general_choices.csv');
            tc.verifyNumElements(unique(T.field), height(T));
            named = T.field(~contains(T.field, '.'));
            f = "f." + fieldnames(in.f);                       % the rating factors, one by one
            tc.verifyTrue(all(ismember(f, T.field)), strjoin(setdiff(f, T.field), ', '));
            all75 = [tc.FROM_INPUTS, tc.OWN, cellstr(named)', {'f', 'm_accessory'}];
            tc.verifyNumElements(all75, 75);
            tc.verifyEqual(sort(all75), sort(fieldnames(in))');
            % the other rows: the shares and allowances of the rough mass model
            rest = setdiff(T.field, [named; f]);
            tc.verifyTrue(all(startsWith(rest, ["rgb_mass." "rgb_layout."])));
            tc.verifyTrue(all(T.kind(ismember(T.field, rest)) == "mass_model"));
        end

        function testGeneralChoicesSayWhatTheyAre(tc)
            T = rows('general_choices.csv');
            tc.verifyEqual(T.Properties.VariableNames, ...
                {'field', 'kind', 'text_tr', 'text_en', 'source_url', 'read_date'});
            tc.verifyTrue(all(ismember(T.kind, ["rule" "material" "criterion" "search" "mass_model"])));
            tc.verifyTrue(all(filled(T.text_tr) & filled(T.text_en)));
            verifySources(tc, T, 'text_en');
            % they hold for every engine, so none speaks of the study's engine
            tc.verifyFalse(any(contains([T.text_tr; T.text_en], ["T700" "çalışma" "study"])));
            for k = 1:height(T)
                c = gbd.lib.generalChoice(T.field(k));
                tc.verifyEqual({c.field, c.kind, c.text_tr, c.text_en, c.source_url}, ...
                    cellstr([T.field(k), T.kind(k), T.text_tr(k), T.text_en(k), T.source_url(k)]));
            end
            tc.verifySubstring(gbd.lib.generalChoice('ult_factor').text_en, '14 CFR 23.303');
            % a value of the engine is no general choice
            for id = [tc.OWN, {'nope'}]
                tc.verifyEmpty(gbd.lib.generalChoice(id{1}), id{1});
            end
        end

        function testPropellersHaveCentreAndChord(tc)
            % the distance from the flange to the centre of gravity and the blade chord at
            % 0.75 R [mm]: numbers, NaN while no document gives them
            P = gbd.lib.propellers();
            for v = {'cg_mm', 'chord_mm'}
                tc.assertTrue(ismember(v{1}, P.Properties.VariableNames), v{1});
                x = P.(v{1});
                tc.verifyClass(x, 'double');
                tc.verifyTrue(all(isnan(x) | x > 0), v{1});
            end
        end
    end
end

function d = one(D, quantity)
% The entry of D for quantity; there is one.
d = D(strcmp({D.quantity}, quantity));
assert(isscalar(d), 'EngineDataTest:quantity', 'No single entry %s.', quantity);
end

function T = rows(name)
% The rows of a file of data/, every column as text.
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', name), {});
end

function tf = filled(s)
tf = ~ismissing(s) & strlength(strtrim(s)) > 0;
end

function verifySources(tc, T, english)
% Each row's web page and the day it was read, or why it has none (hasOpenSource), and no
% Turkish in its English text.
ok = hasOpenSource(T.(english), T.source_url, T.read_date);
tc.verifyTrue(all(ok), strjoin(T.(english)(~ok), ' | '));
hit = ~cellfun(@isempty, regexp(cellstr(T.(english)), '[ığşçöüİĞŞÇÖÜ]|PDF s\.|Tablo', 'once'));
tc.verifyFalse(any(hit), strjoin(T.(english)(hit), ' | '));
end
