classdef M4Test < matlab.unittest.TestCase
%M4TEST M4, the single planetary stage: its catalog entry, its tooth sets, its run and its views.
%   The class setup runs the coaxial case once, archCase('M4', 9000, 1500) (i = 6, an
%   output torque of about 5.7 kN·m), and times it. The tests cover the window of M4,
%   computed again from its search ranges and the published limits, and the rest of its
%   catalog entry; the counts of its tooth-count rules against a recount independent of
%   the code under test; that run (its time, its trace and texts, the trace pinned by a
%   fixture byte for byte, the result and the design key, the blocks each design is
%   built from and its masses and housing against an independent computation, its
%   description and summary, the cause each planet count without a design gives in the
%   summary and the window, its drawing and figures); the first stage of the PT6
%   turboshaft against the rules; and the runs that stop: no tooth set with five
%   planets, no valid design and the mass limit.
%   No run here stops on the pitch line speed limit of 100 m/s.

    properties
        Res     % gbd.run(archCase('M4', 9000, 1500)): the coaxial case, a forced M4 run
        Time    % its run time [s]
    end

    methods (TestClassSetup)
        function runTheCoaxialCase(tc)
            S = archCase('M4', 9000, 1500);                     % i = 6; output torque about 5.7 kN·m
            t0 = tic;
            tc.Res = gbd.run(S);
            tc.Time = toc(t0);
        end
    end

    methods (Test)
        % ---- the catalog entry
        function testWindow(tc)                                % computed again from its own ranges
            C = gbd.arch.catalog(); m4 = C(strcmp({C.code}, 'M4'));
            r = gbd.arch.m4.ranges();                          % i = 1 + z_r/z_s, z_r = z_s + 2 z_p
            srch = 2 + 2 * [min(r.zp) / max(r.zs), max(r.zp) / min(r.zs)];
            pub = m4.stages(1).published;
            w = [floor(1000 * max(srch(1), pub(1))), ceil(1000 * min(srch(2), pub(2)))] / 1000;   % rounded outward
            tc.verifyEqual(m4.window, w, 'AbsTol', 1e-12);
            tc.verifyEqual(m4.window, [2.566 10]);
        end

        function testCatalogEntry(tc)
            % a coaxial axis, the propeller turning the same way as the engine output
            % shaft, one power path and one planetary stage of the catalog's planetary
            % type (its published limits and their sources) with the stage ratios of the
            % search ranges; the input it reads and its three handles; the ranges: at
            % least 17 teeth, the tip clearance of rgb_inputs
            [C, types] = gbd.arch.catalog();
            m4 = C(strcmp({C.code}, 'M4'));
            tc.assertNumElements(m4, 1);
            tc.verifyEqual({m4.axis, m4.rotation, m4.paths}, {'coaxial', 'same', 1});
            tc.verifyNumElements(m4.stages, 1);
            tc.verifyEqual(rmfield(m4.stages, 'search'), types(strcmp({types.kind}, 'planetary')));
            r = gbd.arch.m4.ranges();
            tc.verifyEqual({r.zs, r.zp, r.c_min}, {17:60, 17:70, rgb_inputs().tip_clear_min});
            tc.verifyEqual(m4.stages.search, 2 + 2 * [17 / 60, 70 / 17], 'RelTol', 1e-15);
            tc.verifyEqual(m4.reads, {'planet_counts'});
            tc.verifyEqual(cellfun(@func2str, {m4.run, m4.describe, m4.draw}, 'UniformOutput', false), ...
                {'gbd.arch.m4.run', 'gbd.arch.m4.describe', 'gbd.viz.drawM4'});
        end

        % ---- the coaxial case
        function testCountsEqualAnIndependentRecount(tc)
            % the counts of teeth.rules, the (z_s, z_p, N) sets passing each rule in
            % turn and those of each planet count, against a recount independent of the
            % code under test (countPlanetary: every set of the ranges with array
            % operations) over the stage ratio window i_target (1 ± i_tol) of the run
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            in = res.R.in;
            win = in.i_target * [1 - in.i_tol, 1 + in.i_tol];
            [n, list] = countPlanetary(struct('zs', 17:60, 'zp', 17:70), win, in.N_list, 1.0);
            out = entryOf(res.trace, 'teeth.rules').outputs;
            tc.verifyEqual(cellfun(@(id) valueOf(out, id), {'n_space', 'n_ratio', 'n_published', ...
                'n_assembly', 'n_gap'}), n);
            perN = arrayfun(@(N) nnz(list(:, 1) == N), in.N_list);
            tc.verifyEqual(arrayfun(@(N) valueOf(out, sprintf('n_sets,N=%d', N)), in.N_list), perN);
            tc.verifyEqual(res.R.n_sets, perN);
            tc.verifyGreaterThan(n(5), 0);
        end

        function testCoaxialStudyRun(tc)
            res = tc.Res;
            tc.verifyLessThan(tc.Time, 6);                      % twice the M4 budget (3 s)
            tc.verifyTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'forced', 'M4'});
            tc.verifyEqual({res.trace(5:end).id}, {'teeth.rules','stage1','layout.shafts','layout.bearings', ...
                'layout.critical','mass','select'});
            verifyTraceTexts(tc, res.trace);
            ax = drawn(res);
            tc.addTeardown(@close, ancestor(ax, 'figure'));
            tc.verifyNumElements(findobj(ax, 'Tag', 'planet', 'Type', 'surface'), res.R.best.t.N);
        end

        function testGuideWordsOfTheRingAndTheSun(tc)
            % the Turkish teeth.rules method names z_r as the number of the ring's teeth;
            % the critical method carries the sun at mid-span in the one sentence M2 uses
            e = entryOf(tc.Res.trace, 'teeth.rules');
            tc.verifyTrue(startsWith(e.guide_tr.method{1}, ['Takım ve oran: çemberin diş sayısı z_r = z_s + 2·z_p ' ...
                '(eş eksenli kademe);']), e.guide_tr.method{1});
            tc.verifyFalse(contains(strjoin(e.guide_tr.method, ' '), 'çemberin dişi'));
            c = entryOf(tc.Res.trace, 'layout.critical');
            tc.verifyEqual(c.guide_tr.method{1}, ['Giriş mili (yüzer güneş mili): boyu L_in, güneşin diş genişliğine ' ...
                'ΔL_in payı eklenerek bulunur. Mil güneşi disk olarak taşır (m_d,in = 0,7·ρ·π·d_s²·b_1/4); güneş ' ...
                'açıklığın ortasında, en esnek yerde sayılır: milin ucuna yakın gerçek yerine göre ihtiyatlıdır:' ...
                newline 'L_in = b_1 + ΔL_in']);
            tc.verifyEqual(c.guide_en.method{1}, ['The input shaft (the floating sun shaft): its length L_in is the ' ...
                'face width of the sun plus the allowance ΔL_in, and it carries the sun as a disc ' ...
                '(m_d,in = 0.7·ρ·π·d_s²·b_1/4) at mid-span, the most flexible place: conservative against its real ' ...
                'place near the end of the shaft:' newline 'L_in = b_1 + ΔL_in']);
        end

        function testDrawnClosesItsFigureOnError(tc)
            % the helper of the tests leaves no hidden figure open when the draw throws
            res = tc.Res;
            k = strcmp({res.catalog.code}, res.arch);
            res.catalog(k).draw = @(ax, L) error('test:draw', 'no drawing');
            before = findall(groot, 'Type', 'figure');
            tc.verifyError(@() drawn(res), 'test:draw');
            tc.verifyEqual(numel(findall(groot, 'Type', 'figure')), numel(before));
            % the help of M4 makes no claim about a search the repository does not hold
            root = fileparts(fileparts(mfilename('fullpath')));
            for f = {fullfile('+gbd', '+arch', '+m4', 'run.m'), fullfile('tests', 'M4Test.m')}
                tc.verifyFalse(contains(fileread(fullfile(root, f{1})), ['86' ' m/s']), f{1});
            end
        end

        function testTraceEqualsTheFixture(tc)
            % the entries of M4 for the coaxial case are those of
            % tests/fixtures/m4_coaxial_trace.json byte for byte: every text, row name,
            % value (17 significant digits), unit, source and check, written as the
            % fixture was (traceFixture), but for the texts and rows the shared steps have
            % added or renamed since. The note of stage1 says that gear_steel chooses both
            % limits of the sun and the planet, in place of the fixture's sentence that it
            % changed sigma_Hlim alone; with that sentence replaced it is the fixture's
            % text. The reference of stage1 names the root stress model, that of
            % layout.bearings the gyroscopic load case, and the note of teeth.rules calls 17
            % teeth marginally undercut: each is the fixture's text with the part written
            % below replaced. What the rating and the propeller model leave out are assumptions,
            % which the guide states, no longer in the notes; the note of layout.critical
            % says that the sun at mid-span is at the most flexible place, conservative
            % against its real place, and names the model of critical_speed.m in words, not
            % by its id: with those parts taken out it is the fixture's again.
            % Each mesh of stage1 adds its limit of the face load factor,
            % K_Hβ,lim,sp and K_Hβ,lim,pr, which are taken out (each must be there). The
            % note of layout.bearings gives the basis of the planet bearing's ratings as it
            % has been checked since, the sentence written below. For their guides
            % layout.bearings adds the operands of the propeller shaft reactions as input
            % rows and mass the propeller shaft's share m_shaft,prop, taken out in turn. The
            % formula and the notes of select name the sets of the limits D_m and D_v, so
            % that K_v stays the dynamic factor's symbol, and its notes give Δi/i as the
            % size of the ratio error, 100 |i/i_target − 1|; its v_max,1 row cites its
            % source as the stage entry does: these must differ from the fixture's as
            % checked here. The fixture's texts then take their places.
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            pinned = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'm4_coaxial_trace.json');
            fixture = traceFixture('read', pinned);
            E = res.trace(5:end);
            steel = struct('was_tr', ['gear_steel bu sürümde yalnız σ_Hlim''i değiştirir (güneş ve planet); ' ...
                'σ_Flim ile çemberin σ_Hlim,ring ve σ_Flim,ring değerleri rgb_inputs''taki gibi kalır.'], ...
                'now_tr', ['Dişli çeliği girdisi güneşin ve planetin σ_Hlim ve σ_Flim değerlerini birlikte seçer (ISO 6336-5, ' ...
                'sementasyon çeliği, MQ ya da ML sınıfı); çemberin σ_Hlim,ring ve σ_Flim,ring değerleri ' ...
                'rgb_inputs''taki gibi kalır.'], ...
                'was_en', ['In this version gear_steel changes only σ_Hlim (sun and planet); σ_Flim and the ' ...
                'ring''s σ_Hlim,ring and σ_Flim,ring stay those of rgb_inputs.'], ...
                'now_en', ['The gear steel input chooses σ_Hlim and σ_Flim of the sun and the planet together (ISO 6336-5, ' ...
                'case-carburised steel, grade MQ or ML); the ring''s σ_Hlim,ring and σ_Flim,ring stay those of ' ...
                'rgb_inputs.']);
            k = find(strcmp({E.id}, 'stage1'));
            was = entryOf(fixture, 'stage1');
            for lang = {'tr', 'en'}
                f = ['note_' lang{1}];
                tc.verifySubstring(was.(f), steel.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), steel.(['was_' lang{1}]), steel.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % its reference names the root stress model as its guide does: the root
            % relation of the DIN 3990-3 method C type with the factors it takes from
            % ISO 6336-3:2019, in place of the fixture's ISO 6336-3:2019 alone
            root = struct('was_tr', 'ISO 6336-3:2019, diş dibi gerilmesi (σ_F)', ...
                'now_tr', ['diş dibi gerilmesi (σ_F): DIN 3990-3 yöntem C türünden bir model (Y_FS·Y_ε, yük ' ...
                'diş ucunda) ve ISO 6336-3:2019 katsayıları (Y_β, Y_NT, Y_M)'], ...
                'was_en', 'ISO 6336-3:2019, tooth root stress (σ_F)', ...
                'now_en', ['tooth root stress (σ_F): a model of the DIN 3990-3 method C type (Y_FS·Y_ε, load at ' ...
                'the tooth tip) with the factors of ISO 6336-3:2019 (Y_β, Y_NT, Y_M)']);
            for lang = {'tr', 'en'}
                f = ['reference_' lang{1}];
                tc.verifySubstring(was.(f), root.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), root.(['was_' lang{1}]), root.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            E(k).outputs = withoutRows(tc, E(k).outputs, {'K_Hβ,lim,sp', 'K_Hβ,lim,pr'});
            % the note of teeth.rules says that 17 teeth, the lower end of the sun's and
            % the planet's ranges, are marginally undercut, in place of the fixture's
            % "the undercut limit"
            k = find(strcmp({E.id}, 'teeth.rules'));
            was = entryOf(fixture, 'teeth.rules');
            limit = struct('was_tr', 'α_n = 20° ve profil kaydırmasız (x = 0) dişte alttan kesilme sınırı (Dudley', ...
                'now_tr', ['α_n = 20° ve profil kaydırmasız (x = 0) düz dişte alttan kesilme sınırı 2/sin²α_n = ' ...
                '17,1 diştir, 17 diş bu sınırdadır (Dudley'], ...
                'was_en', 'the undercut limit of a tooth at α_n = 20° without profile shift (x = 0) (Dudley', ...
                'now_en', ['at α_n = 20° without profile shift (x = 0) a spur gear is free of undercut from ' ...
                '2/sin²α_n = 17.1 teeth on, so 17 teeth are marginally undercut (Dudley']);
            for lang = {'tr', 'en'}
                f = ['note_' lang{1}];
                tc.verifySubstring(was.(f), limit.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), limit.(['was_' lang{1}]), limit.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % the reference of layout.shafts names the edition of Shigley whose Marin
            % surface factor of a ground shaft (1.38, -0.067) the shafts take: the 11th, in
            % place of the fixture's 10th
            k = find(strcmp({E.id}, 'layout.shafts'));
            was = entryOf(fixture, 'layout.shafts');
            edition = struct('was_tr', '10. baskı', 'now_tr', '11. baskı', 'was_en', '10th edition', ...
                'now_en', '11th edition');
            for lang = {'tr', 'en'}
                f = ['reference_' lang{1}];
                tc.verifySubstring(was.(f), edition.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), edition.(['was_' lang{1}]), edition.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            k = find(strcmp({E.id}, 'layout.bearings'));        % the basis of the ratings
            was = entryOf(fixture, 'layout.bearings');
            basis = struct('now_tr', ['C ve C_0 ISO 281 ve ISO 76''yı izler; b_m = 1,1 ISO 281:2007 Tablo 6 ile aynıdır; f_c = 88, ' ...
                'ISO/TR 1281-1:2021 ile uyumludur ve ISO 281:2007 Tablo 7''de γ = D_w/D_pw = 0,160 için verilen ' ...
                '88,5 değerinin altındadır; dinamik yük sayısı ise pahları düşülmüş etkin makara boyu L_we ile ' ...
                'hesaplanır ve bu, aradaki payı tüketir; C_0 bağıntısı ISO 76:2006 metniyle denetlenmedi ' ...
                '(planet_bearing.m:28-32).'], ...
                'now_en', ['C and C_0 follow ISO 281 and ISO 76; b_m = 1.1 agrees with ISO 281:2007 Table 6; ' ...
                'f_c = 88 agrees with ISO/TR 1281-1:2021 and lies below the 88.5 that ISO 281:2007 Table 7 gives ' ...
                'for γ = D_w/D_pw = 0.160, but the rating uses the effective roller length L_we, less its ' ...
                'chamfers, which uses up that room; the C_0 relation has not been checked against the text of ' ...
                'ISO 76:2006 (planet_bearing.m:28-32).'], ...
                'was_tr', ['C ve C_0 ISO 281 ve ISO 76''yı izler; f_c = 88, ISO/TR 1281-1:2021 ile ' ...
                'uyumludur, b_m = 1,1 ve C_0 bağıntısı ise ISO 281:2007 ve ISO 76:2006 metinleriyle henüz ' ...
                'karşılaştırılmadı (planet_bearing.m:28-32).'], 'was_en', ['C and C_0 follow ISO 281 and ' ...
                'ISO 76; f_c = 88 agrees with ISO/TR 1281-1:2021, while b_m = 1.1 and the C_0 relation have not ' ...
                'yet been checked against the texts of ISO 281:2007 and ISO 76:2006 (planet_bearing.m:28-32).']);
            for lang = {'tr', 'en'}
                f = ['note_' lang{1}];
                tc.verifySubstring(was.(f), basis.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), basis.(['was_' lang{1}]), basis.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % its reference names the gyroscopic load case the propeller reactions take
            gyro = struct('was_tr', 'SYS-04 (%110 geçici hız)', 'now_tr', 'SYS-04 (%110 geçici hız), LD-05 (jiroskopik yük)', ...
                'was_en', 'SYS-04 (110 % transient speed)', 'now_en', ['SYS-04 (110 % transient speed), LD-05 ' ...
                '(gyroscopic load)']);
            for lang = {'tr', 'en'}
                f = ['reference_' lang{1}];
                tc.verifySubstring(was.(f), gyro.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(was.(f), gyro.(['was_' lang{1}]), gyro.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            % the operands of the propeller shaft reactions, added for its guide: each the
            % row of the same name of layout.shafts, value and source (each must be there)
            operands = {'m_p', 'g', 'n_z', 'M_gyro', 'M_1P', 'a_p', 'L_p', 'F_thrust'};
            shafts = entryOf(E, 'layout.shafts').inputs;
            for name = operands
                j = find(strcmp(shafts.name, name{1}));
                tc.verifyNotEmpty(j, ['layout.shafts lacks ' name{1}]);
                if ~isempty(j)
                    i = strcmp(E(k).inputs.name, name{1});
                    tc.verifyEqual({E(k).inputs.value{i}, E(k).inputs.source{i}}, ...
                        {shafts.value{j}, shafts.source{j}}, name{1});
                end
            end
            E(k).inputs = withoutRows(tc, E(k).inputs, operands);
            k = find(strcmp({E.id}, 'mass'));                  % the propeller shaft's share of m_shafts
            E(k).outputs = withoutRows(tc, E(k).outputs, {'m_shaft,prop'});
            k = find(strcmp({E.id}, 'layout.critical'));         % the sun at mid-span, conservative
            was = entryOf(fixture, 'layout.critical');
            span = struct('was_tr', 'güneş m_d,in açıklığın ortasında disk olarak hesaplanır', ...
                'now_tr', ['güneş m_d,in açıklığın ortasında, en esnek yerde disk olarak hesaplanır (milin ucuna ' ...
                'yakın gerçek yerine göre ihtiyatlı)'], ...
                'was_en', 'with the sun m_d,in as a disc at mid-span, the shaft''s own mass', ...
                'now_en', ['with the sun m_d,in as a disc at mid-span, the most flexible place (conservative against ' ...
                'its real place near the end of the shaft), the shaft''s own mass']);
            % the model of critical_speed.m in a reader's words, not its id
            model = struct('was_tr', 'critical_speed ''simply_supported''', ...
                'now_tr', 'iki mesnet arasında disk modeli, critical_speed.m:22-27', ...
                'was_en', 'critical_speed ''simply_supported''', ...
                'now_en', 'the disc-between-two-supports model of critical_speed.m:22-27');
            for lang = {'tr', 'en'}
                f = ['note_' lang{1}];
                tc.verifySubstring(was.(f), span.(['was_' lang{1}]));
                tc.verifySubstring(was.(f), model.(['was_' lang{1}]));
                tc.verifyEqual(E(k).(f), strrep(strrep(was.(f), span.(['was_' lang{1}]), ...
                    span.(['now_' lang{1}])), model.(['was_' lang{1}]), model.(['now_' lang{1}])), f);
                E(k).(f) = was.(f);
            end
            k = find(strcmp({E.id}, 'select'));
            was = entryOf(fixture, 'select');
            now = E(k);
            tc.verifySubstring(now.formula_tex, 'D_m = \{k:\ m_k \le m_{max}\},\quad D_v = \{k \in D_m:');
            for f = {'formula_tex', 'note_tr', 'note_en'}
                tc.verifyNotEqual(now.(f{1}), was.(f{1}), f{1});
                tc.verifyEmpty(regexp(now.(f{1}), 'K_(m|v)\>', 'match', 'once'), f{1});
                tc.verifyEqual(strrep(regexprep(now.(f{1}), 'D_(m|v)\>', 'K_$1'), ...   % the names alone
                    '100 |i/i_target − 1|', '100 (i/i_target − 1)'), was.(f{1}), f{1});  % and the size of Δi/i
                E(k).(f{1}) = was.(f{1});
            end
            row = strcmp(now.inputs.name, 'v_max,1');
            tc.verifyEqual(now.inputs.source{row}, 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a');
            tc.verifyEqual(was.inputs(strcmp({was.inputs.name}, 'v_max,1')).source, 'NASA RP-1152 (Tablo 1, PDF s. 9, dipnot a)');
            E(k).inputs.source{row} = 'NASA RP-1152 (Tablo 1, PDF s. 9, dipnot a)';
            % L_in of the mass entry names the rows of layout.critical it is the sum of
            k = find(strcmp({E.id}, 'mass'));
            row = strcmp(E(k).inputs.name, 'L_in');
            tc.verifyEqual(E(k).inputs.source{row}, 'iz: layout.critical (b_1 + ΔL_in)');
            critical = entryOf(E, 'layout.critical').inputs;
            tc.verifyEqual(E(k).inputs.value{row}, valueOf(critical, 'b_1') + valueOf(critical, 'ΔL_in'));
            tc.verifyEqual(was_(fixture, 'mass', 'L_in'), 'iz: layout.critical');
            E(k).inputs.source{row} = 'iz: layout.critical';
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            live = fullfile(folder, 'live.json');
            traceFixture('write', live, E);
            % entry by entry first, which names a difference; then the whole text
            tc.verifyEqual(traceFixture('read', live), traceFixture('read', pinned));
            tc.verifyTrue(strcmp(fileread(live, 'Encoding', 'UTF-8'), fileread(pinned, 'Encoding', 'UTF-8')), ...
                'the trace differs from the fixture');
        end

        function testResultHoldsTheGroupsAndTheDesignKey(tc)
            % the fields of an architecture result: one group per planet count, nothing
            % pruned, the valid designs of each group; each selected design with the
            % fields of an M4 design and its key: the sun-planet pitch line speed against
            % the limit of a spur stage, no axis offset (coaxial)
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            R = res.R;
            tc.verifyEqual(R.arch, 'M4');
            tc.verifyEqual(R.in, gbd.arch.baseInputs(res.params));
            tc.verifyEqual([R.groups.key], R.in.N_list);
            tc.verifyEqual({R.groups.label}, arrayfun(@(N) sprintf('N = %d', N), R.in.N_list, 'UniformOutput', false));
            tc.verifyEqual(R.n_pruned, zeros(1, numel(R.in.N_list)));
            tc.verifyEqual(R.n_designs, arrayfun(@(N) nnz(arrayfun(@(d) d.t.N == N, R.designs)), R.in.N_list));
            tc.verifyEqual(numel(R.best_N), numel(R.in.N_list));
            designs = [{R.best}, R.best_N(~cellfun(@isempty, R.best_N))];
            for j = 1:numel(designs)
                L = designs{j};
                tc.verifyEqual(sort(fieldnames(L))', sort({'t', 's', 'quill', 'prop', 'mass', 'env', 'key'}));
                k = L.key;
                tc.verifyEqual(fieldnames(k)', {'mass', 'ratio', 'ratio_err', 'hunt', 'v', 'v_max', 'offset'});
                tc.verifyEqual(k.mass, L.mass.total);
                tc.verifyEqual(k.ratio, 1 + L.t.zr / L.t.zs, 'RelTol', 1e-15);
                tc.verifyEqual(k.ratio_err, abs(k.ratio / R.in.i_target - 1), 'RelTol', 1e-12);
                tc.verifyEqual(k.hunt, gcd(L.t.zs, L.t.zp) == 1 && gcd(L.t.zp, L.t.zs + 2 * L.t.zp) == 1);
                tc.verifyEqual(k.v, L.s.r_sp.v);
                tc.verifyEqual(k.v_max, 100);
                tc.verifyTrue(isnan(k.offset));
            end
            m = arrayfun(@(d) d.mass.total, R.designs);
            tc.verifyLessThanOrEqual(R.best.mass.total, min(m) + R.in.select_band);
        end

        function testDesignIsBuiltFromTheBlocks(tc)
            % the sun is driven by the engine output shaft: the stage sized at the
            % design torque and the output speed, the input shaft a quill shaft of
            % length b + 60 mm that carries the sun, the propeller shaft driven by the
            % carrier
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            in = res.R.in;
            set = gbd.arch.stage.planetarySets(struct('zs', L.t.zs, 'zp', L.t.zp), in.i_target * ...
                [1 - in.i_tol, 1 + in.i_tol], L.t.N, 1.0);
            tc.assertNumElements(set, 1);
            tc.verifyEqual(L.t, set);
            tc.verifyTrue(isequaln(L.s, gbd.arch.stage.planetarySize(set, in.T_PT, in.n_PT, in)));
            m_sun = rgb_mass('sun', in, L.s.ds, L.s.b);
            tc.verifyEqual(L.quill.L - L.s.b, 60);                   % the quill allowance of the app
            tc.verifyEqual(L.quill, gbd.arch.layout.quillShaft(in.T_PT, in.n_PT, L.quill.L, m_sun, in));
            tc.verifyEqual(valueOf(entryOf(res.trace, 'mass').inputs, 'L_in'), L.quill.L);
            tc.verifyEqual(L.prop, gbd.arch.layout.propShaft(in));
            tc.verifyEqual([in.T_PT, in.n_PT], [res.params.T_design_Nm, 9000]);
        end

        function testMassAndHousingEqualAnIndependentComputation(tc)
            % every part mass and the housing envelope of the selected design, from its
            % main dimensions with the formulas of the rough mass model written out here:
            % the parts of the planetary stage, the quill shaft (L.quill.L long) and the
            % propeller shaft with its flange (its share kept apart as prop_shaft, which the
            % mass entry shows), two rollers and a QJ on the propeller shaft only, a
            % cylindrical housing around the one axis
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            in = res.R.in;
            s = L.s;  q = L.quill.sh;  p = L.prop.sh;
            rho = in.rho_steel;
            disc = @(d, b) rho * pi / 4 * d^2 * b;
            tube = @(d_o, d_i, len) rho * pi / 4 * (d_o^2 - d_i^2) * len;
            bearing = @(d, k) 0.55 * rho * pi / 4 * ((1.6 * d + 20)^2 - d^2) * 0.22 * (1.6 * d + 20) * k;
            D_h = s.dr + 2.5 * s.m + 7 * s.m;
            t_c = 0.25 * s.b;
            d_c = s.ds + 2 * s.dp;
            m.sun = 0.7 * disc(s.ds, s.b);
            m.planets = L.t.N * s.m_planet;
            m.ring = 1.3 * rho * pi / 4 * (D_h^2 - (s.dr - 2 * s.m)^2) * s.b;
            m.carrier = 2 * 0.55 * disc(d_c, t_c) + L.t.N * tube(s.brg.d_pin, 0.5 * s.brg.d_pin, s.b + 2 * t_c);
            m.shafts = tube(q.d_o, q.d_i, L.quill.L) + tube(p.d_o, p.d_i, in.prop_span + 0.5 * in.prop_overhang + 50) ...
                + 0.7 * disc(2 * p.d_o, 20);
            m.prop_shaft = tube(p.d_o, p.d_i, in.prop_span + 0.5 * in.prop_overhang + 50) + 0.7 * disc(2 * p.d_o, 20);
            m.bearings = 2 * bearing(p.d_o, 1) + bearing(p.d_o, 1.2);
            D_z = D_h + 30;
            L_g = (s.b + 2 * t_c + 30) + 200;
            m.housing = in.rho_al * (pi * D_z * L_g + 2 * pi / 4 * D_z^2) * in.housing_wall * in.housing_factor;
            m.accessory = in.m_accessory;
            subtotal = m.sun + m.planets + m.ring + m.carrier + m.shafts + m.bearings + m.housing + m.accessory;
            m.misc = in.misc_share * subtotal;
            m.total = subtotal + m.misc;
            for f = reshape(fieldnames(m), 1, [])
                tc.verifyEqual(L.mass.(f{1}), m.(f{1}), 'RelTol', 1e-12, f{1});
            end
            tc.verifyEqual(sort(fieldnames(L.mass)), sort(fieldnames(m)));
            tc.verifyEqual([L.env.a, L.env.D_h, L.env.D_z, L.env.L_g], [0, D_h, D_z, L_g], 'RelTol', 1e-12);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'mass').outputs, 'm_total'), m.total, 'RelTol', 1e-12);
        end

        function testDescriptionAndSummary(tc)
            % the name and short name from the dictionary, the tooth counts with the
            % planet count after them, the module in the number format of the language,
            % no axis offset; the summary has no offset line, its lowest gear safety
            % factors are those of the stage and its lowest shaft safety one of its two
            % shafts
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  t = L.t;
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                d = gbd.arch.m4.describe(L, lang{1});
                tc.verifyEqual({d.name, d.short}, {T.arch_M4_name, T.arch_M4_short}, lang{1});
                tc.verifyEqual(d.teeth, sprintf('z_s/z_p/z_r = %d/%d/%d · N = %d', t.zs, t.zp, t.zr, t.N));
                tc.verifyEqual(d.modules, ['m = ' gbd.ui.fmt(L.s.m, lang{1}, 'Decimals', 2) ' mm']);
                tc.verifyTrue(isnan(d.offset));
                tc.verifyEqual(d.ratio, t.i);
                tc.verifyEqual(d.line, [d.teeth ' · ' d.modules]);
                [~, rows] = gbd.report.summaryText(res, lang{1});
                tc.verifyEqual(rows(1:7, 1)', {T.sum_architecture, T.sum_teeth, T.sum_modules, T.sum_mass, ...
                    T.sum_safety, T.sum_shaft_safety, T.sum_per_group}, lang{1});
                tc.verifyEqual(rows{1, 2}, [d.name ' · ' T.arch_label_experimental], lang{1});
                tc.verifyTrue(startsWith(rows{6, 2}, {T.sum_shaft_in, T.sum_shaft_prop}), rows{6, 2});
            end
            tc.verifyEqual(gbd.arch.m4.describe(L, 'tr').name, 'M4, eş eksenli tek planet kademesi');
            tc.verifyEqual(gbd.arch.m4.describe(L, 'en').name, 'M4, coaxial single planetary stage');
            tc.verifyEqual(gbd.arch.genericName('M4', 'en'), 'M4 · single planetary stage');
            tc.verifyError(@() gbd.arch.m4.describe(L, 'de'), 'gbd:ui:lang');
        end

        function testGroupRowsNameTheirCause(tc)
            % a planet count without a selected design says why, in the summary and in
            % the window's table, in both languages: N = 4 has tooth sets but no valid
            % design (none of its sets passes with a module of the list), N = 5 has no
            % tooth set (five planets leave no tip gap at i = 6); N = 3 has the selected
            % design
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            tc.assertEqual([res.R.n_sets; res.R.n_designs], [19 5 0; 19 0 0]);
            words = struct('tr', {{'geçerli tasarım yok', 'diş takımı yok'}}, ...
                'en', {{'no valid design', 'no tooth set'}});
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            enterStudy(app);
            setValue(app, 'axis_layout', 'coaxial');
            setValue(app, 'architecture', 'M4');
            setValue(app, 'n_out_rpm', 9000);
            setValue(app, 'n_prop_rpm', 1500);
            setValue(app, 'm_max_kg', 1000);
            compute(app);
            tc.assertTrue(app.Result.ok, app.StatusLabel.Text);
            for lang = {'tr', 'en'}
                L = lang{1};
                T = gbd.ui.str(L);
                mass = [gbd.ui.fmt(res.R.best.mass.total, L, 'Decimals', 2) ' kg'];
                [~, rows] = gbd.report.summaryText(res, L);
                k = find(strcmp(rows(:, 1), T.sum_per_group));
                tc.verifyEqual(rows(k + 1:end, :), {'  N = 3', mass; '  N = 4', words.(L){1}; ...
                    '  N = 5', words.(L){2}}, L);
                setLanguage(app, L);
                t = summaryTable(app);
                tc.verifyEqual(t.group', ["N = 3" "N = 4" "N = 5"], L);
                tc.verifyEqual(t.state', string([{T.ui_row_selected}, words.(L)]), L);
                tc.verifyEqual(t.mass(2:3)', ["" ""], L);
            end
        end

        function testDrawM4UsesDesignDimensions(tc)
            % the parts in legend order, one object of each with its part as the Tag,
            % the planet count, the label points with their margins (above the free end
            % of the input shaft, 8 mm above the outer diameter of the ring; 15 mm below
            % the bottom of the propeller flange rim); the sun on the propeller axis, N
            % planets on the circle
            % of diameter d_s + d_p, the transparent ring with the outer diameter D_h of
            % the mass model, the carrier plates of diameter d_s + 2 d_p
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  s = L.s;
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            ax = axes(fig);
            p = gbd.viz.drawM4(ax, L);
            tc.verifyEqual(p.parts, {'sun', 'planet', 'ring', 'carrier', 'shaft'});
            tc.verifyEqual(arrayfun(@(h) h.Tag, p.h, 'UniformOutput', false), p.parts);
            tc.verifyEqual(p.counts.planet, sprintf('%d', L.t.N));
            x_sun = 15 + 0.25 * s.b;                            % the planets' face, past the first carrier plate
            tc.verifyEqual(p.input, [x_sun + s.b - L.quill.L, 0, L.env.D_h / 2 + 8], 'AbsTol', 1e-9);
            % the input shaft is drawn as long as the design's quill shaft
            shaftStart = @(a) min(arrayfun(@(h) min(h.XData(:)), findobj(a, 'Tag', 'shaft', 'Type', 'surface')));
            tc.verifyEqual(shaftStart(ax), x_sun + s.b - L.quill.L, 'AbsTol', 1e-9);
            longer = L;
            longer.quill.L = L.quill.L + 40;
            ax2 = axes(figure('Visible', 'off'));
            tc.addTeardown(@close, ancestor(ax2, 'figure'));
            q = gbd.viz.drawM4(ax2, longer);
            tc.verifyEqual(q.input(1), p.input(1) - 40, 'AbsTol', 1e-9);
            tc.verifyEqual(shaftStart(ax2), shaftStart(ax) - 40, 'AbsTol', 1e-9);
            tc.verifyEqual(p.output, [L.env.L_g + 40, 0, -L.prop.sh.d_o - 15], 'AbsTol', 1e-9);
            sun = findobj(ax, 'Tag', 'sun', 'Type', 'surface');
            tc.assertNumElements(sun, 1);
            tc.verifyEqual(max(hypot(sun.YData(:), sun.ZData(:))), s.ds / 2 + s.m, 'AbsTol', 0.05 * s.m);
            tc.verifyEqual([min(sun.XData(:)), max(sun.XData(:))], x_sun + [0, s.b], 'AbsTol', 1e-9);
            planets = findobj(ax, 'Tag', 'planet', 'Type', 'surface');
            tc.verifyNumElements(planets, L.t.N);
            for h = reshape(planets, 1, [])
                c = [(max(h.YData(:)) + min(h.YData(:))) / 2, (max(h.ZData(:)) + min(h.ZData(:))) / 2];
                tc.verifyEqual(norm(c), (s.ds + s.dp) / 2, 'AbsTol', 0.05 * s.m);
            end
            ring = findobj(ax, 'Tag', 'ring', 'Type', 'surface');
            tc.verifyTrue(all([ring.FaceAlpha] < 1));
            tc.verifyEqual(max(arrayfun(@(h) max(hypot(h.YData(:), h.ZData(:))), ring)), L.env.D_h / 2, 'AbsTol', 1e-6);
            carrier = findobj(ax, 'Tag', 'carrier', 'Type', 'surface');
            tc.assertNumElements(carrier, 2 + L.t.N);                      % two plates and N pins
            centre = @(h) norm([max(h.YData(:)) + min(h.YData(:)), max(h.ZData(:)) + min(h.ZData(:))]) / 2;
            radius = @(h) (max(h.YData(:)) - min(h.YData(:))) / 2;
            plate = arrayfun(centre, carrier) < 1e-9;
            tc.verifyEqual(nnz(plate), 2);
            tc.verifyEqual(arrayfun(radius, carrier(plate)), repmat((s.ds + 2 * s.dp) / 2, 2, 1), 'AbsTol', 1e-9);
            tc.verifyEqual(arrayfun(centre, carrier(~plate)), repmat((s.ds + s.dp) / 2, L.t.N, 1), 'AbsTol', 1e-9);
            tc.verifyEqual(arrayfun(radius, carrier(~plate)), repmat(s.brg.d_pin / 2, L.t.N, 1), 'AbsTol', 1e-9);
        end

        function testFiguresAndReportOfTheRun(tc)
            % the result views of any architecture read the run through the catalog: the
            % three figures of a forced run, and the report naming M4 in both languages
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(gbd.report.figures(res), {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'});
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            files = gbd.report.figures(res, fullfile(folder, 'fig'), 'en');
            tc.verifyTrue(all(isfile(files)));
            [~, shown] = gbd.report.figures(res);
            tc.verifyEqual({shown.mass_breakdown.name}, {'m_sun', 'm_planets', 'm_ring', 'm_carrier', ...
                'm_shafts', 'm_bearings', 'm_housing', 'm_accessory', 'm_misc'});
            tc.verifyEqual(unique({shown.safety_factors.group}, 'stable'), {'stage1', 'layout.shafts', 'layout.bearings'});
            % the heading of the one stage is that of its trace entry, as in the trace
            for lang = {'tr', 'en'}
                [~, shown] = gbd.report.figures(res, fullfile(folder, ['h' lang{1}]), lang{1});
                rows = shown.safety_factors(strcmp({shown.safety_factors.group}, 'stage1'));
                tc.verifyEqual(unique({rows.heading}), {extractBefore(entryOf(res.trace, 'stage1').(['title_' lang{1}]), ':')}, lang{1});
            end
            tc.verifyEqual(extractBefore(entryOf(res.trace, 'stage1').title_tr, ':'), 'Planet kademesi');
            tc.verifyEqual(extractBefore(entryOf(res.trace, 'stage1').title_en, ':'), 'Planetary stage');
            for lang = {'tr', 'en'}
                html = fileread(gbd.report.writeHtml(res, fullfile(folder, lang{1}), lang{1}), 'Encoding', 'UTF-8');
                tc.verifySubstring(html, gbd.ui.str('arch_M4_name', lang{1}), lang{1});
            end
        end

        % ---- the PT6 turboshaft and the runs that stop
        function testPT6TurboshaftSetPassesTheRules(tc)
            i_t = 33000 / 6230;                                 % 5.2970 (SAE 630042, Table 1, PDF p. 3)
            sets = gbd.arch.stage.planetarySets(gbd.arch.m4.ranges(), i_t * [0.995 1.005], [3 4 5], 1.0);
            k = [sets.zs] == 17 & [sets.zp] == 28;
            tc.verifyEqual([sets(k).N], 3);                     % N = 4 fails the assembly, N = 5 the neighbour gap
        end

        function testNoSetWithFivePlanets(tc)
            S = archCase('M4', 14250, 1500, 'planet_counts', 5);     % i = 9.5
            res = gbd.run(S); tc.verifyFalse(res.ok);           % gbd.arch.select.noSetMessage for M4
            tc.verifySubstring(res.message_en, 'planet gap rule'); tc.verifySubstring(res.message_en, 'i = 9.50');
            % the Turkish message with its own numbers; the trace ends at the rules
            tc.verifySubstring(res.message, 'i = 9,50 için M4''te');
            tc.verifySubstring(res.message, 'M4''ün izinli oran aralığı: 2,566 – 10.');   % inward; a whole end bare
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            tc.verifyEqual(valueOf(res.trace(end).outputs, 'n_gap'), 0);
            tc.verifyFalse(all([res.trace(end).checks.pass]));
            verifyTraceTexts(tc, res.trace);
        end

        function testNoValidDesignNamesTheCauses(tc)
            % a gyroscopic moment no propeller shaft up to 200 mm carries: tooth sets
            % exist, valid designs do not; the message counts the sets each cause stops,
            % which add up to the sets of teeth.rules, the planetary stage by its
            % criterion; the most frequent cause, the propeller shaft (the same for every
            % set), is named with its criterion nearest to its limit at 200 mm, recounted
            % here from the shaft's loads; the trace ends at the rules
            S = archCase('M4', 9000, 1500, 'prop_Ip_kgm2', 5000);
            res = gbd.run(S);
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.R);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            n = valueOf(res.trace(end).outputs, 'n_gap');
            tc.verifyGreaterThan(n, 0);
            tc.verifySubstring(res.message_en, sprintf('M4: %d tooth sets found, but none gives a valid design.', n));
            tc.verifySubstring(res.message_en, 'a shaft finds no diameter up to the largest one');
            tc.verifySubstring(res.message, sprintf('M4: %d diş takımı bulundu', n));
            causes = extractBetween(res.message_en, 'Causes (with the number of sets): ', '. Best value');
            tc.assertNumElements(causes, 1);
            counts = regexp(causes{1}, ': (\d+)', 'tokens');
            tc.verifyEqual(sum(cellfun(@(c) str2double(c{1}), counts)), n);
            tc.verifyTrue(startsWith(causes{1}, 'a shaft finds no diameter up to the largest one: '), causes{1});
            in = gbd.arch.baseInputs(res.params);
            a = in.prop_overhang;
            M_lim = in.m_prop * in.nz_gyro * in.g * a / 1e3 + in.M_gyro;
            M_alt = in.M_1P + in.m_prop * in.g * a / 1e3;
            sh = shaft_check(200, 120, in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, in.thrust, in);
            [margin, k] = min([sh.n_f / in.nf_min, sh.n_yield, sh.n_ult]);
            tc.assertLessThan(margin, 1);
            names = {'n_f', 'n_y', 'n_u'};
            values = [sh.n_f, sh.n_yield, sh.n_ult];
            limits = [in.nf_min, 1, 1];
            for lang = {'en', 'tr'}
                L = lang{1};
                text = sprintf('%s = %s < %s', names{k}, gbd.ui.fmt(values(k), L, 'Round', 'down'), gbd.ui.fmt(limits(k), L));
                if strcmp(L, 'en')
                    tc.verifySubstring(res.message_en, ['. Best value of the dominant cause: propeller shaft, ' text '. Allowed']);
                else
                    tc.verifySubstring(res.message, ['. Baskın nedenin en iyi değeri: pervane mili, ' text '. İzinli']);
                end
            end
        end

        function testMassLimitStopsTheRun(tc)
            % a mass limit below the lightest valid design: the selection is left
            % without a design, the entries describe the lightest valid design and the
            % run stops at the mass entry, its message (shared with M1) naming the limit
            % with both masses, rounded to the nearest as they read apart; no design of
            % the case runs above its pitch line speed limit, so no later limit is named
            lightest = min(arrayfun(@(d) d.mass.total, tc.Res.R.designs));
            m_max = floor(lightest) - 1;
            res = gbd.run(archCase('M4', 9000, 1500, 'm_max_kg', m_max));
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.R);
            tc.verifyEqual(res.trace(end).id, 'mass');
            e = res.trace(end);
            tc.verifyEqual(valueOf(e.outputs, 'm_total'), lightest);
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'m_total'});
            tc.verifyEqual(entryOf(res.trace, 'stage1').inputs.source{1}, gbd.ui.str('label_lightest', 'tr'));
            n = numel(tc.Res.R.designs);
            tc.verifyEqual(res.message_en, sprintf(['The mass limit cannot be met: it removed all %d valid ' ...
                'designs (the gearbox mass limit m_max = %s kg; the lightest valid design is %s kg). No valid design is within ' ...
                'the limit; raise the gearbox mass limit or change the inputs (the mass model is rough, see the mass step).'], ...
                n, gbd.ui.fmt(m_max, 'en', 'Decimals', 2), gbd.ui.fmt(lightest, 'en', 'Decimals', 2)));
            tc.verifySubstring(res.message, 'Kütle sınırı sağlanamıyor');
            tc.verifySubstring(res.message, gbd.ui.fmt(lightest, 'tr', 'Decimals', 2));
            verifyTraceTexts(tc, res.trace);
        end
    end
end

function src = was_(fixture, id, name)
% The source of the input row name of the entry id of a trace fixture.
e = entryOf(fixture, id);
src = e.inputs(strcmp({e.inputs.name}, name)).source;
end

function T = withoutRows(tc, T, names)
% The table T without its rows of the given names, each of which must be there once.
for n = names
    k = find(strcmp(T.name, n{1}));
    tc.verifyNumElements(k, 1, n{1});
    T(k, :) = [];
end
end
