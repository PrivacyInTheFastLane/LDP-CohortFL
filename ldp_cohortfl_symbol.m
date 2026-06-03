function [y, beta, info] = ldp_cohortfl_symbol(x, sensitiveMask, R, cfg)
% ldp_cohortfl_symbol
% Implements the LDP-CohortFL local cohorting mechanism.
%
% Steps:
%   1) Sensitive-region masking:
%         u_i = (a_i \odot x_i) / ||a_i \odot x_i||_2
%
%   2) Cosine-LSH bucket:
%         beta_i = sign(<r_l, u_i>) for l = 1,...,k
%
%   3) B-ary randomized response:
%         Pr[y_i = beta_i] = p*
%         Pr[y_i = j != beta_i] = q*
%
% This directly verifies the theorem:
%         p* / q* = exp(epsilon_c)

x = x(:)';
sensitiveMask = sensitiveMask(:)';

m = numel(x);
k = cfg.lshBits;
B = cfg.B;

if size(R, 1) ~= m || size(R, 2) ~= k
    error('R must be m x k.');
end

%% 1. Sensitive-region mask
a = ones(1, m);
a(sensitiveMask == 1) = cfg.maskFloor;

masked = a .* x;

if norm(masked, 2) > 0
    u = masked / norm(masked, 2);
else
    u = ones(1, m) / sqrt(m);
end

%% 2. Cosine-LSH bucket
proj = u * R;
bits = proj >= 0;

beta = bits_to_bucket(bits);

%% 3. B-ary randomized response
pstar = exp(cfg.epsilon_c) / (exp(cfg.epsilon_c) + B - 1);
qstar = 1 / (exp(cfg.epsilon_c) + B - 1);

if rand <= pstar
    y = beta;
else
    choices = setdiff(1:B, beta);
    y = choices(randi(numel(choices)));
end

info = struct();
info.epsilon_c = cfg.epsilon_c;
info.B = B;
info.k = k;
info.pstar = pstar;
info.qstar = qstar;
info.p_over_q = pstar / qstar;
info.exp_epsilon = exp(cfg.epsilon_c);

end

function beta = bits_to_bucket(bits)
% Converts binary vector to bucket index in 1,...,2^k.
k = numel(bits);
val = 0;
for b = 1:k
    val = val + double(bits(b)) * 2^(k - b);
end
beta = val + 1;
end
