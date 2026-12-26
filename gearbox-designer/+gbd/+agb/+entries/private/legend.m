function t = legend(B)
%LEGEND Which number stands for which accessory or idler, in both languages {tr, en}.

A = B.duties;
idler = gbd.calc.shared.say('agbstep_idler');
t = cell(1, 2);
for j = 1:2
    names = {A.name_tr};
    if j == 2
        names = {A.name_en};
    end
    c = arrayfun(@(k) sprintf('%d: %s', k, names{k}), 1:numel(A), 'UniformOutput', false);
    for k = 1:B.W.idlers
        c{end + 1} = sprintf('i%d: %s %d', k, idler{j}, k); %#ok<AGROW>
    end
    t{j} = [strjoin(c, '. ') '.'];
end
end
