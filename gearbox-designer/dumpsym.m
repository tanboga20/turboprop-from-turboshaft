function dumpsym()
out = fullfile(pwd, 'ci_out'); if ~isfolder(out), mkdir(out); end
fid = fopen(fullfile(out, 'symbols.txt'), 'w', 'n', 'UTF-8');
c = @(s) regexprep(char(string(s)), '\s+', ' ');
for d = gbd.params.definitions()
    fprintf(fid, 'param\t%s\t%s\t%s\t%s\t%s\n', d.id, gbd.ui.symbolText(d.id), c(d.unit), c(d.label_tr), c(d.label_en));
end
T = gbd.tools.catalog();
for e = T(~cellfun(@isempty, {T.calc}))
    try
        S = e.calc();
        for d = reshape(S.inputs, 1, [])
            v = ''; if isnumeric(d.default) && isscalar(d.default), v = num2str(d.default); end
            fprintf(fid, 'in\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n', e.id, d.symbol, c(d.unit), c(d.label_tr), c(d.label_en), v, c(gbd.calc.helpText(e.id, d, 'tr')));
        end
        R = e.compute(gbd.calc.defaults(S));
        for r = reshape(R.rows, 1, [])
            fprintf(fid, 'out\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n', e.id, r.symbol, c(r.unit), c(r.label_tr), c(r.label_en), c(num2str(r.value(1:min(end, 1)))), c(r.source));
        end
    catch err, fprintf(fid, 'error\t%s\t%s\n', e.id, c(err.message)); end
end
fclose(fid);
end
