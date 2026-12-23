function zz_mass_survey()
% temporary: every design case and engine, its model masses and its drawn parts
addpath tests; out = 'ci_out'; if ~isfolder(out), mkdir(out); end
cases = {'M0','M1','M1p','M2','M2p','M3','M4','M4p','study_t700','t56_a1','ct7_9','pt6a_1971'};
f = fopen(fullfile(out, 'parts.csv'), 'w'); g = fopen(fullfile(out, 'model.csv'), 'w'); h = fopen(fullfile(out, 'time.csv'), 'w');
keep = struct();
for c = cases
    n = c{1}; tic
    try
        if numel(n) == 2, res = designCase(n);
        elseif numel(n) == 3, res = plainCase(n(1:2));
        else, res = gbd.run(gbd.accept.inputsOf(n).toStruct()); end
        t1 = toc;
        L = res.R.best; m = L.mass;
        for x = fieldnames(m)'
            fprintf(g, '%s;%s;%s;%.4f\n', n, res.arch, x{1}, m.(x{1}));
        end
        nD = numel(res.R.designs);
        for lube = [false true]
            tic; P = gbd.cad.partPlan(res, struct('lube', lube)); t2 = toc;
            for p = P.parts
                fprintf(f, '%s;%s;%d;%s;%s;%g;%d;%.4f;%.4f;%.1f;%s\n', n, res.arch, lube, p.id, p.kind, p.group, p.qty, p.mass_kg, p.mass_model_kg, p.volume_mm3, p.name_en);
            end
            for p = P.layout.hardware
                fprintf(f, '%s;%s;%d;%s;%s;%g;%d;%.4f;%.4f;%.1f;%s\n', n, res.arch, lube, p.id, 'hardware', 9, p.qty, p.mass_kg, 0, 0, p.name_en);
            end
            fprintf(h, '%s;%s;%d;run %.1f;plan %.2f;designs %d\n', n, res.arch, lube, t1, t2, nD);
        end
        [~, o] = sort(arrayfun(@(d) d.mass.total, res.R.designs));
        res.R.designs = res.R.designs(o(1:min(60, end)));
        res.R.best_N = []; res.trace = []; 
        keep.(n) = res;
    catch err
        fprintf(h, '%s;FAILED;%s\n', n, err.getReport('extended', 'hyperlinks', 'off'));
    end
end
fclose('all');
save(fullfile(out, 'cases.mat'), '-struct', 'keep', '-v7');
end
