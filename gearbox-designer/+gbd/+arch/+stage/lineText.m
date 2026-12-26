function s = lineText(lang, varargin)
%LINETEXT The gears of a design in one line of words, stage by stage.
%   s = gbd.arch.stage.lineText(lang, stage1, stage2, ...) for lang 'tr' or 'en'. A stage is a
%   cell: {[z1 z2], m} for a pair, {[zs zp zr], N, m} for a planetary stage with N planets, m the
%   (normal) module in mm. s names every number, as nobody explains the symbols beside a drawing:
%   'Stage 1 (pinion/gear): 31/112 teeth, normal module 2.00 mm · Stage 2 (sun/planet/ring): ...'.
%   A single stage has no number. ' · ' stands between two stages and nowhere else.

n = numel(varargin);
s = cell(1, n);
for k = 1:n
    g = varargin{k};
    teeth = strjoin(arrayfun(@(z) sprintf('%d', z), g{1}, 'UniformOutput', false), '/');
    m = gbd.ui.fmt(g{end}, lang, 'Decimals', 2);
    if numel(g{1}) == 2
        [id, values] = deal('pair', {teeth, m});
    else
        [id, values] = deal('planet', {teeth, sprintf('%d', g{2}), m});
    end
    if n > 1
        [id, values] = deal([id '_stage'], [{sprintf('%d', k)}, values]);
    end
    s{k} = sprintf(gbd.ui.str(['arch_line_' id], lang), values{:});
end
s = strjoin(s, ' · ');
end
