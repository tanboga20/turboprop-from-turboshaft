function share = worth(S)
%WORTH The share by which a design has to be lighter for a search to go on for it.
%   share = gbd.arch.select.worth(S): S are the inputs of a run (gbd.run). 1 % is a choice of the app: the
%   estimates of an early design do not tell less, and the user waits for the search. With the complete
%   proof it is 0.

share = 0.01;
if gbd.arch.select.complete(S)
    share = 0;
end
end
