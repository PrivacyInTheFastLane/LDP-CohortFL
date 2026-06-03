function dataset = build_mobility_dataset(users, cfg)
% build_mobility_dataset
% Converts raw latitude/longitude trajectories into grid-cell sequences,
% visit histograms, time windows, and semantic ground truth.
%
% Ground truth:
%   h_i : most frequent night-time cell
%   w_i : most frequent weekday daytime/work-hour cell
%
% The attack does not use these labels for inference; they are used only for
% evaluation.

N = numel(users);
g = cfg.gridSize;
m = g * g;

allLat = vertcat(users.lat);
allLon = vertcat(users.lon);

latMin = min(allLat);
latMax = max(allLat);
lonMin = min(allLon);
lonMax = max(allLon);

dataset = struct();
dataset.N = N;
dataset.gridSize = g;
dataset.m = m;
dataset.latMin = latMin;
dataset.latMax = latMax;
dataset.lonMin = lonMin;
dataset.lonMax = lonMax;
dataset.users = users;

[cellLat, cellLon] = grid_cell_centers(latMin, latMax, lonMin, lonMax, g);
dataset.cellLat = cellLat;
dataset.cellLon = cellLon;

for i = 1:N
    lat = users(i).lat;
    lon = users(i).lon;
    t = users(i).time;

    cells = latlon_to_cells(lat, lon, latMin, latMax, lonMin, lonMax, g);

    n = numel(cells);
    cut = floor(n / 2);

    idxA = 1:cut;
    idxB = (cut + 1):n;

    histFull = normalized_hist(cells, m);
    histA = normalized_hist(cells(idxA), m);
    histB = normalized_hist(cells(idxB), m);

    nightMask = ismember(hour(t), cfg.nightHours);
    workMask = ismember(hour(t), cfg.workHours) & isweekday(t);

    nightHist = normalized_hist(cells(nightMask), m);
    workHist = normalized_hist(cells(workMask), m);

    homeCell = argmax_safe(nightHist, histFull);
    workCell = argmax_safe(workHist, histFull);

    dataset.user(i).id = users(i).id;
    dataset.user(i).cells = cells;
    dataset.user(i).time = t;
    dataset.user(i).idxA = idxA;
    dataset.user(i).idxB = idxB;
    dataset.user(i).histFull = histFull;
    dataset.user(i).histA = histA;
    dataset.user(i).histB = histB;
    dataset.user(i).nightHist = nightHist;
    dataset.user(i).workHist = workHist;
    dataset.user(i).homeCell = homeCell;
    dataset.user(i).workCell = workCell;
    dataset.user(i).sensitiveMask = build_sensitive_mask(homeCell, workCell, g, cfg.sensitiveRadiusCells);
end

end

function tf = isweekday(t)
d = weekday(t);
tf = d >= 2 & d <= 6;
end

function idx = argmax_safe(primaryHist, fallbackHist)
if sum(primaryHist) > 0
    [~, idx] = max(primaryHist);
else
    [~, idx] = max(fallbackHist);
end
end
