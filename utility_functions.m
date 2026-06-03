function dummy = utility_functions()
% This file documents helper functions used by the CFSI attack evaluation.
% In MATLAB, helper functions can be placed at the bottom of scripts/functions
% or saved individually as separate .m files.
dummy = [];
end

function h = normalized_hist(cells, m)
h = zeros(1, m);
cells = cells(:);
cells = cells(cells >= 1 & cells <= m);

if isempty(cells)
    return;
end

for i = 1:numel(cells)
    h(cells(i)) = h(cells(i)) + 1;
end

h = h / sum(h);
end

function y = normalize_row(x)
x = x(:)';
x(~isfinite(x)) = 0;
x = max(0, x);

s = sum(x);
if s > 0
    y = x / s;
else
    y = ones(size(x)) / numel(x);
end
end

function cells = latlon_to_cells(lat, lon, latMin, latMax, lonMin, lonMax, g)
row = ceil((lat - latMin) ./ max(eps, (latMax - latMin)) * g);
col = ceil((lon - lonMin) ./ max(eps, (lonMax - lonMin)) * g);

row = min(max(row, 1), g);
col = min(max(col, 1), g);

cells = sub2ind([g, g], row, col);
end

function [cellLat, cellLon] = grid_cell_centers(latMin, latMax, lonMin, lonMax, g)
cellLat = zeros(g * g, 1);
cellLon = zeros(g * g, 1);

latEdges = linspace(latMin, latMax, g + 1);
lonEdges = linspace(lonMin, lonMax, g + 1);

for r = 1:g
    for c = 1:g
        idx = sub2ind([g, g], r, c);
        cellLat(idx) = 0.5 * (latEdges(r) + latEdges(r + 1));
        cellLon(idx) = 0.5 * (lonEdges(c) + lonEdges(c + 1));
    end
end
end

function mask = build_sensitive_mask(homeCell, workCell, g, radiusCells)
mask = zeros(1, g * g);

[hr, hc] = ind2sub([g, g], homeCell);
[wr, wc] = ind2sub([g, g], workCell);

for idx = 1:(g * g)
    [r, c] = ind2sub([g, g], idx);

    dHome = sqrt((r - hr)^2 + (c - hc)^2);
    dWork = sqrt((r - wr)^2 + (c - wc)^2);

    if dHome <= radiusCells || dWork <= radiusCells
        mask(idx) = 1;
    end
end
end

function d = cell_distance_km(dataset, cellA, cellB)
lat1 = dataset.cellLat(cellA);
lon1 = dataset.cellLon(cellA);
lat2 = dataset.cellLat(cellB);
lon2 = dataset.cellLon(cellB);

d = haversine_km(lat1, lon1, lat2, lon2);
end

function d = haversine_km(lat1, lon1, lat2, lon2)
R = 6371.0;

phi1 = deg2rad(lat1);
phi2 = deg2rad(lat2);
dphi = deg2rad(lat2 - lat1);
dlambda = deg2rad(lon2 - lon1);

a = sin(dphi / 2).^2 + cos(phi1) .* cos(phi2) .* sin(dlambda / 2).^2;
c = 2 * atan2(sqrt(a), sqrt(1 - a));

d = R * c;
end

function sim = cosine_similarity(a, b)
a = a(:);
b = b(:);

na = norm(a);
nb = norm(b);

if na == 0 || nb == 0
    sim = 0;
else
    sim = (a' * b) / (na * nb);
end
end

function auc = binary_auc(scores, labels)
% binary_auc
% Computes AUC without toolboxes.
%
% AUC = Pr(score_positive > score_negative) +
%       0.5 Pr(score_positive = score_negative)

scores = scores(:);
labels = labels(:);

valid = isfinite(scores) & isfinite(labels);
scores = scores(valid);
labels = labels(valid);

pos = scores(labels == 1);
neg = scores(labels == 0);

if isempty(pos) || isempty(neg)
    auc = NaN;
    return;
end

count = 0;
total = numel(pos) * numel(neg);

for i = 1:numel(pos)
    count = count + sum(pos(i) > neg) + 0.5 * sum(pos(i) == neg);
end

auc = count / total;
end

function cells2 = perturb_cells(cells, g, stdCells)
cells = cells(:);
cells2 = zeros(size(cells));

for i = 1:numel(cells)
    [r, c] = ind2sub([g, g], cells(i));

    dr = round(stdCells * randn);
    dc = round(stdCells * randn);

    r2 = min(max(r + dr, 1), g);
    c2 = min(max(c + dc, 1), g);

    cells2(i) = sub2ind([g, g], r2, c2);
end
end
