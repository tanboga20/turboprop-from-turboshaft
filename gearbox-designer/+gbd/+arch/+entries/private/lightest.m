function s = lightest(W, m, lang)
%LIGHTEST The first sentence about the selected design, whose mass is m [kg].
%   s = lightest(W, m, lang): it is the lightest one, or only the lightest one found when a lighter one
%   can be left. W is as weighed gives it, with what gbd.arch.select.prove said in W.proof.

P = W.proof;
if isempty(P) || P.proven && ~P.grown && ~P.warm
    s = gbd.ui.byLang(lang, 'Seçilen tasarım en hafif tasarımdır: %s kg.', 'The selected design is the lightest one: %s kg.');
else
    s = gbd.ui.byLang(lang, 'Seçilen tasarım, bulunan en hafif tasarımdır: %s kg.', ...
        'The selected design is the lightest one found: %s kg.');
end
s = sprintf(s, gbd.ui.fmtShort(m, lang));
end
