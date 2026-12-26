function reg = studyRegistry()
%STUDYREGISTRY Registry holding the values of the T700-class turboprop study.
%   reg = studyRegistry() returns a gbd.params.Registry with every step 1-3 input set
%   to its value in the study, gbd.lib.studyCase (which describes the values): each
%   field of it in turn, reg.set(id, S.(id)). So every value given has the source
%   'kullanıcı', and the optional inputs the study does not give, T_lim_Nm and
%   M_tip_static_max (NaN), stay not given.
%
%   Shared helper of the tests (not a test itself).

S = gbd.lib.studyCase();
reg = gbd.params.Registry();
for id = reshape(fieldnames(S), 1, [])
    reg.set(id{1}, S.(id{1}));
end
end
