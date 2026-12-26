function s = labelWord(code, lang)
%LABELWORD The word of the validation label of an architecture in a language.
%   s = gbd.arch.labelWord(code, lang) is the dictionary row arch_label_validated or
%   arch_label_experimental (data/strings) of the label gbd.arch.label(code) gives,
%   in lang 'tr' or 'en': 'deneysel', 'experimental'. The card and the summary, the badge
%   of the title bar, the comparison of the architectures in the window and the report
%   write the label with it.
%   Errors: those of gbd.arch.label, gbd:ui:lang for a language other than 'tr' and 'en'.

s = gbd.ui.str(['arch_label_' gbd.arch.label(code).label], lang);
end
