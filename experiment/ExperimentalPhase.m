%% Parameters for scaling test

nTrials = 36; % 12 images x 3 times
maxTrials = 300;
numImages = 12;
numSteps_scaling = 128;
%duration
feedbackDuration= 1;
obj_duration = 2; 
scaling_duration = 6;
screenXpixels = screenData.screenXpixels;
scalingWheelRadius = screenXpixels/4;

%ISI
ISI = 1;
%ITI
ITI = 1;
ifi = screenData.ifi;

% DesignMatrix specific variables 
imageRep = 3; %old version:4
conditions = [0 2 4];
designMatrix_VC = designMatrixVC(numImages, imageRep, conditions);

%% Welcome Text
DrawFormattedText(window, ['WELCOME!' ...
    '\n\nWelcome to the main phase! In this part, you will complete two tasks simultaneously:' ...
    '\n\n1. First, you will see one or more colored squares. Try to remember their colors.' ...
    '\n\n2. After a short delay, you’ll perform a scaling task: adjust an image to match what you saw earlier' ...
    '\n\nusing the on-screen scaling wheel, then click to confirm.' ...
    '\n\n3. Finally, one of the earlier squares will reappear. Decide whether its color has changed from the original.' ...
    '\n\n      If the color is different from the one you memorized press d' ...
    '\n\n      If the color is the same, press a' ...
    '\n\nNote: In some trials, no square will appear at the beginning. Simply complete the scaling task as usual.' ...
    '\n\n\nPlease wait...'], ...
    'center', screenData.yPos, [0, 0, 0]);  % Black text
Screen('Flip', window);

 [textures_scaling, textureTargetIndex_scaling] = createTextures_scaling(numImages, startIdx, endIdx, numSteps_scaling, originalStimulusSet, StimulusSet, screenData);
WaitSecs(2);

DrawFormattedText(window, ['WELCOME!' ...
    '\n\nWelcome to the main phase! In this part, you will complete two tasks simultaneously:' ...
    '\n\n1. First, you might see two or four colored squares. Keep these colors in your mind if you see them.' ...
    '\n\n2. After a short delay, you’ll perform a scaling task: adjust an image to match what you saw earlier' ...
    '\n\nusing the on-screen scaling wheel, then click to confirm.' ...
    '\n\n3. Finally, one of the earlier squares will reappear. Decide whether its color has changed from the original.' ...
    '\n\n      If the color is different from the one you memorized press d' ...
    '\n\n      If the color is the same, press a' ...
    '\n\nNote: In some trials, no square will appear at the beginning. Simply complete the scaling task as usual.'], ...
    'center', screenData.yPos, [0, 0, 0]);  % Black text
DrawFormattedText(window, '\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n Now, you can press the spacebar to start.', 'center', screenData.yPos, [1, 0, 0]);
Screen('Flip', window);

SPACE = KbName('Space');
[~, keyCode] = KbWait();
while keyCode(SPACE) == 0
    [~, keyCode] = KbWait();
end

for iTrial = 1:36
    runCD_encoding(screenData, iTrial, designMatrix_VC);
    scalingTesting_phase2;
    if designMatrix_VC(iTrial, 3) ~= 0
        runCD_test(CD_trialData, screenData);
    end
    % Save
    experimentalPhase(iTrial).CD_trialData = CD_trialData;
    % scalingTest_Resp(iTrial + 1, :) = {scalingTestOutput.imageID, scalingTestOutput.response, scalingTestOutput.targetScale, scalingTestOutput.accuracy, scalingTestOutput.deviationRate};
    experimentalPhase(iTrial).scalingTestOutput = scalingTestOutput;
end


%% functions
function [textures_scaling, textureTargetIndex_scaling]= createTextures_scaling(numImages, startIdx, endIdx, numSteps_scaling, originalStimulusSet, StimulusSet, screenData)
        window = screenData.window;

        minScale = 1;
        maxScale = 1.5; %eskisi 1.8

        textures_scaling = cell(numImages, numSteps_scaling);
        textureTargetIndex_scaling = zeros(numImages, 2);

        for imgIdx = startIdx:endIdx
            i = 1;

            rgbImage = originalStimulusSet(imgIdx).rgbImage_uint8;
            imageId = originalStimulusSet(imgIdx).ID;

            matchIndex = find(strcmp({StimulusSet.ID}, imageId));
            targetIndex = StimulusSet(matchIndex).scaleIdx;
            textureTargetIndex_scaling(imgIdx, 1) = str2double(imageId); 
            textureTargetIndex_scaling(imgIdx, 2) = targetIndex;

            for scaleIdx = 1:numSteps_scaling
                scaleFactor = minScale + (scaleIdx - 1) * (maxScale - minScale) / (numSteps_scaling - 1);

                % Resize image
                resizedImage = imresize(rgbImage, scaleFactor, 'bilinear');  % scaleFactor applies to both dims

                % Create texture from resized image
                texture = Screen('MakeTexture', window, resizedImage);

                % Store texture handle
                textures_scaling{imgIdx, scaleIdx} = texture;

            end
            i = i+1;
        end

end 



