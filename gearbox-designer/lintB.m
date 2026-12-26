function lintB()
f = {
'+gbd/+audit/criteria.m'
'+gbd/+calc/+housingfea/compute.m'
'+gbd/+calc/+housingfea/correction.m'
'+gbd/+calc/+housingfea/corrections.m'
'+gbd/+calc/+housingfea/designHousing.m'
'+gbd/+calc/+housingfea/designSets.m'
'+gbd/+calc/+housingfea/ladder.m'
'+gbd/+calc/+housingfea/leastOf.m'
'+gbd/+calc/+housingfea/planetCrown.m'
'+gbd/+calc/+housingfea/planetTilt.m'
'+gbd/+calc/+housingfea/private/pageTable.m'
'+gbd/+calc/+housingfea/readHousing.m'
'+gbd/+calc/+housingfea/respond.m'
'+gbd/+calc/+housingfea/sizingRun.m'
'+gbd/+calc/+housingfea/spec.m'
'+gbd/+calc/+housingfea/worstGaps.m'
'+gbd/+calc/+thermal/private/analyse.m'
'+gbd/+calc/+thermal/private/playOf.m'
'+gbd/+size/running.m'
'tests/HousingFeaTest.m'
'tests/HousingSizeTest.m'
};
for x = f.'
    m = checkcode(x{1}, '-id', '-struct');
    if iscell(m), m = m{1}; end
    for q = reshape(m, 1, [])
        fprintf('@@ L %s:%d %s\n', x{1}, q.line, q.message);
    end
end
end
