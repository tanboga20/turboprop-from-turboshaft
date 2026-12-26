function key = blankKey(it)
%BLANKKEY The text that names what a part is made from.
%   key = gbd.prod.blankKey(it) is the id of a text of data/strings/production.csv, it an item
%   of gbd.prod.plan: forging, bar, casting or bought part. An oil tube is cut from ready tube
%   and not from bar, though its plan treats both as ready stock (mfg 'bar').

key = ['production_mfg_' it.mfg];
if strcmp(it.blank.shape, 'pipe')
    key = 'production_mfg_pipe';
end
end
