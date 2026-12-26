function pairs = jobFolders()
%JOBFOLDERS The folders of a CATIA job that both sides have: {name in the ASCII working
%   folder, name in the folder of the user}, one row each. The one of a user has Resimler
%   only in a job with drawings.

pairs = {'Betikler', 'Betikler'; 'CAD', 'CAD'; 'Aktarim', 'Aktarım'; 'GeriOkuma', 'GeriOkuma'; ...
    'Resimler', 'Resimler'};
end
