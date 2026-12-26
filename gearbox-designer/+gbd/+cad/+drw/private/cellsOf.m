function c = cellsOf(f, lang)
%CELLSOF The compartments of a proposed tolerance frame, in the language of the sheet.
%   c = cellsOf(f, lang): f an element of the frames of gbd.cad.drw.proposals; c as
%   gbd.cad.drw.frame takes it: the name of the characteristic, the tolerance ('Ø0,02 Ⓜ',
%   'Ø0,008 CZ' for a pattern), the datums. The value is written to 0.1 µm.
sign = '';
if strcmp(f.zone, 'dia')
    sign = 'Ø';
end
after = struct('none', '', 'mmc', ' Ⓜ', 'lmc', ' Ⓛ');
if ~isempty(f.pattern)
    f.pattern = [' ' f.pattern];
end
c = [{f.characteristic, [sign gbd.cad.drw.fmtValue(round(f.value_mm, 4), lang) f.pattern after.(f.modifier)]}, ...
    reshape(f.datumRefs, 1, [])];
end
