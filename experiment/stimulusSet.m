% Set the image folder path and file extension
imageFolder = fullfile(fileparts(mfilename('fullpath')), 'Image');  % stimuli not included, see README
imageFiles = dir(fullfile(imageFolder, '*.jpg')); % Get all .png files


% Initialize the StimulusSet struct array
StimulusSet = struct([]);
outputFolder = 'scalingImage';
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

% Scaling settings
minScale = 1;
maxScale = 1.6;
numSteps_scaling = 128;  % Total steps in scale range
cropSize = 400;          % Crop size (fixed)


% Get screen center
xCenter = screenData.center(1);
yCenter = screenData.center(2);


scalingEncoding = zeros(length(imageFiles), 1);  % to store selected scaleIdx

% Load and process each image
for i = 1:length(imageFiles)
    imagePath = fullfile(imageFolder, imageFiles(i).name);
    rgbImage = imread(imagePath);
    rgbImage = imresize(rgbImage, [cropSize cropSize]);
    rgbImageDouble = im2double(rgbImage);
    [imageHeight, imageWidth, ~] = size(rgbImage);
    [~, idName, ~] = fileparts(imageFiles(i).name);
    rgbImage_uint8 = im2uint8(rgbImageDouble);

    % RANDOM SCALE INDEX between 80–128
    scaleIdx = randi([1, 128]); %%%%%%%%%%%%Changed it from 80 to 1
    scalingEncoding(i) = scaleIdx; % We should save this as target
    scaleFactor = minScale + (scaleIdx - 1) * (maxScale - minScale) / (numSteps_scaling - 1);
    
    % Resize and crop
    resizedImage = imresize(rgbImage_uint8, scaleFactor);
    [resH, resW, ~] = size(resizedImage);
    startY = round((resH - cropSize) / 2);
    startX = round((resW - cropSize) / 2);

    if startY < 1 || startX < 1 || resH < cropSize || resW < cropSize
        paddedImage = uint8(ones(cropSize, cropSize, 3) * 128); % Gray background
        paddedImage(1:min(resH, cropSize), 1:min(resW, cropSize), :) = resizedImage(1:min(resH, cropSize), 1:min(resW, cropSize), :);
        croppedImage = paddedImage;
    else
        croppedImage = resizedImage(startY:startY+cropSize-1, startX:startX+cropSize-1, :);
    end

    % Save cropped image
    imwrite(croppedImage, fullfile(outputFolder, sprintf('image_%02d.png', i)));
    
    hsvImage = rgb2hsv(croppedImage);
    % Prepare StimulusSet
    StimulusSet(i).ID = idName;
    StimulusSet(i).filename = imageFiles(i).name;
    StimulusSet(i).path = imagePath;
    StimulusSet(i).rgbImage = croppedImage;
    StimulusSet(i).rgbImage_uint8 = croppedImage;
    StimulusSet(i).hsvImage = hsvImage;             % HSV version of the image %for saturation
    StimulusSet(i).scaleIdx = scaleIdx;
    StimulusSet(i).size = [size(croppedImage, 1), size(croppedImage, 2)];

    dstRect = CenterRectOnPointd([0 0 cropSize cropSize], xCenter, yCenter);
    StimulusSet(i).dstRect = dstRect;
end

% Save scale index info
save(fullfile(outputFolder, 'scalingEncoding.mat'), 'scalingEncoding');
save('scalingImage/StimulusSet_encoding.mat', 'StimulusSet');

% Randomize stimuli
randOrder = randperm(length(StimulusSet)); 
StimulusSet = StimulusSet(randOrder);
data.StimulusSet = StimulusSet;