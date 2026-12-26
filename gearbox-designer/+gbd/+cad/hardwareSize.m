function s = hardwareSize(s, lang)
%HARDWARESIZE The size of a standard part as the language writes it.
%   s = gbd.cad.hardwareSize(s, lang): s as gbd.cad.plan.hardware gives it, 'M8 x 45 - 10.9' or
%   with its standard in front. In Turkish the decimal sign of a length is a comma. The
%   property class behind the dash, as 10.9, is a name and stays as it is.

if strcmp(lang, 'tr')
    size_ = extractBefore([s ' - '], ' - ');
    s = [strrep(size_, '.', ',') s(numel(size_) + 1:end)];
end
end
