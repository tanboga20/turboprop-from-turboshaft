function zzTable(tag)
% scratch (never committed): the numbers of the four engines for the table of b-isil2
addpath tests
if ~isfolder('ci_out'), mkdir ci_out; end
fid = fopen(fullfile('ci_out', ['table_' tag '.txt']), 'w', 'n', 'UTF-8');
p = @(varargin) fprintf(fid, varargin{:});
try
    for f = [0.1 0.25 0.5 0.75 1]
        H = gbd.therm.helicopter(f);
        p('UH60 f=%.2f measured %s mid-measured %s lo %s hi %s bal %.1e\n', f, mat2str(H.measured, 4), mat2str(H.mid - H.measured, 3), ...
            mat2str(H.lo - H.measured, 3), mat2str(H.hi - H.measured, 3), H.balance);
    end
    c0 = gbd.therm.coef();
    base = cell2struct(num2cell(c0.mid), cellstr(c0.id), 1);
    for ch = {'jet_catch', 0.5; 'jet_catch', 0.8; 'jet_catch', 1; 'roller_film', 1e-6; 'roller_film', 1e5; 'roller_film', 5e5; 'thrown_oil', 100; 'thrown_oil', 500}.'
        K = base;
        K.(ch{1}) = ch{2};
        r = gbd.therm.helicopter(1, K).r;
        t = @(id) r.T(strcmp(r.id, id));
        p('UH60 full torque %s = %g: sun %.1f ring %.1f pin %.1f roller %.1f planet %.1f thrown %.1f\n', ch{:}, t('sun.body'), t('ring.body'), t('planet_pin'), ...
            t('planet_rollers.roller'), t('planet.body'), t('thrown'));
    end
    [T, W] = gbd.therm.benchmark();
    t0 = tic; gbd.therm.helicopter(1); p('one torque %.2f s\n', toc(t0));
    disp(T); disp(W);
catch e
    p('UH60 %s\n', getReport(e, 'extended', 'hyperlinks', 'off'));
end
try
    d = gbd.calc.thermal.designSets(gbd.run(archCase('M0', 4560, 1500)));
    d = d(1).values;
    for w = {'nodes', 'links', 'oilways', 'pairs', 'bearings', 'shafts'}
        ex = fopen(fullfile('ci_out', ['ex_' tag '_' w{1} '.csv']), 'w', 'n', 'UTF-8');
        t = d.(w{1});
        fprintf(ex, '%s\n', strjoin(t.Properties.VariableNames, ';'));
        for r = table2cell(t).'
            r = cellfun(@(v) txt(v), r.', 'UniformOutput', false); %#ok<FXSET>
            fprintf(ex, '%s\n', strjoin(r, ';'));
        end
        fclose(ex);
    end
catch e
    p('EX %s\n', getReport(e, 'extended', 'hyperlinks', 'off'));
end
keep = struct();
for c = {'study_t700', 't56_a1', 'ct7_9', 'pt6a_1971'}
    try
        t0 = tic;
        res = gbd.run(gbd.accept.inputsOf(c{1}));
        p('\n=== %s ok %d %.0f s\n', c{1}, res.ok, toc(t0));
        if ~res.ok, continue, end
        S = gbd.calc.thermal.spec();
        s = gbd.calc.thermal.designSets(res);
        in = withSet(S, s(1));
        keep.(c{1}) = in;
        M = gbd.calc.thermal.readTables(in);
        A = analyse(M, in);
        for q = A.steady
            for g = {'bearing', 'gear', 'ring', 'case', 'oil'}
                k = find(strcmp(M.group, g{1}));
                [mid, a] = max(q.mid(k)); [hi, b] = max(q.hi(k));
                p('T %-10s %-8s mid %.1f (%s) worst %.1f (%s)\n', q.state, g{1}, mid, M.label{k(a), 2}, hi, M.label{k(b), 2});
            end
        end
        q = A.steady(1);
        for k = find(strcmp(M.group, 'bearing')).'
            p('B %-45s mid %.1f lo %.1f hi %.1f | with K_hi: \n', M.label{k, 2}, q.mid(k), q.lo(k), q.hi(k));
        end
        for q = A.item
            p('I %-10s %-40s %-13s mid %.4g worst %.4g limit %.4g needed %.4g when %s\n', q.kind, q.name{2}, q.state, q.mid.value, q.bad.value, ...
                q.bad.limit, q.needed, q.when{2});
            if any(strcmp(q.kind, {'play', 'inner_fit'}))
                for t = q.bad.terms, p('      %-40s %.4g\n', t.label_en, t.value); end
            end
        end
        for q = A.item, p('R %-10s %-40s %.4g to %.4g (mid %.4g bad %.4g)\n', q.kind, q.name{2}, q.range, q.mid.value, q.bad.value); end
        for q = A.scuff
            p('S %-30s mid %.1f worst %.1f limit %.1f\n', q.name{2}, q.mid, q.hi, q.limit);
        end
        % how likely the worst case is: 2000 draws, every coefficient by itself, evenly over its
        % logarithm between its two ends; take-off held until nothing changes
        op = struct('flows', struct('oil', char(in.thermal_oil)), 'T_ref', in.Tref_C, 'T_feed', in.Tin_C, 'T_air', in.Tair_C, ...
            'T_engine', in.Teng_C, 'flow', in.flow_pct / 100, 'f_T', in.top_pct / 100, 'f_n', 1);
        N = gbd.calc.thermal.network(M, op, struct());
        r0 = gbd.therm.solve(N);
        EE = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, 'liner_pm', in.liner_pm, ...
            'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm));
        metal = ismember(M.group, {'gear', 'ring'});
        for way = 1:2                       % sun and ring as much colder as they came out too hot; then the planets too
            F = N;
            for ch = {'sun', 15.6; 'ring', 20.6; 'planet', 18}.'
                if way == 1 && strcmp(ch{1}, 'planet'), continue, end
                k = find(startsWith(M.part, ch{1}) & metal).';
                F.T(k) = r0.T(k) - ch{2};
            end
            r1 = gbd.therm.solve(F);
            for e = EE
                v = @(r) gbd.therm.verdict(e.kind, e.at(r.T(:).', 1), e.name, e.limit).value;
                p('D%d %-10s %-40s %.4g -> %.4g\n', way, e.kind, e.name{2}, v(r0), v(r1));
            end
        end
        cf = gbd.therm.coef();
        rng(1);
        U = rand(height(cf), 2000);
        TT = zeros(2000, numel(N.id));
        for i = 1:2000
            K = cell2struct(num2cell(cf.lo .* (cf.hi ./ cf.lo).^U(:, i)), cellstr(cf.id), 1);
            TT(i, :) = gbd.therm.solve(gbd.therm.retune(N, K)).T.';
        end
        br = find(strcmp(M.group, 'bearing')).';
        q = A.steady(1);
        [~, a] = max(q.hi(br));
        a = br(a);
        srt = sort(TT(:, a));
        p('MC %s hottest: mid %.1f worst %.1f | draws median %.1f p95 %.1f p99 %.1f max %.1f\n', M.label{a, 2}, q.mid(a), q.hi(a), ...
            srt(1000), srt(1900), srt(1980), srt(2000));
        E = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, 'liner_pm', in.liner_pm, ...
            'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm));
        for j = find(ismember({E.kind}, {'play', 'inner_fit', 'outer_fit'}))
            r = E(j).at(TT, 1);
            it = A.item(j);
            switch E(j).kind
                case 'play', x = r.c_min; s1 = 1;
                case 'inner_fit', x = r.inner.I(:, 1); s1 = 1;
                case 'outer_fit', x = -r.outer.gap; s1 = 1;
            end
            srt = sort(x);
            p('MC %-10s %-40s mid %.1f worst %.1f | draws median %.1f p5 %.1f p1 %.1f min %.1f\n', E(j).kind, E(j).name{2}, ...
                it.mid.value, it.bad.value, srt(1000), srt(100), srt(20), srt(1));
        end
        o = gbd.calc.thermal.compute(in);
        p('HEAD %s = %.4g %s [%s]\n%s\n%s\n', o.headline.label_en, o.headline.value, o.headline.unit, o.headline.state, o.summary_tr, o.summary_en);
        for k = o.checks, p('C %-16s %-13s %.4g / %.4g %s\n', k.id, k.state, k.value, k.limit, k.unit); end
        for w = o.warnings, p('W [%s] %s -> %s\n', w.field, w.msg_en, w.action_en); end
    catch e
        p('%s\n', getReport(e, 'extended', 'hyperlinks', 'off'));
    end
end
fclose(fid);
save(fullfile('ci_out', ['in_' tag '.mat']), 'keep');
type(fullfile('ci_out', ['table_' tag '.txt']))
end

function s = txt(v)
if ischar(v), s = v; elseif isnan(v), s = ''; else, s = sprintf('%.12g', v); end
end
