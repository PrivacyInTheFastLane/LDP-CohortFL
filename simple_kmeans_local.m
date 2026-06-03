function [labels, centers] = simple_kmeans_local(X, K, maxIter)
% simple_kmeans_local
% Lightweight k-means implementation without requiring Statistics Toolbox.

[N, d] = size(X);

if N < K
    K = N;
end

% Initialize centers from random data points
perm = randperm(N);
centers = X(perm(1:K), :);

labels = ones(N, 1);

for iter = 1:maxIter
    oldLabels = labels;

    % Assignment step
    for i = 1:N
        dist = sum((centers - X(i, :)).^2, 2);
        [~, labels(i)] = min(dist);
    end

    % Update step
    for k = 1:K
        idx = labels == k;
        if any(idx)
            centers(k, :) = mean(X(idx, :), 1);
        else
            centers(k, :) = X(randi(N), :);
        end
    end

    if isequal(labels, oldLabels)
        break;
    end
end

end
