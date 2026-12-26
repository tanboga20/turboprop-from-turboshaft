function s = dimText(e, lang)
%DIMTEXT The text of a dimension in a language: 'Ø 25 k5', '2x30°', '141,421'.
%   s = gbd.sketch.dimText(e, lang), e an entity of the type 'dim', lang 'tr' or 'en': its
%   own text when it has one, else what it measures (gbd.sketch.measure), between the
%   texts before and after it. Lengths are written to 0.001 mm and angles to 0.01°
%   (assumption of the app: finer than any dimension of its sheets).

s = e.props.text;
if isempty(s)
    s = gbd.cad.drw.fmtValue(round(gbd.sketch.measure(e), 3 - strcmp(e.props.kind, 'angle')), lang);
end
s = [e.props.before, s, e.props.after];
end
