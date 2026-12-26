function L = label(code)
%LABEL The validation label of an architecture, as data/labels.csv records it.
%   L = gbd.arch.label(code) returns a struct with the fields
%     label     'validated' or 'experimental'
%     basis_tr  why, in Turkish
%     basis_en  why, in English
%   from the row of code in data/labels.csv (columns arch;label;basis_tr;basis_en, read
%   as UTF-8 and independent of the Windows locale by gbd.lib.readLibrary, on every
%   call). An architecture is validated only when the validation runs pass on at least
%   one real example; the app reads the label and does not run that validation itself.
%   A code without a row is no error: it is experimental, with the basis "Etiket kaydı
%   yok" / "No label record". The words shown for a label are the dictionary rows
%   arch_label_validated and arch_label_experimental (data/strings).
%   Error gbd:arch:label when the row of code holds another label.

file = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'labels.csv');
T = gbd.lib.readLibrary(file, {});
k = find(T.arch == string(code), 1);
if isempty(k)
    L = struct('label', 'experimental', 'basis_tr', 'Etiket kaydı yok', 'basis_en', 'No label record');
    return
end
L = struct('label', char(T.label(k)), 'basis_tr', char(T.basis_tr(k)), 'basis_en', char(T.basis_en(k)));
if ~any(strcmp(L.label, {'validated', 'experimental'}))
    error('gbd:arch:label', 'labels.csv: the label of %s is "%s", not validated or experimental.', ...
        char(string(code)), L.label);
end
end
