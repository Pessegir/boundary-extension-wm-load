function userScaling = scaleImage(window, windowRect, StimulusSet, imageIndex, targetScaling)


% --- Frame Settings ---
% Define the size of the constant frame (in pixels)
frameWidth = 600;
frameHeight = 600;
frameColor = [255 255 255]; % White frame color
framePenWidth = 5; % Frame line thickness

% Calculate the frame rectangle to be centered on the screen
centerX = windowRect(3) / 2;
centerY = windowRect(4) / 2;
frameRect = CenterRectOnPointd([0 0 frameWidth frameHeight], centerX, centerY);

% --- Image Loading and Initial Setup ---
% Get the image data
imageData = StimulusSet(imageIndex).rgbImage;

% Get image dimensions
[imgHeight, imgWidth, ~] = size(imageData);

% Create a texture from the image data
imageTexture = Screen('MakeTexture', window, imageData);

% Initial scaling factor
currentScaling = 1.0;

% Initial destination rectangle for the image (centered within the frame)
destRect = CenterRectOnPointd([0 0 imgWidth * currentScaling imgHeight * currentScaling], centerX, centerY);

% --- Mouse and Input Setup ---
% Hide the cursor
HideCursor;

% --- Presentation Loop ---
clicked = false;
while ~clicked
    % Check for mouse wheel input
    [~, ~, wheelDelta] = GetMouse(window); % wheelDelta(1) for vertical wheel movement

    % Adjust scaling based on mouse wheel movement
    % A small sensitivity factor is applied to control zoom speed
    scalingSensitivity = 0.01;
    currentScaling = currentScaling + wheelDelta(1) * scalingSensitivity;

    % Optional: Limit scaling to prevent the image from becoming too small or too large
    minScaling = 0.1;
    maxScaling = 10.0;
    currentScaling = max(minScaling, min(maxScaling, currentScaling));

    % Recalculate the destination rectangle based on the new scaling
    scaledWidth = imgWidth * currentScaling;
    scaledHeight = imgHeight * currentScaling;
    destRect = CenterRectOnPointd([0 0 scaledWidth scaledHeight], centerX, centerY);

    % --- Drawing ---
    % Clear the screen
    Screen('FillRect', window);

    % Draw the image texture
    Screen('DrawTexture', window, imageTexture, [], destRect);

    % Draw the constant frame
    Screen('FrameRect', window, frameColor, frameRect, framePenWidth);

    % Flip to the screen
    Screen('Flip', window);

    % Check for mouse click (button 1, typically the left button)
    [~, ~, buttons] = GetMouse(window);
    if buttons(1)
        clicked = true;
    end

    % Optional: Add a small pause to prevent the loop from running too fast
    % This can reduce CPU usage and make the scaling feel smoother
    WaitSecs(0.01);

end

% --- End of Presentation ---
% Show the cursor again
ShowCursor;

% Close the image texture
Screen('Close', imageTexture);

% Save the final scaling
userScaling = currentScaling;

% --- Comparison (You will implement this part) ---
% Now you have userScaling and targetScaling. You can compare them here
% and potentially provide feedback or record the difference.
fprintf('User selected scaling: %.2f\n', userScaling);
fprintf('Target scaling: %.2f\n', targetScaling);

% Example comparison (you can modify this based on your needs)
scalingDifference = abs(userScaling - targetScaling);
tolerance = 0.1; % Define a tolerance for considering the scaling "correct"

if scalingDifference <= tolerance
    fprintf('User scaling is close to the target.\n');
else
    fprintf('User scaling differs from the target.\n');
end

end