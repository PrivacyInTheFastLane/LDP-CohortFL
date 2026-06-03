function users = load_geolife_users(dataDir, maxUsers, maxPointsPerUser)
% load_geolife_users
% Loads user trajectories from the GeoLife folder structure.
%
% Expected structure:
% Data/
%   000/Trajectory/*.plt
%   001/Trajectory/*.plt
%   ...
%
% Each .plt file contains six header lines, then:
% lat, lon, unused, altitude, date-number, date, time

if ~exist(dataDir, 'dir')
    error('Data directory does not exist: %s', dataDir);
end

userFolders = dir(dataDir);
userFolders = userFolders([userFolders.isdir]);
userFolders = userFolders(~ismember({userFolders.name}, {'.', '..'}));

users = struct([]);
count = 0;

for u = 1:numel(userFolders)
    if count >= maxUsers
        break;
    end

    uid = userFolders(u).name;
    trajDir = fullfile(dataDir, uid, 'Trajectory');

    if ~exist(trajDir, 'dir')
        continue;
    end

    pltFiles = dir(fullfile(trajDir, '*.plt'));
    if isempty(pltFiles)
        continue;
    end

    allLat = [];
    allLon = [];
    allTime = [];

    for f = 1:numel(pltFiles)
        filePath = fullfile(trajDir, pltFiles(f).name);

        try
            T = readtable(filePath, ...
                'FileType', 'text', ...
                'Delimiter', ',', ...
                'NumHeaderLines', 6, ...
                'ReadVariableNames', false);

            if width(T) < 7
                continue;
            end

            lat = T{:, 1};
            lon = T{:, 2};

            dateStr = string(T{:, 6});
            timeStr = string(T{:, 7});
            dt = datetime(dateStr + " " + timeStr, ...
                'InputFormat', 'yyyy-MM-dd HH:mm:ss');

            valid = isfinite(lat) & isfinite(lon) & ~isnat(dt);
            allLat = [allLat; lat(valid)];
            allLon = [allLon; lon(valid)];
            allTime = [allTime; dt(valid)];

            if numel(allLat) >= maxPointsPerUser
                break;
            end

        catch ME
            warning('Could not read %s: %s', filePath, ME.message);
        end
    end

    if numel(allLat) < 100
        continue;
    end

    [allTime, ord] = sort(allTime);
    allLat = allLat(ord);
    allLon = allLon(ord);

    if numel(allLat) > maxPointsPerUser
        idx = round(linspace(1, numel(allLat), maxPointsPerUser));
        allLat = allLat(idx);
        allLon = allLon(idx);
        allTime = allTime(idx);
    end

    count = count + 1;
    users(count).id = uid;
    users(count).lat = allLat;
    users(count).lon = allLon;
    users(count).time = allTime;

    fprintf('Loaded user %s with %d points.\n', uid, numel(allLat));
end

if isempty(users)
    error('No valid users loaded. Check the GeoLife path.');
end

end
