


% Parameters
nTrials = 12;
ISI = 1;
ITI = 1.5;
obj_duration = 1;

% Set the image folder path and file extension
imageFolder = fullfile(fileparts(mfilename('fullpath')), 'Image');  % stimuli not included, see README
imageFiles = dir(fullfile(imageFolder, '*.jpg'));

% Get screen properties (must be available from setup_screen)
screenXpixels = screenData.screenXpixels;
screenYpixels = screenData.screenYpixels;
xCenter = screenData.center(1);
yCenter = screenData.center(2);

% Initialize the StimulusSet struct array
originalStimulusSet = struct([]);

% Loop through each image file
for i = 1:length(imageFiles)
    % Build the full path for the image
    imagePath = fullfile(imageFolder, imageFiles(i).name);

    % Load and resize image (optional static resize — can remove if not needed)
    rgbImage = imread(imagePath);
        % Resize image to 400x400
    resizedImage = imresize(rgbImage, [400 400]);
    
    % Get size of resized image (optional)
    [imageHeight, imageWidth, ~] = size(resizedImage);
    % Extract the ID (filename without extension)
    [~, idName, ~] = fileparts(imageFiles(i).name);

    % Convert to uint8 for PTB compatibility
    rgbImageDouble = im2double(resizedImage);  % Convert to double (0–1 range)
    hsvImage = rgb2hsv(rgbImageDouble);    % Convert to HSV
    rgbImage_uint8 = im2uint8(rgbImageDouble);

    % % ===== DYNAMIC SCALING BASED ON SCREEN SIZE =====
    % targetFraction = 0.25;  % Max fraction of screen to cover
    % maxDisplayWidth = screenXpixels * targetFraction;
    % maxDisplayHeight = screenYpixels * targetFraction;
    % 
    % scaleFactorWidth = maxDisplayWidth / imageWidth;
    % scaleFactorHeight = maxDisplayHeight / imageHeight;
    % scaleFactor = min([scaleFactorWidth, scaleFactorHeight]);

    % newWidth = imageWidth * scaleFactor;
    % newHeight = imageHeight * scaleFactor;

    dstRect = CenterRectOnPointd([0 0 imageWidth imageHeight], xCenter, yCenter);

    % ===== Store in Struct =====
    originalStimulusSet(i).ID = idName;
    originalStimulusSet(i).filename = imageFiles(i).name;
    originalStimulusSet(i).path = imagePath;
    originalStimulusSet(i).rgbImage = rgbImage;
    originalStimulusSet(i).rgbImageDouble = rgbImageDouble;
    originalStimulusSet(i).hsvImage = hsvImage;
    originalStimulusSet(i).rgbImage_uint8 = rgbImage_uint8;
    originalStimulusSet(i).size = [imageHeight, imageWidth];
    % originalStimulusSet(i).scaleFactor = scaleFactor;
    originalStimulusSet(i).dstRect = dstRect;
end

% Randomize order
randOrder = randperm(length(originalStimulusSet));
originalStimulusSet = originalStimulusSet(randOrder);

% Save to data struct
data.originalStimulusSet = originalStimulusSet;

%% To match both StimulusSet and originalStimulusSet row-wise

% Preallocate an array to store matching indices
numItems = numel(StimulusSet);
matchIndex = zeros(numItems, 1);

% Loop through each ID in stimulusSet and find its position in originalStimulusSet
for i = 1:numItems
    id = StimulusSet(i).ID;
    matchIndex(i) = find(strcmp({originalStimulusSet.ID}, id));
end

% Reorder originalStimulusSet to match the order in stimulusSet
originalStimulusSet= originalStimulusSet(matchIndex);









