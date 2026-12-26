function root = manualFolder()
%MANUALFOLDER The folder of the sources of the manual, manual/ of the app.

root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end
